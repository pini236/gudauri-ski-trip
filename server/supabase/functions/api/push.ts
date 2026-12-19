// Push to group admins on a new join request (docs/ARCHITECTURE.md M-16; contract: server/CONTRACT.md, "Push to
// group admins").
//
// One interface, `send(token, platform, env, message)`, with two real providers behind it and a fake one in the
// tests:
//   iPhone:  APNs direct. An ES256 token signed with the .p8 key (Web Crypto, no library), api.push.apple.com
//            (api.sandbox.push.apple.com for env "sandbox"). The alert carries a loc-key only; the text is the app's.
//   Android: FCM HTTP v1. The service account signs an RS256 token, exchanged for an OAuth token cached about 55
//            minutes. A data-only message; the app builds the notification from its own string.
// The payload is a text key and the group id. Never a name, the group's name, the requester, a count or a code.
//
// Secrets (function environment variables, set by Pini in the Supabase dashboard; never in the repo):
//   APNS_KEY_P8, APNS_KEY_ID, APNS_TEAM_ID, APNS_TOPIC, FCM_SERVICE_ACCOUNT_JSON.
// A platform whose secrets are missing is "not ready": nothing is sent to it, and that is logged once per cold start.
// No log line ever holds a token.

export type Platform = "android" | "ios";
export type Env = "prod" | "sandbox";

export interface PushMessage {
  kind: "join_request";
  groupId: string;
}

// ok: delivered to the provider. gone: the provider says the token is dead (the caller deletes it).
// failed: anything else (timeout, network, provider error); the token stays.
export type SendResult = "ok" | "gone" | "failed";

export interface PushSender {
  ready(platform: Platform): boolean;
  send(token: string, platform: Platform, env: Env, msg: PushMessage): Promise<SendResult>;
}

// The loc-key on iPhone and the type on Android; the apps hold the words.
export const PUSH_KEYS = { join_request: { iosLocKey: "push_join_request", androidType: "join_request" } } as const;

const TIMEOUT_MS = 5000;

type Fetch = (input: string, init?: RequestInit) => Promise<Response>;
type GetEnv = (name: string) => string | undefined;

// ---------------------------------------------------------------------
// Small helpers
// ---------------------------------------------------------------------

const logged = new Set<string>();
function logOnce(key: string, entry: Record<string, unknown>) {
  if (logged.has(key)) return;
  logged.add(key);
  console.log(JSON.stringify(entry));
}

