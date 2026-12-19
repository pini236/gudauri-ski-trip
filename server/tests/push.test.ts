// Push to group admins on a new join request (docs/ARCHITECTURE.md M-16): the token actions, the send step and its
// rules against a real database (as tests/api.test.ts), with a fake provider; and the two real providers (APNs, FCM)
// against a stand-in network, with keys made here (never real ones).
//
//   DB_URL=... deno test -A --config supabase/functions/api/deno.json tests/push.test.ts

import postgres from "postgres";
import { handle, notifyAdmins, type Deps } from "../supabase/functions/api/actions.ts";
import {
  ApnsSender, FcmSender, parseServiceAccount, realPushSender, type Env, type Platform, type PushMessage, type PushSender, type SendResult,
} from "../supabase/functions/api/push.ts";

const sql = postgres(Deno.env.get("DB_URL") ?? "postgresql://postgres:postgres@127.0.0.1:54322/postgres", {
  onnotice: () => {},
});

// deno-lint-ignore no-explicit-any
type Any = any;

function eq(actual: unknown, expected: unknown, what: string) {
  const a = JSON.stringify(actual), e = JSON.stringify(expected);
  if (a !== e) throw new Error(`${what}: expected ${e}, got ${a}`);
}

function test(name: string, fn: () => Promise<void>) {
  Deno.test({ name, fn, sanitizeOps: false, sanitizeResources: false });
}

// A fake provider: records every send; answers per token (default ok).
class FakePush implements PushSender {
  sent: Array<{ token: string; platform: Platform; env: Env; msg: PushMessage }> = [];
  answers = new Map<string, SendResult | "throw">();
  off = new Set<Platform>();
  ready(p: Platform) {
    return !this.off.has(p);
  }
  async send(token: string, platform: Platform, env: Env, msg: PushMessage): Promise<SendResult> {
    this.sent.push({ token, platform, env, msg });
    const a = this.answers.get(token) ?? "ok";
    if (a === "throw") throw new Error("network down");
    return await Promise.resolve(a);
  }
}

function depsWith(push: PushSender): Deps {
  return { sql, push, deleteAuthUser: async (id) => void (await sql`delete from auth.users where id = ${id}`) };
}

async function user(name: string, anonymous = false): Promise<string> {
  const id = crypto.randomUUID();
  await sql`insert into auth.users (id, email, is_anonymous, raw_user_meta_data)
            values (${id}, ${anonymous ? null : `${name}.${id}@example.com`}, ${anonymous},
                    ${sql.json(anonymous ? {} : { full_name: name })})`;
  return id;
}

async function call(d: Deps, u: string, action: string, body: Record<string, unknown> = {}, status = 200): Promise<Any> {
  const r = await handle(d, u, action, body);
  if (r.status !== status) throw new Error(`${action}: expected ${status}, got ${r.status} ${JSON.stringify(r.body)}`);
  return r.body;
}

const hex = (c: string) => c.repeat(64);
const fcmTok = (c: string) => `fcm_${c.repeat(40)}:APA91`;

async function tokensOf(u: string): Promise<string[]> {
  return (await sql`select token from public.push_tokens where user_id = ${u} order by token`).map((r) => r.token);
}

// A group whose invitation needs an admin's approval, with its admin; returns the approval code.
async function approvalGroup(d: Deps, admin: string): Promise<{ g: string; code: string }> {
  const g = (await call(d, admin, "create_group", { name: "Ski", display_name: "Admin" })).group_id;
  const inv = await call(d, admin, "create_invite", { group_id: g, requires_approval: true });
  return { g, code: inv.code };
}

// ---------------------------------------------------------------------
// Token actions
// ---------------------------------------------------------------------

test("register: checked values, iPhone hex kept lower case, a token moves to whoever registers it", async () => {
  const d = depsWith(new FakePush());
  const a = await user("a"), b = await user("b");
  for (const body of [
    { token: hex("a"), platform: "web" },
    { token: hex("a"), platform: "ios", env: "dev" },
    { token: "zz" + hex("a"), platform: "ios" },
    { token: "short", platform: "android" },
    { token: "has space and more chars", platform: "android" },
    { platform: "ios" },
  ]) {
    eq((await handle(d, a, "register_push_token", body)).body, { error: "invalid_input" }, `refused ${JSON.stringify(body)}`);
  }
  await call(d, a, "register_push_token", { token: hex("A"), platform: "ios", env: "sandbox" });
  eq(await tokensOf(a), [hex("a")], "stored lower case");
  const [row] = await sql`select platform, env from public.push_tokens where token = ${hex("a")}`;
  eq([row.platform, row.env], ["ios", "sandbox"], "platform and env");
  await call(d, a, "register_push_token", { token: fcmTok("x"), platform: "android" });
  const [env] = await sql`select env from public.push_tokens where token = ${fcmTok("x")}`;
  eq(env.env, "prod", "env defaults to prod");
  // a shared phone: b signs in on a's device
  await call(d, b, "register_push_token", { token: hex("a"), platform: "ios", env: "prod" });
  eq([await tokensOf(a), await tokensOf(b)], [[fcmTok("x")], [hex("a")]], "the token moved to b");
  // unregister: only my own; harmless when missing
  await call(d, a, "unregister_push_token", { token: hex("a") });
  eq(await tokensOf(b), [hex("a")], "a cannot remove b's token");
  await call(d, b, "unregister_push_token", { token: hex("A") });
  eq(await tokensOf(b), [], "b removed it (any letter case)");
  await call(d, b, "unregister_push_token", { token: hex("c") });
  eq((await handle(d, b, "unregister_push_token", {})).body, { error: "invalid_input" }, "no token");
});

test("at most 10 devices per person: the oldest registration goes", async () => {
  const d = depsWith(new FakePush());
  const a = await user("a");
  const toks = [..."0123456789ab"].map(hex);
  for (const t of toks) {
    await call(d, a, "register_push_token", { token: t, platform: "ios" });
    await sql`update public.push_tokens set updated_at = now() - interval '1 hour' + make_interval(secs => ${toks.indexOf(t)})
              where token = ${t}`;
  }
  eq(await tokensOf(a), toks.slice(2).sort(), "the two oldest were dropped");
  // registering an old one again keeps it fresh: it is the newest now
  await call(d, a, "register_push_token", { token: toks[2], platform: "ios" });
  await call(d, a, "register_push_token", { token: hex("c"), platform: "ios" });
  eq((await tokensOf(a)).includes(toks[2]), true, "re-registered token kept");
  eq((await tokensOf(a)).includes(toks[3]), false, "the next oldest went");
});

test("no app can read or write the token tables", async () => {
  const a = await user("a");
  await sql`insert into public.push_tokens (token, user_id, platform) values (${hex("d")}, ${a}, 'ios')`;
  for (const role of ["authenticated", "anon"]) {
    let refused = false;
    try {
      await sql.begin(async (tx) => {
        await tx`select set_config('request.jwt.claims', ${JSON.stringify({ sub: a, role })}, true),
                        set_config('role', ${role}, true)`;
        await tx`select token from public.push_tokens`;
      });
    } catch (e) {
      refused = (e as { code?: string }).code === "42501";
    }
    eq(refused, true, `${role} has no access to push_tokens`);
  }
});

// ---------------------------------------------------------------------
// The send after a join request
// ---------------------------------------------------------------------