function b64url(bytes: Uint8Array | string): string {
  const b = typeof bytes === "string" ? new TextEncoder().encode(bytes) : bytes;
  let s = "";
  for (const x of b) s += String.fromCharCode(x);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToDer(pem: string): Uint8Array<ArrayBuffer> {
  const body = pem.replace(/-----(BEGIN|END)[^-]+-----/g, "").replace(/\\n/g, "").replace(/\s+/g, "");
  const bin = atob(body);
  const out = new Uint8Array(new ArrayBuffer(bin.length));
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

async function signJwt(
  header: Record<string, unknown>, claims: Record<string, unknown>, key: CryptoKey, alg: AlgorithmIdentifier | EcdsaParams,
): Promise<string> {
  const input = `${b64url(JSON.stringify(header))}.${b64url(JSON.stringify(claims))}`;
  // Web Crypto gives ECDSA signatures as r||s (IEEE P1363), which is what a JWS ES256 signature is.
  const sig = new Uint8Array(await crypto.subtle.sign(alg, key, new TextEncoder().encode(input)));
  return `${input}.${b64url(sig)}`;
}

// ---------------------------------------------------------------------
// APNs (iPhone)
// ---------------------------------------------------------------------

interface ApnsConfig {
  keyP8: string;
  keyId: string;
  teamId: string;
  topic: string;
}

function apnsConfig(env: GetEnv): ApnsConfig | null {
  const keyP8 = env("APNS_KEY_P8"), keyId = env("APNS_KEY_ID"), teamId = env("APNS_TEAM_ID"), topic = env("APNS_TOPIC");
  return keyP8 && keyId && teamId && topic ? { keyP8, keyId, teamId, topic } : null;
}

export class ApnsSender {
  private jwt: { value: string; at: number } | null = null;
  private key: Promise<CryptoKey> | null = null;
  constructor(private cfg: ApnsConfig, private fetchFn: Fetch, private now: () => number = Date.now) {}

  private async token(): Promise<string> {
    // Apple accepts a provider token for an hour and refuses a new one more often than every 20 minutes: 50 minutes.
    if (this.jwt && this.now() - this.jwt.at < 50 * 60 * 1000) return this.jwt.value;
    this.key ??= crypto.subtle.importKey("pkcs8", pemToDer(this.cfg.keyP8), { name: "ECDSA", namedCurve: "P-256" }, false, ["sign"]);
    const iat = Math.floor(this.now() / 1000);
    const value = await signJwt({ alg: "ES256", kid: this.cfg.keyId }, { iss: this.cfg.teamId, iat }, await this.key,
      { name: "ECDSA", hash: "SHA-256" });
    this.jwt = { value, at: this.now() };
    return value;
  }

  async send(token: string, env: Env, msg: PushMessage): Promise<SendResult> {
    const host = env === "sandbox" ? "https://api.sandbox.push.apple.com" : "https://api.push.apple.com";
    const payload = { aps: { alert: { "loc-key": PUSH_KEYS[msg.kind].iosLocKey }, sound: "default" }, group_id: msg.groupId };
    const r = await this.fetchFn(`${host}/3/device/${token}`, {
      method: "POST",
      signal: AbortSignal.timeout(TIMEOUT_MS),
      headers: {
        authorization: `bearer ${await this.token()}`,
        "apns-topic": this.cfg.topic,
        "apns-push-type": "alert",
        "apns-priority": "10",
        "apns-collapse-id": msg.groupId,
        "apns-expiration": String(Math.floor(this.now() / 1000) + 24 * 3600),
        "content-type": "application/json",
      },
      body: JSON.stringify(payload),
    });
    if (r.status === 200) {
      await r.body?.cancel();
      return "ok";
    }
    let reason = "";
    try {
      reason = String(((await r.json()) as { reason?: string }).reason ?? "");
    } catch { /* no body */ }
    if (r.status === 410 || (r.status === 400 && reason === "BadDeviceToken")) return "gone";
    if (r.status === 403 && reason === "ExpiredProviderToken") this.jwt = null;
    console.log(JSON.stringify({ push: "apns", status: r.status, reason }));
    return "failed";
  }
}

// ---------------------------------------------------------------------
// FCM HTTP v1 (Android)
// ---------------------------------------------------------------------

export interface ServiceAccount {
  client_email: string;
  private_key: string;
  project_id: string;
  token_uri?: string;
}

// A service account file pasted into a form can arrive with the private key's line breaks as real line breaks (the
// file has the two characters \n there), which JSON.parse refuses. Inside string literals only, a raw line break is
// turned back into its escape; everything outside strings is left as it is.
function escapeRawBreaksInStrings(raw: string): string {
  let out = "", inString = false, escaped = false;
  for (const ch of raw) {
    if (!inString) {
      if (ch === '"') inString = true;
      out += ch;
    } else if (escaped) {
      escaped = false;
      out += ch;
    } else if (ch === "\\") {
      escaped = true;
      out += ch;
    } else if (ch === '"') {
      inString = false;
      out += ch;
    } else if (ch === "\n") out += "\\n";
    else if (ch === "\r") out += "\\r";
    else if (ch === "\t") out += "\\t";
    else out += ch;
  }
  return out;
}

function tryParse(text: string): unknown {
  try {
    return JSON.parse(text);
  } catch {
    return undefined;
  }
}

// The service account from the secret's text: plain JSON, JSON with raw line breaks inside strings, or either one
// wrapped in one more pair of quotes. Anything else (or a missing field) is null: push stays off and the join works.
export function parseServiceAccount(raw: string): ServiceAccount | null {
  const text = raw.replace(/^\uFEFF/, "").trim();
  let v = tryParse(text) ?? tryParse(escapeRawBreaksInStrings(text));
  if (typeof v === "string") v = tryParse(escapeRawBreaksInStrings(v));
  const sa = v as Partial<ServiceAccount> | null | undefined;
  return sa && typeof sa === "object" && sa.client_email && sa.private_key && sa.project_id ? (sa as ServiceAccount) : null;
}

function fcmConfig(env: GetEnv): ServiceAccount | null {
  const raw = env("FCM_SERVICE_ACCOUNT_JSON");
  return raw ? parseServiceAccount(raw) : null;
}

export class FcmSender {
  private oauth: { value: string; until: number } | null = null;
  private key: Promise<CryptoKey> | null = null;
  constructor(private sa: ServiceAccount, private fetchFn: Fetch, private now: () => number = Date.now) {}

  private async accessToken(): Promise<string> {
    if (this.oauth && this.now() < this.oauth.until) return this.oauth.value;
    this.key ??= crypto.subtle.importKey("pkcs8", pemToDer(this.sa.private_key),
      { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"]);
    const aud = this.sa.token_uri ?? "https://oauth2.googleapis.com/token";
    const iat = Math.floor(this.now() / 1000);
    const assertion = await signJwt({ alg: "RS256", typ: "JWT" }, {
      iss: this.sa.client_email, scope: "https://www.googleapis.com/auth/firebase.messaging", aud, iat, exp: iat + 3600,
    }, await this.key, { name: "RSASSA-PKCS1-v1_5" });
    const r = await this.fetchFn(aud, {
      method: "POST",
      signal: AbortSignal.timeout(TIMEOUT_MS),
      headers: { "content-type": "application/x-www-form-urlencoded" },
      body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion }).toString(),
    });
    if (!r.ok) {
      await r.body?.cancel();
      throw new Error(`fcm oauth answered ${r.status}`);
    }
    const j = (await r.json()) as { access_token?: string };
    if (!j.access_token) throw new Error("fcm oauth: no token");
    // Google's token lives an hour; keep it about 55 minutes.
    this.oauth = { value: j.access_token, until: this.now() + 55 * 60 * 1000 };
    return j.access_token;
  }

  async send(token: string, msg: PushMessage): Promise<SendResult> {
    const access = await this.accessToken();
    const r = await this.fetchFn(`https://fcm.googleapis.com/v1/projects/${this.sa.project_id}/messages:send`, {
      method: "POST",
      signal: AbortSignal.timeout(TIMEOUT_MS),
      headers: { authorization: `Bearer ${access}`, "content-type": "application/json" },
      body: JSON.stringify({
        message: {
          token,
          // Data only: the app shows its own string, with the notification tag set to the group id.
          data: { type: PUSH_KEYS[msg.kind].androidType, group_id: msg.groupId },
          android: { priority: "high", collapse_key: msg.groupId, ttl: "86400s" },
        },
      }),
    });
    if (r.ok) {
      await r.body?.cancel();
      return "ok";
    }
    // deno-lint-ignore no-explicit-any
    let err: any = {};
    try {
      err = ((await r.json()) as { error?: unknown }).error ?? {};
    } catch { /* no body */ }
    const codes: string[] = [err.status, ...((err.details ?? []) as Array<{ errorCode?: string }>).map((d) => d.errorCode)]
      .filter((x): x is string => typeof x === "string");
    if (codes.includes("UNREGISTERED") || codes.includes("NOT_FOUND")) return "gone";
    if (r.status === 401) this.oauth = null;
    console.log(JSON.stringify({ push: "fcm", status: r.status, codes }));
    return "failed";
  }
}

// ---------------------------------------------------------------------
// The real sender: both providers, each only when its secrets are there.
// ---------------------------------------------------------------------

export function realPushSender(env: GetEnv, fetchFn: Fetch = fetch): PushSender {
  const a = apnsConfig(env), f = fcmConfig(env);
  const apns = a ? new ApnsSender(a, fetchFn) : null;
  const fcm = f ? new FcmSender(f, fetchFn) : null;
  return {
    ready(platform) {
      const ok = platform === "ios" ? apns !== null : fcm !== null;
      if (!ok) {
        // Told apart in the log (never a value): nothing set at all, or set but not readable or not complete.
        const names = platform === "ios" ? ["APNS_KEY_P8", "APNS_KEY_ID", "APNS_TEAM_ID", "APNS_TOPIC"] : ["FCM_SERVICE_ACCOUNT_JSON"];
        const anySet = names.some((n) => !!env(n));
        logOnce(`missing:${platform}`, { push: "off", platform, reason: anySet ? "unreadable_or_incomplete_secret" : "missing_secret" });
      }
      return ok;
    },
    async send(token, platform, env, msg) {
      if (platform === "ios") return apns ? await apns.send(token, env, msg) : "failed";
      return fcm ? await fcm.send(token, msg) : "failed";
    },
  };
}