test("a request sends one push per admin device, the payload is the group id only, the requester is left out", async () => {
  const push = new FakePush();
  const d = depsWith(push);
  const admin = await user("admin"), admin2 = await user("admin2"), member = await user("member"), asker = await user("asker", true);
  const g = (await call(d, admin, "create_group", { name: "Ski", display_name: "Admin" })).group_id;
  const [open] = await sql`select code from public.invites where group_id = ${g} and revoked_at is null`;
  await call(d, admin2, "join_group", { code: open.code, display_name: "A2" });
  await call(d, member, "join_group", { code: open.code, display_name: "M" });
  await call(d, admin, "set_member_role", { group_id: g, user_id: admin2, role: "admin" });
  const { code } = await call(d, admin, "create_invite", { group_id: g, requires_approval: true });
  await call(d, admin, "register_push_token", { token: hex("1"), platform: "ios" });
  await call(d, admin2, "register_push_token", { token: fcmTok("2"), platform: "android" });
  await call(d, member, "register_push_token", { token: hex("3"), platform: "ios" });
  await call(d, asker, "register_push_token", { token: hex("4"), platform: "ios" });
  eq(push.sent.length, 0, "joining an open invite sends nothing");

  eq((await call(d, asker, "join_group", { code, display_name: "Asker" })).status, "pending", "pending");
  eq(push.sent.map((s) => s.token).sort(), [fcmTok("2"), hex("1")].sort(), "both admins, not the member or the asker");
  eq(push.sent.map((s) => s.msg), [{ kind: "join_request", groupId: g }, { kind: "join_request", groupId: g }], "only the group id");

  // the requester is left out even if they hold an admin's role somewhere
  push.sent = [];
  await sql`delete from public.push_sent where group_id = ${g}`;
  await notifyAdmins(d, g, admin);
  eq(push.sent.map((s) => s.token), [fcmTok("2")], "the asking admin is left out");

  // approve, reject, cancel: no push
  push.sent = [];
  await sql`delete from public.push_sent where group_id = ${g}`;
  const [q] = await sql`select id from public.join_requests where group_id = ${g} and status = 'pending'`;
  await call(d, admin, "decide_join_request", { request_id: q.id, approve: true });
  eq(push.sent.length, 0, "approving sends nothing");
});

test("collapse: one push per group per 10 minutes", async () => {
  const push = new FakePush();
  const d = depsWith(push);
  const admin = await user("admin");
  const { g, code } = await approvalGroup(d, admin);
  await call(d, admin, "register_push_token", { token: hex("5"), platform: "ios" });
  await call(d, await user("x", true), "join_group", { code, display_name: "X" });
  await call(d, await user("y", true), "join_group", { code, display_name: "Y" });
  eq(push.sent.length, 1, "the second request within 10 minutes sends nothing");
  await sql`update public.push_sent set last_at = now() - interval '11 minutes' where group_id = ${g}`;
  await call(d, await user("z", true), "join_group", { code, display_name: "Z" });
  eq(push.sent.length, 2, "after 10 minutes the next one goes");
  // a reclaim request counts too, and shares the slot
  const guest = await user("guest", true);
  const open = await call(d, admin, "create_invite", { group_id: g });
  await call(d, guest, "join_group", { code: open.code, display_name: "Guest" });
  await sql`update public.push_sent set last_at = now() - interval '11 minutes' where group_id = ${g}`;
  eq((await call(d, await user("lost", true), "request_reclaim", { code: open.code, member_id: guest })).status, "pending", "reclaim");
  eq(push.sent.length, 3, "a reclaim request notifies");
});

test("no one to tell, or no keys: nothing sent and the slot not taken", async () => {
  const push = new FakePush();
  const d = depsWith(push);
  const admin = await user("admin");
  const { g, code } = await approvalGroup(d, admin);
  await call(d, await user("x", true), "join_group", { code, display_name: "X" });
  eq([push.sent.length, (await sql`select 1 from public.push_sent where group_id = ${g}`).length], [0, 0], "admin without a device");
  await call(d, admin, "register_push_token", { token: fcmTok("6"), platform: "android" });
  push.off.add("android");
  await call(d, await user("y", true), "join_group", { code, display_name: "Y" });
  eq([push.sent.length, (await sql`select 1 from public.push_sent where group_id = ${g}`).length], [0, 0], "provider not ready");
  push.off.clear();
  await call(d, await user("z", true), "join_group", { code, display_name: "Z" });
  eq(push.sent.length, 1, "keys added: the next request is sent");
});

test("a dead token is deleted; a failed or throwing send keeps it and never changes the join answer", async () => {
  const push = new FakePush();
  const d = depsWith(push);
  const admin = await user("admin");
  const { g, code } = await approvalGroup(d, admin);
  for (const [t, p] of [[hex("7"), "ios"], [fcmTok("8"), "android"], [hex("9"), "ios"], [hex("e"), "ios"]] as const) {
    await call(d, admin, "register_push_token", { token: t, platform: p });
  }
  push.answers.set(hex("7"), "gone").set(fcmTok("8"), "gone").set(hex("9"), "failed").set(hex("e"), "throw");
  eq((await call(d, await user("x", true), "join_group", { code, display_name: "X" })).status, "pending", "answer unchanged");
  eq(await tokensOf(admin), [hex("9"), hex("e")].sort(), "gone tokens deleted, failed ones kept");
  // the join answer never depends on the database step of the push either
  const broken: Deps = { ...d, push: { ready: () => true, send: () => Promise.reject(new Error("x")) } };
  await sql`delete from public.push_sent where group_id = ${g}`;
  eq((await call(broken, await user("y", true), "join_group", { code, display_name: "Y" })).status, "pending", "still pending");
});

test("waitUntil gets the send, and the answer does not wait for it", async () => {
  const handed: Promise<unknown>[] = [];
  let release!: () => void;
  const gate = new Promise<void>((r) => (release = r));
  const slow: PushSender = { ready: () => true, send: async () => (await gate, "ok") };
  const d: Deps = { ...depsWith(slow), waitUntil: (p) => void handed.push(p) };
  const admin = await user("admin");
  const { code } = await approvalGroup(d, admin);
  await call(d, admin, "register_push_token", { token: hex("f"), platform: "ios" });
  eq((await call(d, await user("x", true), "join_group", { code, display_name: "X" })).status, "pending", "answered first");
  eq(handed.length, 1, "handed to waitUntil");
  release();
  await Promise.all(handed);
});

// ---------------------------------------------------------------------
// Account deletion, guest merge, keepalive
// ---------------------------------------------------------------------

test("tokens go with the account, move with a guest merge, and age out after 60 days", async () => {
  const d = depsWith(new FakePush());
  const gone = await user("gone");
  await call(d, gone, "register_push_token", { token: hex("1"), platform: "ios" });
  await call(d, gone, "delete_my_account");
  eq((await sql`select 1 from public.push_tokens where token = ${hex("1")}`).length, 0, "deleted with the account");

  const guest = await user("guest", true), acct = await user("acct");
  await call(d, guest, "register_push_token", { token: fcmTok("g"), platform: "android" });
  await call(d, acct, "register_push_token", { token: hex("2"), platform: "ios" });
  const { ticket } = await call(d, guest, "create_merge_ticket");
  await call(d, acct, "merge_guest", { ticket });
  eq(await tokensOf(acct), [fcmTok("g"), hex("2")].sort(), "the guest's device is the account's now");

  await sql`update public.push_tokens set updated_at = now() - interval '61 days' where token = ${hex("2")}`;
  await sql`update private.heartbeat set cleaned_at = null where id = 1`;
  await handle(d, null, "keepalive", {});
  eq(await tokensOf(acct), [fcmTok("g")], "not registered again for 60 days: deleted");
});

// ---------------------------------------------------------------------
// The real providers, on a stand-in network
// ---------------------------------------------------------------------

async function pem(key: CryptoKey): Promise<string> {
  const der = new Uint8Array(await crypto.subtle.exportKey("pkcs8", key));
  let s = "";
  for (const b of der) s += String.fromCharCode(b);
  return `-----BEGIN PRIVATE KEY-----\n${btoa(s).replace(/(.{64})/g, "$1\n")}\n-----END PRIVATE KEY-----\n`;
}

function b64urlDecode(s: string): Uint8Array<ArrayBuffer> {
  const bin = atob(s.replace(/-/g, "+").replace(/_/g, "/") + "===".slice((s.length + 3) % 4));
  const out = new Uint8Array(new ArrayBuffer(bin.length));
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

interface Seen {
  url: string;
  init: RequestInit;
}

function network(answer: (url: string) => Response): { fetch: (u: string, i?: RequestInit) => Promise<Response>; seen: Seen[] } {
  const seen: Seen[] = [];
  return { seen, fetch: (url, init = {}) => (seen.push({ url, init }), Promise.resolve(answer(url))) };
}

test("missing secrets: not ready, nothing fetched", async () => {
  const net = network(() => new Response("", { status: 500 }));
  const s = realPushSender(() => undefined, net.fetch);
  eq([s.ready("ios"), s.ready("android")], [false, false], "neither ready");
  const half = realPushSender((n) => (n === "APNS_KEY_P8" ? "x" : undefined), net.fetch);
  eq(half.ready("ios"), false, "one of four APNs secrets is not enough");
  const bad = realPushSender((n) => (n === "FCM_SERVICE_ACCOUNT_JSON" ? "{not json" : undefined), net.fetch);
  eq(bad.ready("android"), false, "an unreadable service account is not ready");
  eq(net.seen.length, 0, "nothing fetched");
});

test("FCM service account text: raw line breaks inside the private key are repaired, nothing else is loosened", async () => {
  const keys = await crypto.subtle.generateKey(
    { name: "RSASSA-PKCS1-v1_5", modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: "SHA-256" },
    true, ["sign", "verify"]);
  const sa = {
    type: "service_account", project_id: "gudi-test", private_key: await pem(keys.privateKey),
    client_email: "push@example.iam.gserviceaccount.com",
  };
  const file = JSON.stringify(sa, null, 2); // as Firebase writes the file: the key's breaks are \n escapes
  const pasted = file.replace(/\\n/g, "\n"); // what a form can do to it: the escapes become real line breaks
  let refused = false;
  try {
    JSON.parse(pasted);
  } catch {
    refused = true;
  }
  eq(refused, true, "plain JSON.parse refuses the pasted text (the live failure)");
  eq(parseServiceAccount(file)?.private_key, sa.private_key, "the file as it is");
  eq(parseServiceAccount(pasted)?.private_key, sa.private_key, "line breaks pasted raw");
  eq(parseServiceAccount(JSON.stringify(sa))?.client_email, sa.client_email, "one line");
  eq(parseServiceAccount("\uFEFF" + file + "\n")?.project_id, "gudi-test", "a leading mark and trailing line");
  eq(parseServiceAccount(JSON.stringify(pasted))?.project_id, "gudi-test", "wrapped in one more pair of quotes");
  eq(parseServiceAccount(JSON.stringify({ ...sa, project_id: "" })), null, "a missing field is refused");
  eq(parseServiceAccount("{not json"), null, "not JSON");
  eq(parseServiceAccount("MIIEvgIBADANBg\\nabcd"), null, "only a key body");
  const s = realPushSender((n) => (n === "FCM_SERVICE_ACCOUNT_JSON" ? pasted : undefined), network(() => new Response("", { status: 500 })).fetch);
  eq(s.ready("android"), true, "the pasted text is a ready sender");
  const signed = new FcmSender(parseServiceAccount(pasted)!, network((url) =>
    url.startsWith("https://oauth2.googleapis.com/") ? Response.json({ access_token: "ya29.test", expires_in: 3599 }) : new Response("{}", { status: 200 })
  ).fetch);
  eq(await signed.send("tok", { kind: "join_request", groupId: "11111111-2222-3333-4444-555555555555" }), "ok", "the repaired key signs and sends");
});

test("APNs: signed ES256 token, the right host and headers, loc-key payload; 410 and BadDeviceToken are gone", async () => {
  const keys = await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, ["sign", "verify"]);
  const cfg = { keyP8: await pem(keys.privateKey), keyId: "KEYID12345", teamId: "TEAM123456", topic: "io.example.app" };
  let status = 200, body = "";
  const net = network(() => new Response(body, { status }));
  const s = new ApnsSender(cfg, net.fetch);
  const msg: PushMessage = { kind: "join_request", groupId: "11111111-2222-3333-4444-555555555555" };

  eq(await s.send(hex("a"), "prod", msg), "ok", "200 is ok");
  const r = net.seen[0];
  eq(r.url, `https://api.push.apple.com/3/device/${hex("a")}`, "production host");
  const h = r.init.headers as Record<string, string>;
  eq([h["apns-topic"], h["apns-push-type"], h["apns-collapse-id"]], [cfg.topic, "alert", msg.groupId], "headers");
  eq(JSON.parse(r.init.body as string), { aps: { alert: { "loc-key": "push_join_request" }, sound: "default" }, group_id: msg.groupId }, "payload");
  const [hd, cl, sig] = h.authorization.replace("bearer ", "").split(".");
  eq(JSON.parse(new TextDecoder().decode(b64urlDecode(hd))), { alg: "ES256", kid: cfg.keyId }, "jwt header");
  eq(JSON.parse(new TextDecoder().decode(b64urlDecode(cl))).iss, cfg.teamId, "jwt issuer");
  const ok = await crypto.subtle.verify({ name: "ECDSA", hash: "SHA-256" }, keys.publicKey, b64urlDecode(sig),
    new TextEncoder().encode(`${hd}.${cl}`));
  eq(ok, true, "signature verifies with the public key");

  await s.send(hex("a"), "sandbox", msg);
  eq(net.seen[1].url.startsWith("https://api.sandbox.push.apple.com/3/device/"), true, "sandbox host");
  eq((net.seen[1].init.headers as Record<string, string>).authorization, h.authorization, "provider token cached");

  status = 410, body = JSON.stringify({ reason: "Unregistered" });
  eq(await s.send(hex("a"), "prod", msg), "gone", "410");
  status = 400, body = JSON.stringify({ reason: "BadDeviceToken" });
  eq(await s.send(hex("a"), "prod", msg), "gone", "BadDeviceToken");
  status = 400, body = JSON.stringify({ reason: "BadCollapseId" });
  eq(await s.send(hex("a"), "prod", msg), "failed", "another 400");
  status = 503, body = "";
  eq(await s.send(hex("a"), "prod", msg), "failed", "503");
});

test("FCM v1: RS256 assertion, OAuth token cached, data-only message; UNREGISTERED and NOT_FOUND are gone", async () => {
  const keys = await crypto.subtle.generateKey(
    { name: "RSASSA-PKCS1-v1_5", modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: "SHA-256" },
    true, ["sign", "verify"]);
  const sa = { client_email: "push@example.iam.gserviceaccount.com", private_key: await pem(keys.privateKey), project_id: "gudi-test" };
  let send = () => new Response("{}", { status: 200 });
  const net = network((url) =>
    url.startsWith("https://oauth2.googleapis.com/") ? Response.json({ access_token: "ya29.test", expires_in: 3599 }) : send()
  );
  const s = new FcmSender(sa, net.fetch);
  const msg: PushMessage = { kind: "join_request", groupId: "11111111-2222-3333-4444-555555555555" };

  eq(await s.send(fcmTok("a"), msg), "ok", "ok");
  eq(net.seen.map((x) => x.url), ["https://oauth2.googleapis.com/token", "https://fcm.googleapis.com/v1/projects/gudi-test/messages:send"], "oauth then send");
  const assertion = new URLSearchParams(net.seen[0].init.body as string).get("assertion")!;
  const [hd, cl, sig] = assertion.split(".");
  const claims = JSON.parse(new TextDecoder().decode(b64urlDecode(cl)));
  eq([claims.iss, claims.scope, claims.aud], [sa.client_email, "https://www.googleapis.com/auth/firebase.messaging", "https://oauth2.googleapis.com/token"], "claims");
  eq(await crypto.subtle.verify({ name: "RSASSA-PKCS1-v1_5" }, keys.publicKey, b64urlDecode(sig), new TextEncoder().encode(`${hd}.${cl}`)), true, "assertion verifies");
  const m = JSON.parse(net.seen[1].init.body as string).message;
  eq(m, { token: fcmTok("a"), data: { type: "join_request", group_id: msg.groupId }, android: { priority: "high", collapse_key: msg.groupId, ttl: "86400s" } }, "data-only message");
  eq((net.seen[1].init.headers as Record<string, string>).authorization, "Bearer ya29.test", "bearer");

  send = () => Response.json({ error: { status: "NOT_FOUND", details: [{ errorCode: "UNREGISTERED" }] } }, { status: 404 });
  eq(await s.send(fcmTok("a"), msg), "gone", "UNREGISTERED");
  send = () => Response.json({ error: { status: "NOT_FOUND" } }, { status: 404 });
  eq(await s.send(fcmTok("a"), msg), "gone", "NOT_FOUND");
  send = () => Response.json({ error: { status: "INTERNAL" } }, { status: 500 });
  eq(await s.send(fcmTok("a"), msg), "failed", "500");
  eq(net.seen.filter((x) => x.url.includes("oauth2")).length, 1, "one OAuth exchange for all sends");
});
