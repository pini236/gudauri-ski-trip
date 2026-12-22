// The server's actions (decision 40). Apps call them over HTTP through
// index.ts: POST /functions/v1/api/<action> with a JSON body.
//
// Every action runs in one database transaction: all of it happens, or
// none of it. The function connects as the database's owner, so the row
// rules (which guard what apps read and write directly) do NOT apply
// here: every action checks by itself who may do it (requireMember,
// requireAdmin...), and a missing check opens other people's groups.
// tests/api.test.ts holds a matrix of every action against a stranger, a
// member and an admin, and fails when an action is added without a row
// in it. The guard triggers in server/supabase/migrations/ still run.
//
// Errors are short codes (for example "not_admin"); each app maps them
// to a message in its own language. The contract (every action, field,
// answer and error code) is server/CONTRACT.md.

import type postgres from "postgres";
import { buildStatus } from "./mta_status.ts";
import type { Env, Platform, PushSender } from "./push.ts";
import { TRAIL_KEYS } from "./trail_keys.ts";
import { buildAnswer, fetchOpenMeteo, openMeteoUrl, type Thresholds } from "./weather.ts";

type Sql = postgres.Sql;
type Tx = postgres.TransactionSql;
type Body = Record<string, unknown>;

// The private "dayrec" bucket (ski-day recordings), as much of it as the actions need. index.ts gives the real one.
export interface DayStorage {
  signUpload: (path: string) => Promise<string>; // a signed URL for one PUT to one path (2 hours, overwrites)
  list: (dir: string) => Promise<Record<string, number>>; // file name to bytes
  move: (from: string, to: string) => Promise<void>;
  remove: (paths: string[]) => Promise<void>; // a missing path is not an error
}

export interface Deps {
  sql: Sql;
  // Deletes a user from Supabase Auth (cascades to their profile and
  // everything that references it). In production: the Auth admin API.
  deleteAuthUser: (id: string) => Promise<void>;
  log?: (entry: Record<string, unknown>) => void;
  // Fetches JSON from the outside (Open-Meteo). Missing: the real network. The tests give a stand-in.
  fetchJson?: (url: string) => Promise<unknown>;
  // Fetches a page as text (the MTA status pages). Missing: the real network.
  fetchText?: (url: string) => Promise<string>;
  now?: () => Date;
  // Push to group admins (push.ts). Missing: no push is ever sent (the tests give a fake one).
  push?: PushSender;
  // Recordings' files. Missing: dayrec_upload_begin answers "off".
  storage?: DayStorage;
  // Keeps the function alive after the answer for work that must not delay it (EdgeRuntime.waitUntil in index.ts).
  // Missing (the tests): that work is awaited before the answer, so a test sees its result.
  waitUntil?: (p: Promise<unknown>) => void;
}

export interface Result {
  status: number;
  body: unknown;
  // Cache-Control for the public reads (weather, status). Absent: no cache.
  cache?: string;
}

export class ApiError extends Error {
  constructor(public code: string, public status = 400) {
    super(code);
  }
}

// Abuse protection: the numbers are in one place, private.limits() in the
// database (server/supabase/migrations/), read here inside the queries.

const CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ"; // no I or O
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const TRIP_FIELDS = [
  "destination",
  "out_date", "out_flight", "out_from", "out_to", "out_departs", "out_arrives",
  "ret_date", "ret_flight", "ret_from", "ret_to", "ret_departs", "ret_arrives",
  "ski_from", "ski_to",
] as const;

// ---------------------------------------------------------------------
// Input
// ---------------------------------------------------------------------

function uuid(body: Body, key: string): string {
  const v = body[key];
  if (typeof v !== "string" || !UUID.test(v)) throw new ApiError("invalid_input");
  return v.toLowerCase();
}

function optUuid(body: Body, key: string): string | null {
  return body[key] == null ? null : uuid(body, key);
}

function str(body: Body, key: string): string {
  const v = body[key];
  if (typeof v !== "string") throw new ApiError("invalid_input");
  return v;
}

function optDate(body: Body, key: string): string | null {
  const v = body[key];
  if (v == null) return null;
  if (typeof v !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(v) || isNaN(Date.parse(v))) {
    throw new ApiError("invalid_input");
  }
  return v;
}

function bool(body: Body, key: string, fallback: boolean): boolean {
  const v = body[key];
  if (v == null) return fallback;
  if (typeof v !== "boolean") throw new ApiError("invalid_input");
  return v;
}

// A display name: spaces collapsed, 1 to 40 characters, no control characters.
export function cleanName(v: unknown): string {
  if (typeof v !== "string") throw new ApiError("invalid_name");
  const s = v.replace(/\s+/g, " ").trim();
  if ([...s].length < 1 || [...s].length > 40 || /\p{Cc}/u.test(s)) throw new ApiError("invalid_name");
  return s;
}

// A group's name: 1 to 60 characters, no control characters. Same error as a person's name, so the apps show the same message.
function groupName(v: unknown): string {
  if (typeof v !== "string") throw new ApiError("invalid_name");
  const s = v.trim();
  if ([...s].length < 1 || [...s].length > 60 || /\p{Cc}/u.test(s)) throw new ApiError("invalid_name");
  return s;
}

// Six letters typed by a person (case and dashes ignored), or a link token.
function normalizeCode(v: unknown): { kind: "code" | "token" | "bad"; value: string } {
  if (typeof v !== "string") return { kind: "bad", value: "" };
  const letters = v.replace(/[\s-]/g, "").toUpperCase();
  if (/^[A-Z]{6}$/.test(letters)) return { kind: "code", value: letters };
  const t = v.trim();
  if (t.length >= 32 && t.length <= 64) return { kind: "token", value: t };
  return { kind: "bad", value: "" };
}

// ---------------------------------------------------------------------
// Random values
// ---------------------------------------------------------------------

function randomCode(): string {
  let out = "";
  while (out.length < 6) {
    const bytes = crypto.getRandomValues(new Uint8Array(12));
    for (const b of bytes) {
      // 240 = 24 * 10: drop the rest so every letter is equally likely.
      if (b < 240 && out.length < 6) out += CODE_ALPHABET[b % 24];
    }
  }
  return out;
}

export function randomToken(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(24));
  return btoa(String.fromCharCode(...bytes)).replace(/\+/g, "-").replace(/\//g, "_");
}

async function sha256(s: string): Promise<string> {
  const d = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s));
  return [...new Uint8Array(d)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

// ---------------------------------------------------------------------
// Checks
// ---------------------------------------------------------------------

async function isRegistered(tx: Tx, user: string): Promise<boolean> {
  const [r] = await tx`select not is_anonymous as ok from auth.users where id = ${user}`;
  return !!r?.ok;
}

async function requireRegistered(tx: Tx, user: string) {
  if (!(await isRegistered(tx, user))) throw new ApiError("must_register", 403);
}

async function role(tx: Tx, group: string, user: string): Promise<string | null> {
  const [r] = await tx`select role from public.group_members where group_id = ${group} and user_id = ${user}`;
  return r?.role ?? null;
}

async function requireMember(tx: Tx, group: string, user: string) {
  if (!(await role(tx, group, user))) throw new ApiError("not_member", 403);
}

async function requireAdmin(tx: Tx, group: string, user: string) {
  if ((await role(tx, group, user)) !== "admin") throw new ApiError("not_admin", 403);
}

// Serializes changes to one group's membership (two people joining the
// last free place, two admins removing each other).
async function lockGroup(tx: Tx, group: string): Promise<boolean> {
  const r = await tx`select 1 from public.groups where id = ${group} for update`;
  return r.length > 0;
}

async function audit(
  tx: Tx, user: string | null, action: string,
  group: string | null = null, target: string | null = null, details: Body = {},
) {
  await tx`insert into private.audit_log (user_id, action, group_id, target, details)
           values (${user}, ${action}, ${group}, ${target}, ${tx.json(details as postgres.JSONValue)})`;
}

// ---------------------------------------------------------------------
// Invites
// ---------------------------------------------------------------------

interface Invite {
  id: string;
  group_id: string;
  requires_approval: boolean;
}

async function newCode(tx: Tx): Promise<string> {
  for (;;) {
    const c = randomCode();
    const r = await tx`select 1 from public.invites where code = ${c}`;
    if (r.length === 0) return c;
  }
}

// Too many wrong guesses by this person, or (for six-letter codes, the
// only guessable kind) from this network address. There is no limit for
// everyone together: it let anyone close joining by code for all (R-13).
async function attemptsBlocked(tx: Tx, user: string, short: boolean, ipKey: string | null): Promise<boolean> {
  const [r] = await tx`
    select
      count(*) filter (where user_id = ${user} and at > now() - interval '15 minutes') as mine15,
      count(*) filter (where user_id = ${user}) as mine_day,
      count(*) filter (where ip_key = ${ipKey} and at > now() - interval '1 hour') as address_hour,
      (select private.limits()) as l
    from private.invite_attempts
    where not ok and at > now() - interval '1 day' and (user_id = ${user} or ip_key = ${ipKey})`;
  const l = r.l as Record<string, number>;
  return Number(r.mine15) >= l.fails_per_15_min ||
    Number(r.mine_day) >= l.fails_per_day ||
    (short && ipKey !== null && Number(r.address_hour) >= l.fails_per_ip_hour);
}

// Protection mode (R-13): so many wrong guesses in the whole system this hour that a right six-letter code may be one
// a crowd of addresses guessed. It still works, but asks an admin instead of joining; links are not affected.
async function guarded(tx: Tx): Promise<boolean> {
  const [r] = await tx`
    select count(*) >= (private.limits() ->> 'guard_fails_per_hour')::int as on
    from private.invite_attempts where not ok and at > now() - interval '1 hour'`;
  return !!r.on;
}

// A working invite for a code or token, counting the attempt. In protection mode a six-letter code needs approval.
async function useCode(tx: Tx, user: string, raw: unknown, meta: Meta): Promise<{ invite?: Invite; status: string }> {
  const key = normalizeCode(raw);
  const ipKey = meta.ipKey ?? null;
  // One guess at a time per person, so two at once cannot both pass the count (R-20).
  await tx`select pg_advisory_xact_lock(hashtext('invite_attempts'), hashtext(${user}))`;
  if (await attemptsBlocked(tx, user, key.kind !== "token", ipKey)) {
    await audit(tx, user, "invite_rate_limited");
    return { status: "rate_limited" };
  }
  let invite: Invite | undefined;
  if (key.kind !== "bad") {
    const rows = await tx<Invite[]>`
      select i.id, i.group_id, i.requires_approval
      from public.invites i join public.groups g on g.id = i.group_id
      where ${key.kind === "code" ? tx`i.code = ${key.value}` : tx`i.token = ${key.value}`}
        and i.revoked_at is null
        and (i.max_uses is null or i.uses < i.max_uses)
        and coalesce(i.expires_at, (g.ends_on + 1)::timestamptz, i.created_at + interval '90 days') > now()`;
    invite = rows[0];
  }
  await tx`insert into private.invite_attempts (user_id, ok, ip_key) values (${user}, ${!!invite}, ${ipKey})`;
  if (invite && key.kind === "code" && !invite.requires_approval && (await guarded(tx))) {
    await audit(tx, user, "invite_guarded", invite.group_id);
    invite = { ...invite, requires_approval: true };
  }
  return invite ? { invite, status: "ok" } : { status: "invalid_code" };
}

// ---------------------------------------------------------------------
// Membership
// ---------------------------------------------------------------------

async function addMember(tx: Tx, group: string, user: string, name: string, memberRole = "member") {
  const [r] = await tx`select count(*)::int as n, (private.limits() ->> 'members_per_group')::int as max from public.group_members where group_id = ${group}`;
  if (r.n >= r.max) throw new ApiError("group_full", 409);
  await tx`insert into public.group_members (group_id, user_id, role, display_name)
           values (${group}, ${user}, ${memberRole}, ${name})`;
}

// After someone leaves: no members left, delete the group; no admin
// left, the earliest registered member becomes admin; nobody registered,
// the group waits for a registered member to claim it.
async function afterMemberLeft(tx: Tx, group: string) {
  const [r] = await tx`
    select count(*)::int as members, count(*) filter (where role = 'admin')::int as admins
    from public.group_members where group_id = ${group}`;
  if (r.members === 0) {
    await tx`delete from public.groups where id = ${group}`;
    return;
  }
  if (r.admins > 0) return;
  const [next] = await tx`
    select m.user_id from public.group_members m join auth.users u on u.id = m.user_id
    where m.group_id = ${group} and not u.is_anonymous
    order by m.joined_at, m.user_id limit 1`;
  if (next) {
    await tx`update public.group_members set role = 'admin' where group_id = ${group} and user_id = ${next.user_id}`;
    await audit(tx, null, "admin_promoted", group, next.user_id);
  }
}

async function copyTrip(tx: Tx, trip: string, owner: string, enteredBy: string): Promise<string> {
  const [r] = await tx`
    insert into public.trips (owner_id, destination,
      out_date, out_flight, out_from, out_to, out_departs, out_arrives,
      ret_date, ret_flight, ret_from, ret_to, ret_departs, ret_arrives, ski_from, ski_to, entered_by)
    select ${owner}, destination,
      out_date, out_flight, out_from, out_to, out_departs, out_arrives,
      ret_date, ret_flight, ret_from, ret_to, ret_departs, ret_arrives, ski_from, ski_to, ${enteredBy}
    from public.trips where id = ${trip}
    returning id`;
  return r.id;
}

// Move what belongs to `from` into `to`.
//   group null: everything (a guest merging into their own account).
//   group set:  only that group ("I'm already in the group", approved by
//               its admin, who must not hand out access to other groups;
//               so the trip is copied, not moved).
async function absorb(tx: Tx, from: string, to: string, group: string | null) {
  if (group === null) {
    await tx`update public.trips set owner_id = ${to} where owner_id = ${from}`;
    await tx`update public.trips set entered_by = ${to} where entered_by = ${from}`;
  }
  const rows = await tx`
    select group_id, display_name, trip_id, joined_at from public.group_members
    where user_id = ${from} and (${group}::uuid is null or group_id = ${group}::uuid)`;
  for (const m of rows) {
    let trip: string | null = m.trip_id;
    if (group !== null && trip) trip = await copyTrip(tx, trip, to, to);
    await tx`delete from public.group_members where group_id = ${m.group_id} and user_id = ${from}`;
    const has = await tx`select 1 from public.group_members where group_id = ${m.group_id} and user_id = ${to}`;
    if (has.length) {
      await tx`update public.group_members set trip_id = coalesce(trip_id, ${trip})
               where group_id = ${m.group_id} and user_id = ${to}`;
    } else {
      await tx`insert into public.group_members (group_id, user_id, role, display_name, trip_id, joined_at)
               values (${m.group_id}, ${to}, 'member', ${m.display_name}, ${trip}, ${m.joined_at})`;
    }
    await tx`update public.meetups set created_by = ${to} where group_id = ${m.group_id} and created_by = ${from}`;
    await tx`update public.meetups set updated_by = ${to} where group_id = ${m.group_id} and updated_by = ${from}`;
  }
  if (group === null) await tx`delete from public.join_requests where user_id = ${from}`;
  await tx`
    insert into public.scores (user_id, game, best, achieved_at)
    select ${to}, game, best, achieved_at from public.scores where user_id = ${from}
    on conflict (user_id, game) do update set best = excluded.best, achieved_at = excluded.achieved_at
      where excluded.best > public.scores.best`;
}

// A device token as the provider gave it: APNs hex (kept lower case, one form per device), or an FCM registration
// token. Anything else is invalid_input.
function pushToken(v: unknown, platform: Platform): string {
  if (typeof v !== "string") throw new ApiError("invalid_input");
  if (platform === "ios" ? !/^[0-9a-fA-F]{64,200}$/.test(v) : !/^[A-Za-z0-9_:.\-]{20,4096}$/.test(v)) {
    throw new ApiError("invalid_input");
  }
  return platform === "ios" ? v.toLowerCase() : v;
}

// At most push_tokens_per_user devices per person; the oldest registration goes first.
async function trimPushTokens(tx: Tx, user: string) {
  await tx`
    delete from public.push_tokens where token in (
      select token from public.push_tokens where user_id = ${user}
      order by updated_at desc, created_at desc
      offset (private.limits() ->> 'push_tokens_per_user')::int)`;
}

// After a new pending join request (join_group, request_reclaim), after the commit: one push to every admin of the
// group except the requester, at most one per group per 10 minutes (M-16). Never throws into the action; never logs a
// token. A provider that says the token is dead gets it deleted.
export async function notifyAdmins(d: Deps, group: string, requester: string): Promise<void> {
  const push = d.push;
  if (!push) return;
  const rows = await d.sql`
    select t.token, t.platform, t.env from public.push_tokens t
    join public.group_members m on m.user_id = t.user_id
    where m.group_id = ${group} and m.role = 'admin' and t.user_id <> ${requester}`;
  const targets = rows.filter((r) => push.ready(r.platform as Platform));
  // No one to tell (or no keys yet): the slot is not claimed, so the next request can still notify.
  if (!targets.length) return;
  const claimed = await d.sql`
    insert into public.push_sent (group_id, last_at) values (${group}, now())
    on conflict (group_id) do update set last_at = now()
      where public.push_sent.last_at < now() - make_interval(mins => (private.limits() ->> 'push_collapse_min')::int)
    returning 1`;
  if (!claimed.length) return;
  const counts = { ok: 0, gone: 0, failed: 0 };
  await Promise.all(targets.map(async (t) => {
    let r: "ok" | "gone" | "failed";
    try {
      r = await push.send(t.token, t.platform as Platform, t.env as Env, { kind: "join_request", groupId: group });
    } catch (e) {
      console.error(JSON.stringify({ push: "send_error", platform: t.platform, error: String(e).slice(0, 200) }));
      r = "failed";
    }
    counts[r]++;
    if (r === "gone") await d.sql`delete from public.push_tokens where token = ${t.token}`;
  }));
  console.log(JSON.stringify({ push: "join_request", ...counts }));
}

// ---------------------------------------------------------------------
// Ski-day recordings (server/CONTRACT.md, "Ski-day recordings upload"). Nothing here may log a user id or a path.
// ---------------------------------------------------------------------

const DAYREC_FILES = { samples: "samples.jsonl.gz", analysis: "analysis.json", moments: "moments.json" } as const;

function dayrecError(step: string, e: unknown) {
  console.error(JSON.stringify({ dayrec: step, error: (e as Error)?.name ?? "error" }));
}

// Removes the queued files. An entry stays for 3 hours, longer than a signed URL lives, and is then removed once more:
// an upload that was still on its way when the recording was deleted does not survive.
export async function purgeDayrec(d: Deps): Promise<void> {
  if (!d.storage) return;
  const rows = await d.sql`
    select t.folder, t.rec_id, t.at < now() - interval '3 hours' as last from private.dayrec_trash t
    where not exists (select 1 from public.dayrec_uploads u where u.rec_id = t.rec_id and u.folder = t.folder)
    order by t.at limit 500`;
  for (const r of rows) {
    try {
      await d.storage.remove(Object.values(DAYREC_FILES).map((f) => `${r.folder}/${r.rec_id}/${f}`));
      if (r.last) await d.sql`delete from private.dayrec_trash where folder = ${r.folder} and rec_id = ${r.rec_id}`;
    } catch (e) {
      dayrecError("purge", e);
    }
  }
}

// Whether uploads are on: the switch in private.limits(), not past the deletion date, and the quota guard not tripped.
// dayrec_upload_begin refuses with "off" otherwise, and dayrec_config tells the apps the same before they create an
// identity. Takes the pool or a transaction.
async function dayrecOn(q: Sql | Tx, now: Date): Promise<boolean> {
  const [{ l, stopped }] = await q`
    select private.limits() as l, exists (select 1 from private.dayrec_quota_stop) as stopped`;
  return l.dayrec_upload === true && !stopped && now.toISOString().slice(0, 10) < l.dayrec_delete_after;
}

// GET, no session: {upload} and nothing else. Any failure reads as off, and is not cached.
async function dayrecConfig(d: Deps): Promise<Result> {
  try {
    const upload = await dayrecOn(d.sql, d.now?.() ?? new Date());
    return { status: 200, body: { upload }, cache: "public, max-age=300, s-maxage=300" };
  } catch {
    return { status: 200, body: { upload: false } };
  }
}

// Hourly (sweep_dayrec) and in the keepalive: uploads that were begun and not done within 3 hours (an URL lives 2, so
// one that finishes late still has its row), queued and unmoved files, and files older than 3 hours that no row owns.
export async function sweepDayrec(d: Deps): Promise<void> {
  await d.sql`delete from public.dayrec_uploads where done_at is null and begun_at < now() - interval '3 hours'`;
  await moveDayrec(d);
  await purgeDayrec(d);
  if (!d.storage) return;
  const orphans = await d.sql`
    select o.name from storage.objects o
    where o.bucket_id = 'dayrec' and o.created_at < now() - interval '3 hours'
      and not exists (select 1 from public.dayrec_uploads u
                      where o.name like u.folder::text || '/' || u.rec_id::text || '/%'
                         or o.name like u.user_id::text || '/' || u.rec_id::text || '/%')
    limit 500`;
  if (orphans.length) await d.storage.remove(orphans.map((o) => o.name));
}

// After a guest merge: the files follow their row into the account's folder. A failure leaves `folder` as it was, and
// the daily keepalive tries again.
export async function moveDayrec(d: Deps): Promise<void> {
  if (!d.storage) return;
  const rows = await d.sql`select rec_id, folder, user_id from public.dayrec_uploads where folder <> user_id limit 200`;
  for (const r of rows) {
    const from = `${r.folder}/${r.rec_id}`, to = `${r.user_id}/${r.rec_id}`;
    try {
      const there = await d.storage.list(to);
      for (const name of Object.keys(await d.storage.list(from))) {
        if (!(name in there)) await d.storage.move(`${from}/${name}`, `${to}/${name}`);
      }
      await d.sql.begin(async (tx) => {
        await tx`update public.dayrec_uploads set folder = ${r.user_id} where rec_id = ${r.rec_id} and folder = ${r.folder}`;
        await tx`insert into private.dayrec_trash (folder, rec_id) values (${r.folder}, ${r.rec_id})
                 on conflict (folder, rec_id) do update set at = now()`;
      });
    } catch (e) {
      dayrecError("move", e);
    }
  }
}

// Leave every group (keeping each one administered), before deleting a user.
async function leaveAllGroups(tx: Tx, user: string) {
  const groups = await tx`select group_id from public.group_members where user_id = ${user} order by group_id`;
  for (const g of groups) {
    await lockGroup(tx, g.group_id);
    await tx`delete from public.group_members where group_id = ${g.group_id} and user_id = ${user}`;
    await afterMemberLeft(tx, g.group_id);
  }
}

// ---------------------------------------------------------------------
// Actions
// ---------------------------------------------------------------------

// The caller's address, from the header Supabase's proxy sets (index.ts hashes it): Cloudflare's, the proxy's, else the
// LAST entry of x-forwarded-for, the one the proxy added; the first is whatever the caller sent.
export function clientIp(h: Headers): string | undefined {
  const ip = h.get("cf-connecting-ip") ?? h.get("x-real-ip") ?? h.get("x-forwarded-for")?.split(",").at(-1);
  return ip?.trim() || undefined;
}

// What the edge knows about the request, beyond the session.
export interface Meta {
  // A keyed hash of the caller's network address that changes every day
  // (index.ts), for counting wrong code guesses per address; never the
  // address itself. Missing when unknown.
  ipKey?: string;
  // The scheduled fetch actions only: the x-fetch-secret header matched the server's secret (index.ts checks it).
  fetchAuthorized?: boolean;
}

interface Ctx {
  deps: Deps;
  tx: Tx;
  user: string;
  body: Body;
  meta: Meta;
  after: Array<() => Promise<void>>; // runs after the transaction commits
  background: Array<() => Promise<void>>; // runs after the commit without delaying the answer (the push)
}

type Action = (c: Ctx) => Promise<unknown>;

const actions: Record<string, Action> = {
  // --- Account -------------------------------------------------------

  async my_account({ tx, user }) {
    const [p] = await tx`
      select p.id, p.display_name, p.lang, u.is_anonymous
      from public.profiles p join auth.users u on u.id = p.id where p.id = ${user}`;
    if (!p) throw new ApiError("not_found", 404);
    return p;
  },

  // Delete my account and everything that is mine (required by Google
  // Play and the App Store). Groups I ran get a new admin; empty groups
  // go; meetups I made stay in the group without my name.
  async delete_my_account({ deps, tx, user, after, background }) {
    await leaveAllGroups(tx, user);
    // Recordings: the rows now (the trigger queues their files), the files after the commit.
    await tx`delete from public.dayrec_uploads where user_id = ${user}`;
    background.push(() => purgeDayrec(deps));
    await tx`update private.audit_log set user_id = null where user_id = ${user}`;
    await tx`update private.audit_log set target = null where target = ${user}`;
    await audit(tx, null, "account_deleted");
    // The identity goes after the transaction; if that fails, the keepalive tries again (R-15).
    await tx`insert into private.pending_deletions (user_id) values (${user}) on conflict do nothing`;
    after.push(() => deps.deleteAuthUser(user));
    return { deleted: true };
  },

  // A guest whose Google or Apple account already exists: step 1, as the
  // guest, a one-time ticket (15 minutes); step 2, merge_guest as the account.
  async create_merge_ticket({ tx, user }) {
    if (await isRegistered(tx, user)) throw new ApiError("not_a_guest", 409);
    const secret = randomToken();
    await tx`delete from private.merge_tickets where anon_user_id = ${user} or expires_at < now()`;
    await tx`insert into private.merge_tickets (secret_hash, anon_user_id, expires_at)
             values (${await sha256(secret)}, ${user}, now() + interval '15 minutes')`;
    return { ticket: secret };
  },

  async merge_guest({ deps, tx, user, body, after, background }) {
    await requireRegistered(tx, user);
    const [t] = await tx`
      delete from private.merge_tickets
      where secret_hash = ${await sha256(str(body, "ticket"))} and expires_at > now()
      returning anon_user_id`;
    const anon: string | undefined = t?.anon_user_id;
    if (!anon || anon === user || (await isRegistered(tx, anon))) throw new ApiError("invalid_ticket", 400);
    await absorb(tx, anon, user, null);
    // The guest's devices are now the account's (M-16).
    await tx`update public.push_tokens set user_id = ${user} where user_id = ${anon}`;
    await trimPushTokens(tx, user);
    // So are its recordings; their files move after the commit.
    await tx`update public.dayrec_uploads set user_id = ${user} where user_id = ${anon}`;
    await tx`insert into private.dayrec_log (user_id, rec_id, at)
             select ${user}, rec_id, at from private.dayrec_log where user_id = ${anon} on conflict do nothing`;
    background.push(() => moveDayrec(deps));
    await leaveAllGroups(tx, anon);
    await audit(tx, user, "guest_merged", null, anon);
    await tx`insert into private.pending_deletions (user_id) values (${anon}) on conflict do nothing`;
    after.push(() => deps.deleteAuthUser(anon));
    return { merged: true };
  },

  // --- Ski-day recordings --------------------------------------------

  async dayrec_upload_begin({ deps, tx, user, body }) {
    const rec = uuid(body, "rec_id");
    const platform = str(body, "platform");
    const version = str(body, "app_version");
    const started = str(body, "started_at");
    const kb = body.kb;
    if (
      !["android", "ios"].includes(platform) || !/^[0-9A-Za-z._+ ()-]{1,32}$/.test(version) ||
      !/^\d{4}-\d{2}-\d{2}T/.test(started) || isNaN(Date.parse(started)) ||
      typeof kb !== "number" || !Number.isInteger(kb) || kb < 1
    ) throw new ApiError("invalid_input");

    const [{ l }] = await tx`select private.limits() as l`;
    const storage = deps.storage;
    if (!storage || !(await dayrecOn(tx, deps.now?.() ?? new Date()))) throw new ApiError("off", 409);
    if (kb > l.dayrec_max_kb) throw new ApiError("too_big");

    // One person's begins one at a time, so two cannot both take the last free place.
    await tx`select pg_advisory_xact_lock(hashtextextended(${"dayrec:" + user}, 0))`;
    const [row] = await tx`select user_id, folder from public.dayrec_uploads where rec_id = ${rec} for update`;
    if (row && row.user_id !== user) throw new ApiError("not_yours", 403);
    const [seen] = await tx`select 1 from private.dayrec_log where user_id = ${user} and rec_id = ${rec}`;
    if (!seen) {
      const [n] = await tx`select count(*) filter (where at > now() - interval '1 day')::int as day, count(*)::int as season
                           from private.dayrec_log where user_id = ${user}`;
      const [all] = await tx`select count(*)::int as day from private.dayrec_log where at > now() - interval '1 day'`;
      if (n.day >= l.dayrec_per_day || n.season >= l.dayrec_per_season || all.day >= l.dayrec_global_per_day) {
        throw new ApiError("rate_limited");
      }
      await tx`insert into private.dayrec_log (user_id, rec_id) values (${user}, ${rec})`;
    }
    const [saved] = await tx`
      insert into public.dayrec_uploads (rec_id, user_id, folder, platform, app_version, started_at, kb)
      values (${rec}, ${user}, ${user}, ${platform}, ${version}, ${started}, ${kb})
      on conflict (rec_id) do update set folder = excluded.folder, platform = excluded.platform,
        app_version = excluded.app_version, started_at = excluded.started_at, kb = excluded.kb, done_at = null,
        begun_at = now()
        where public.dayrec_uploads.user_id = excluded.user_id
      returning 1`;
    if (!saved) throw new ApiError("not_yours", 403);
    // A merge that had not moved the files yet: the new upload replaces them, the old ones go.
    if (row && row.folder !== user) {
      await tx`insert into private.dayrec_trash (folder, rec_id) values (${row.folder}, ${rec}) on conflict do nothing`;
    }
    await tx`delete from private.dayrec_trash where folder = ${user} and rec_id = ${rec}`;
    const urls: Record<string, string> = {};
    for (const [key, name] of Object.entries(DAYREC_FILES)) urls[key] = await storage.signUpload(`${user}/${rec}/${name}`);
    return { urls, expires_in_s: 7200 };
  },

  // The files are measured here: a signed URL does not limit what is sent through it. More than the row says (or than
  // the cap) is removed.
  async dayrec_upload_done({ deps, tx, user, body, background }) {
    const rec = uuid(body, "rec_id");
    const [row] = await tx`select folder, kb from public.dayrec_uploads
                           where rec_id = ${rec} and user_id = ${user} for update`;
    if (!row) throw new ApiError("not_found", 404);
    if (!deps.storage) throw new ApiError("off", 409);
    const files = await deps.storage.list(`${row.folder}/${rec}`);
    if (!files[DAYREC_FILES.samples] || !files[DAYREC_FILES.analysis]) throw new ApiError("incomplete", 409);
    const kb = Math.ceil(Object.values(files).reduce((a, b) => a + b, 0) / 1024);
    const [{ max }] = await tx`select (private.limits() ->> 'dayrec_max_kb')::int as max`;
    if (kb > max || kb > row.kb) {
      await tx`delete from public.dayrec_uploads where rec_id = ${rec}`;
      background.push(() => purgeDayrec(deps));
      return new ApiError("too_big"); // returned, not thrown: the delete must be committed
    }
    await tx`update public.dayrec_uploads set done_at = now(), kb = ${kb} where rec_id = ${rec}`;
    return {};
  },

  async dayrec_delete({ deps, tx, user, body, background }) {
    const rec = uuid(body, "rec_id");
    await tx`delete from public.dayrec_uploads where rec_id = ${rec} and user_id = ${user}`;
    background.push(() => purgeDayrec(deps));
    return {};
  },

  // "Delete all": every recording of mine on the server, for an anonymous identity too.
  async dayrec_delete_all({ deps, tx, user, background }) {
    await tx`delete from public.dayrec_uploads where user_id = ${user}`;
    background.push(() => purgeDayrec(deps));
    return {};
  },

  // --- Push devices (M-16) -------------------------------------------

  // On every app start while the notification permission is granted. A token is one device: registering it again
  // moves it to the caller (a shared phone, a sign-out and another sign-in). Past 10 devices the oldest goes.
  async register_push_token({ tx, user, body }) {
    const platform = str(body, "platform") as Platform;
    const env = (body.env === undefined ? "prod" : str(body, "env")) as Env;
    if (!["android", "ios"].includes(platform) || !["prod", "sandbox"].includes(env)) throw new ApiError("invalid_input");
    const token = pushToken(body.token, platform);
    await tx`
      insert into public.push_tokens (token, user_id, platform, env) values (${token}, ${user}, ${platform}, ${env})
      on conflict (token) do update set user_id = excluded.user_id, platform = excluded.platform, env = excluded.env,
        updated_at = now()`;
    await trimPushTokens(tx, user);
    return {};
  },

  // On sign-out and when notifications are turned off. Only my own token; harmless when it is not there.
  async unregister_push_token({ tx, user, body }) {
    const t = body.token;
    if (typeof t !== "string" || t.length < 16 || t.length > 4096) throw new ApiError("invalid_input");
    await tx`delete from public.push_tokens where user_id = ${user} and (token = ${t} or token = ${t.toLowerCase()})`;
    return {};
  },

  // --- Groups --------------------------------------------------------

  async create_group({ tx, user, body }) {
    await requireRegistered(tx, user);
    const name = groupName(body.name);
    const display = cleanName(body.display_name);
    const starts = optDate(body, "starts_on");
    const ends = optDate(body, "ends_on");
    const trip = optUuid(body, "trip_id");
    const [c] = await tx`select count(*)::int as n, (private.limits() ->> 'groups_created_per_user')::int as max
                         from public.groups where created_by = ${user}`;
    if (c.n >= c.max) throw new ApiError("too_many_groups", 409);
    const [g] = await tx`insert into public.groups (name, starts_on, ends_on, created_by)
                         values (${name}, ${starts}, ${ends}, ${user}) returning id`;
    await addMember(tx, g.id, user, display, "admin");
    if (trip) await tx`update public.group_members set trip_id = ${trip} where group_id = ${g.id} and user_id = ${user}`;
    await tx`insert into public.invites (group_id, code, token, created_by)
             values (${g.id}, ${await newCode(tx)}, ${randomToken()}, ${user})`;
    await audit(tx, user, "group_created", g.id);
    return { group_id: g.id };
  },

  // Only the fields that were sent change; a date sent as null is cleared,
  // a date not sent stays (R-14).
  async update_group({ tx, user, body }) {
    const group = uuid(body, "group_id");
    await requireAdmin(tx, group, user);
    const values: Record<string, unknown> = {};
    if ("name" in body) values.name = groupName(body.name);
    if ("starts_on" in body) values.starts_on = optDate(body, "starts_on");
    if ("ends_on" in body) values.ends_on = optDate(body, "ends_on");
    // deno-lint-ignore no-explicit-any
    if (Object.keys(values).length) await tx`update public.groups set ${tx(values as any)} where id = ${group}`;
    await audit(tx, user, "group_updated", group);
    return {};
  },

  async delete_group({ tx, user, body }) {
    const group = uuid(body, "group_id");
    await requireAdmin(tx, group, user);
    await tx`delete from public.groups where id = ${group}`;
    await audit(tx, user, "group_deleted", group);
    return {};
  },

  // A new invite replaces the group's working ones (revoke and replace).
  async create_invite({ tx, user, body }) {
    const group = uuid(body, "group_id");
    await requireAdmin(tx, group, user);
    const maxUses = body.max_uses == null ? null : Number(body.max_uses);
    if (maxUses !== null && (!Number.isInteger(maxUses) || maxUses < 1)) throw new ApiError("invalid_input");
    const expires = body.expires_at == null ? null : str(body, "expires_at");
    if (expires !== null && isNaN(Date.parse(expires))) throw new ApiError("invalid_input");
    await tx`update public.invites set revoked_at = now() where group_id = ${group} and revoked_at is null`;
    const [inv] = await tx`
      insert into public.invites (group_id, code, token, created_by, requires_approval, max_uses, expires_at)
      values (${group}, ${await newCode(tx)}, ${randomToken()}, ${user},
              ${bool(body, "requires_approval", false)}, ${maxUses}, ${expires})
      returning id, code, token, requires_approval, max_uses, expires_at`;
    await audit(tx, user, "invite_created", group, inv.id);
    return inv;
  },

  async revoke_invite({ tx, user, body }) {
    const id = uuid(body, "invite_id");
    const [inv] = await tx`select group_id from public.invites where id = ${id}`;
    if (!inv) throw new ApiError("not_admin", 403);
    await requireAdmin(tx, inv.group_id, user);
    await tx`update public.invites set revoked_at = now() where id = ${id} and revoked_at is null`;
    await audit(tx, user, "invite_revoked", inv.group_id, id);
    return {};
  },

  // What an invite opens: the group and its members' names (for "I'm
  // already in the group"; not for an invitation that needs approval, see
  // below). Counts as an attempt.
  async invite_preview({ tx, user, body, meta }) {
    const r = await useCode(tx, user, body.code, meta);
    if (!r.invite) return { status: r.status };
    const group = r.invite.group_id;
    // Dates as plain text (2027-01-10), not as a moment in some time zone.
    const [g] = await tx`select id, name, starts_on::text, ends_on::text from public.groups where id = ${group}`;
    const members = await tx`select user_id, display_name from public.group_members
                             where group_id = ${group} order by joined_at, user_id`;
    const alreadyMember = members.some((m) => m.user_id === user);
    return {
      status: "ok",
      group_id: g.id, name: g.name, starts_on: g.starts_on, ends_on: g.ends_on,
      requires_approval: r.invite.requires_approval,
      already_member: alreadyMember,
      // An invitation that needs approval is for people the admin has not accepted yet: it does not show them who is in
      // the group. (Members see the list; so does everyone for an open invitation, which anyone holding it may use.)
      members: r.invite.requires_approval && !alreadyMember ? [] : members,
    };
  },

  // Join with a code or link token; guests (anonymous identities) too.
  async join_group({ deps, tx, user, body, meta, background }) {
    const name = cleanName(body.display_name);
    const r = await useCode(tx, user, body.code, meta);
    if (!r.invite) return { status: r.status };
    const group = r.invite.group_id;
    await lockGroup(tx, group);
    if (await role(tx, group, user)) return { status: "already_member", group_id: group };
    const [c] = await tx`select count(*)::int as n, (private.limits() ->> 'members_per_group')::int as max from public.group_members where group_id = ${group}`;
    if (c.n >= c.max) return { status: "group_full" };
    if (r.invite.requires_approval) {
      await tx`
        insert into public.join_requests (group_id, user_id, display_name, kind)
        values (${group}, ${user}, ${name}, 'approval')
        on conflict (group_id, user_id) where status = 'pending'
        do update set display_name = excluded.display_name, kind = 'approval', reclaim_user_id = null`;
      await audit(tx, user, "join_requested", group);
      background.push(() => notifyAdmins(deps, group, user));
      return { status: "pending", group_id: group };
    }
    // Counted under the group's lock, so two people cannot both take the last use (R-20).
    const used = await tx`update public.invites set uses = uses + 1
                          where id = ${r.invite.id} and (max_uses is null or uses < max_uses) returning 1`;
    if (!used.length) return { status: "invalid_code" };
    await addMember(tx, group, user, name);
    await audit(tx, user, "joined", group);
    return { status: "joined", group_id: group };
  },

  // "I'm already in the group": someone who lost their guest identity asks
  // to be that member again; an admin approves. Registered members just
  // sign in again.
  async request_reclaim({ deps, tx, user, body, meta, background }) {
    const member = uuid(body, "member_id");
    const r = await useCode(tx, user, body.code, meta);
    if (!r.invite) return { status: r.status };
    const group = r.invite.group_id;
    if (await role(tx, group, user)) return { status: "already_member", group_id: group };
    const [m] = await tx`select display_name from public.group_members where group_id = ${group} and user_id = ${member}`;
    if (!m) return { status: "no_such_member" };
    if (await isRegistered(tx, member)) return { status: "sign_in_instead" };
    await tx`
      insert into public.join_requests (group_id, user_id, display_name, kind, reclaim_user_id)
      values (${group}, ${user}, ${m.display_name}, 'reclaim', ${member})
      on conflict (group_id, user_id) where status = 'pending'
      do update set display_name = excluded.display_name, kind = 'reclaim', reclaim_user_id = excluded.reclaim_user_id`;
    await audit(tx, user, "reclaim_requested", group, member);
    background.push(() => notifyAdmins(deps, group, user));
    return { status: "pending", group_id: group };
  },

  async cancel_join_request({ tx, user, body }) {
    await tx`update public.join_requests set status = 'cancelled', decided_at = now()
             where id = ${uuid(body, "request_id")} and user_id = ${user} and status = 'pending'`;
    return {};
  },

  async decide_join_request({ tx, user, body }) {
    const id = uuid(body, "request_id");
    const approve = bool(body, "approve", false);
    const [q] = await tx`select * from public.join_requests where id = ${id}`;
    if (!q) throw new ApiError("not_admin", 403);
    await requireAdmin(tx, q.group_id, user);
    await lockGroup(tx, q.group_id);
    if (q.status !== "pending") throw new ApiError("request_closed", 409);
    await tx`update public.join_requests set status = ${approve ? "approved" : "rejected"},
               decided_by = ${user}, decided_at = now() where id = ${id}`;
    await audit(tx, user, approve ? "request_approved" : "request_rejected", q.group_id, q.user_id, { kind: q.kind });
    if (!approve) return {};
    if (q.kind === "approval") {
      if (!(await role(tx, q.group_id, q.user_id))) await addMember(tx, q.group_id, q.user_id, q.display_name);
      return {};
    }
    if (!(await role(tx, q.group_id, q.reclaim_user_id))) throw new ApiError("member_gone", 409);
    if (await isRegistered(tx, q.reclaim_user_id)) throw new ApiError("sign_in_instead", 409);
    if (await role(tx, q.group_id, q.user_id)) throw new ApiError("already_member", 409);
    await absorb(tx, q.reclaim_user_id, q.user_id, q.group_id);
    return {};
  },

  // Leave any time; my trip stops showing there.
  async leave_group({ tx, user, body }) {
    const group = uuid(body, "group_id");
    if (!(await lockGroup(tx, group))) return {};
    const r = await tx`delete from public.group_members where group_id = ${group} and user_id = ${user} returning 1`;
    if (r.length) {
      await audit(tx, user, "left", group);
      await afterMemberLeft(tx, group);
    }
    return {};
  },

  async remove_member({ tx, user, body }) {
    const group = uuid(body, "group_id");
    const member = uuid(body, "user_id");
    await requireAdmin(tx, group, user);
    if (member === user) throw new ApiError("use_leave_group", 409);
    await lockGroup(tx, group);
    await tx`delete from public.group_members where group_id = ${group} and user_id = ${member}`;
    await audit(tx, user, "member_removed", group, member);
    await afterMemberLeft(tx, group);
    return {};
  },

  // Admins must be registered; the last admin cannot step down.
  async set_member_role({ tx, user, body }) {
    const group = uuid(body, "group_id");
    const member = uuid(body, "user_id");
    const newRole = str(body, "role");
    await requireAdmin(tx, group, user);
    if (newRole !== "admin" && newRole !== "member") throw new ApiError("invalid_input");
    await lockGroup(tx, group);
    if (!(await role(tx, group, member))) throw new ApiError("not_member", 404);
    if (newRole === "admin" && !(await isRegistered(tx, member))) throw new ApiError("admin_must_register", 409);
    if (newRole === "member") {
      const [c] = await tx`select count(*)::int as n from public.group_members
                           where group_id = ${group} and role = 'admin' and user_id <> ${member}`;
      if (c.n === 0) throw new ApiError("last_admin", 409);
    }
    await tx`update public.group_members set role = ${newRole} where group_id = ${group} and user_id = ${member}`;
    await audit(tx, user, "role_set", group, member, { role: newRole });
    return {};
  },

  // A group left without an admin: a registered member takes it over.
  async claim_admin({ tx, user, body }) {
    const group = uuid(body, "group_id");
    await requireRegistered(tx, user);
    await requireMember(tx, group, user);
    await lockGroup(tx, group);
    const [c] = await tx`select count(*)::int as n from public.group_members where group_id = ${group} and role = 'admin'`;
    if (c.n > 0) throw new ApiError("group_has_admin", 409);
    await tx`update public.group_members set role = 'admin' where group_id = ${group} and user_id = ${user}`;
    await audit(tx, user, "admin_claimed", group);
    return {};
  },

  // My name in a group, and which of my trips it shows (null: none). Only
  // the fields that were sent change: trip_id not sent keeps the trip shown
  // (R-14).
  async set_my_membership({ tx, user, body }) {
    const group = uuid(body, "group_id");
    const values: Record<string, unknown> = {};
    if ("display_name" in body) values.display_name = cleanName(body.display_name);
    if ("trip_id" in body) values.trip_id = optUuid(body, "trip_id");
    const r = Object.keys(values).length
      // deno-lint-ignore no-explicit-any
      ? await tx`update public.group_members set ${tx(values as any)} where group_id = ${group} and user_id = ${user} returning 1`
      : await tx`select 1 from public.group_members where group_id = ${group} and user_id = ${user}`;
    if (!r.length) throw new ApiError("not_member", 403);
    return {};
  },

  // "I'm on the same flight": that member's flight becomes mine, shown in
  // this group. A person has one trip (decision 27), so a trip of mine is
  // overwritten rather than copied next to it: the one the app keeps
  // (my_trip_id), or else the one this group already shows for me. Only
  // with neither is a new trip made. Other groups showing that trip see
  // the change too.
  async same_flight({ tx, user, body }) {
    const group = uuid(body, "group_id");
    const trip = uuid(body, "trip_id");
    await requireMember(tx, group, user);
    const shown = await tx`select 1 from public.group_members where group_id = ${group} and trip_id = ${trip}`;
    if (!shown.length) throw new ApiError("trip_not_in_group", 404);
    let target = optUuid(body, "my_trip_id");
    if (target) {
      const own = await tx`select 1 from public.trips where id = ${target} and owner_id = ${user}`;
      if (!own.length) throw new ApiError("trip_not_yours", 409);
    } else {
      const [m] = await tx`
        select t.id from public.group_members m join public.trips t on t.id = m.trip_id and t.owner_id = ${user}
        where m.group_id = ${group} and m.user_id = ${user}`;
      target = m?.id ?? null;
    }
    let mine: string;
    if (!target) {
      mine = await copyTrip(tx, trip, user, user);
    } else {
      if (target !== trip) {
        await tx`
          update public.trips t set
            destination = s.destination,
            out_date = s.out_date, out_flight = s.out_flight, out_from = s.out_from, out_to = s.out_to,
            out_departs = s.out_departs, out_arrives = s.out_arrives,
            ret_date = s.ret_date, ret_flight = s.ret_flight, ret_from = s.ret_from, ret_to = s.ret_to,
            ret_departs = s.ret_departs, ret_arrives = s.ret_arrives,
            ski_from = s.ski_from, ski_to = s.ski_to, entered_by = ${user}
          from public.trips s where t.id = ${target} and s.id = ${trip}`;
      }
      mine = target;
    }
    await tx`update public.group_members set trip_id = ${mine} where group_id = ${group} and user_id = ${user}`;
    return { trip_id: mine };
  },

  // An admin fills in a member's flight, while the member has not set
  // their own. Once the member edits it, it is theirs.
  async set_member_trip({ tx, user, body }) {
    const group = uuid(body, "group_id");
    const member = uuid(body, "user_id");
    await requireAdmin(tx, group, user);
    const fields = (body.trip ?? {}) as Body;
    if (typeof fields !== "object" || Array.isArray(fields)) throw new ApiError("invalid_input");
    const [m] = await tx`select trip_id from public.group_members where group_id = ${group} and user_id = ${member}`;
    if (!m) throw new ApiError("not_member", 404);
    let trip: string | null = m.trip_id;
    if (trip) {
      const own = await tx`select 1 from public.trips where id = ${trip} and entered_by is not distinct from owner_id`;
      if (own.length) throw new ApiError("member_owns_trip", 409);
    } else {
      [{ id: trip }] = await tx`insert into public.trips (owner_id, entered_by) values (${member}, ${user}) returning id`;
    }
    const values: Record<string, unknown> = { entered_by: user };
    for (const f of TRIP_FIELDS) values[f] = fields[f] ?? null;
    // deno-lint-ignore no-explicit-any
    await tx`update public.trips set ${tx(values as any)} where id = ${trip}`;
    await tx`update public.group_members set trip_id = ${trip} where group_id = ${group} and user_id = ${member}`;
    await audit(tx, user, "member_trip_set", group, member);
    return { trip_id: trip };
  },

  // --- Scores --------------------------------------------------------

  async submit_score({ tx, user, body }) {
    const game = str(body, "game");
    const score = body.score;
    if (!/^[a-z0-9-]{1,32}$/.test(game) || !Number.isInteger(score) || (score as number) < 0 ||
        (score as number) > 2147483647) {
      throw new ApiError("invalid_input");
    }
    const [r] = await tx`
      insert into public.scores (user_id, game, best) values (${user}, ${game}, ${score as number})
      on conflict (user_id, game) do update set best = excluded.best, achieved_at = now()
        where excluded.best > public.scores.best
      returning best`;
    if (r) return { best: r.best };
    const [b] = await tx`select best from public.scores where user_id = ${user} and game = ${game}`;
    return { best: b.best };
  },

  async group_leaderboard({ tx, user, body }) {
    const group = uuid(body, "group_id");
    const game = str(body, "game");
    await requireMember(tx, group, user);
    return await tx`
      select m.user_id, m.display_name, s.best, s.achieved_at
      from public.group_members m join public.scores s on s.user_id = m.user_id and s.game = ${game}
      where m.group_id = ${group}
      order by s.best desc, s.achieved_at`;
  },

  // --- Live location (docs/ARCHITECTURE.md M-14 and M-15; server/CONTRACT.md, "Live location") ---------------
  // The point itself is written by the app (its own row in live_positions); these actions change only the consent,
  // the pause and the blocks. No coordinates pass through here, and none are logged or audited.

  // "Yes" on the group's card. The consent ends the day after the group's trip (its ends_on), or 30 days from now
  // when the group has no end date; never more than 60 days. Saying yes again renews it and resumes.
  async live_share_consent({ tx, user, body }) {
    const group = uuid(body, "group_id");
    await requireMember(tx, group, user);
    const [g] = await tx`
      select case when g.ends_on is null
                  then now() + make_interval(days => (private.limits() ->> 'live_consent_days')::int)
                  else (g.ends_on + 1)::timestamptz end as until,
             now() + make_interval(days => (private.limits() ->> 'live_consent_max_days')::int) as cap
      from public.groups g where g.id = ${group}`;
    if (new Date(g.until).getTime() <= Date.now()) throw new ApiError("trip_ended", 409);
    const [r] = await tx`
      insert into public.live_shares (user_id, group_id, consented_at, consent_until, paused)
      values (${user}, ${group}, now(), least(${g.until}::timestamptz, ${g.cap}::timestamptz), false)
      on conflict (user_id, group_id) do update
        set consented_at = excluded.consented_at, consent_until = excluded.consent_until, paused = false
      returning consent_until`;
    await audit(tx, user, "live_consent", group);
    return { consent_until: r.consent_until };
  },

  // The pill: pause or resume one group, or every group when no group_id is sent. Pausing the last active share
  // deletes my point (a trigger). Resuming a share whose consent ended is refused (consent_ended).
  async live_share_pause({ tx, user, body }) {
    const group = optUuid(body, "group_id");
    const paused = body.paused;
    if (typeof paused !== "boolean") throw new ApiError("invalid_input");
    if (group) {
      await requireMember(tx, group, user);
      const [s] = await tx`select consent_until > now() as alive from public.live_shares
                           where user_id = ${user} and group_id = ${group}`;
      if (!s) throw new ApiError("not_sharing", 409);
      if (!paused && !s.alive) throw new ApiError("consent_ended", 409);
    }
    const rows = await tx`
      update public.live_shares set paused = ${paused}
      where user_id = ${user} and (${group}::uuid is null or group_id = ${group}::uuid)
        and (${paused} or consent_until > now())
      returning group_id`;
    return { groups: rows.length };
  },

  // Take back the yes for one group (settings). Harmless when there is none.
  async live_share_withdraw({ tx, user, body }) {
    const group = uuid(body, "group_id");
    const r = await tx`delete from public.live_shares where user_id = ${user} and group_id = ${group} returning 1`;
    if (r.length) await audit(tx, user, "live_withdraw", group);
    return {};
  },

  // Hide each other everywhere, both ways. Only someone I share a group with (no rows about strangers).
  async live_block({ tx, user, body }) {
    const other = uuid(body, "user_id");
    if (other === user) throw new ApiError("invalid_input");
    const [s] = await tx`select exists (select 1 from public.group_members a join public.group_members b on b.group_id = a.group_id
                                        where a.user_id = ${user} and b.user_id = ${other}) as ok`;
    if (!s.ok) throw new ApiError("not_member", 403);
    await tx`insert into public.live_blocks (blocker, blocked) values (${user}, ${other}) on conflict do nothing`;
    await audit(tx, user, "live_block", null, other);
    return {};
  },

  async live_unblock({ tx, user, body }) {
    const other = uuid(body, "user_id");
    const r = await tx`delete from public.live_blocks where blocker = ${user} and blocked = ${other} returning 1`;
    if (r.length) await audit(tx, user, "live_unblock", null, other);
    return {};
  },
};

// ---------------------------------------------------------------------
// Weather and lift status (decision 58): public reads of a stored answer, replaced only by the scheduled fetches
// ---------------------------------------------------------------------

const CACHE: Record<string, string> = { weather: "public, s-maxage=600", status: "public, s-maxage=60" };

// The stored answer, or 404 without a cache (before the first fetch): a client keeps only 200 answers.
async function readStored(d: Deps, name: "weather" | "status"): Promise<Result> {
  const rows = name === "weather"
    ? await d.sql`select body from private.weather_cache where id = 1`
    : await d.sql`select body from private.lift_status_cache where id = 1`;
  if (!rows.length) return { status: 404, body: { error: "no_data" } };
  return { status: 200, body: rows[0].body, cache: CACHE[name] };
}

// Fetch from Open-Meteo and replace the stored answer. Any failure (network, a bad or partial answer) leaves the
// previous answer untouched and says 502 (R: never save a partial answer).
async function fetchWeather(d: Deps): Promise<Result> {
  try {
    const rows = await d.sql`select key, kmh from private.weather_thresholds`;
    const t = Object.fromEntries(rows.map((r) => [r.key, r.kmh])) as unknown as Thresholds;
    if (typeof t.low_max !== "number" || typeof t.medium_max !== "number") throw new Error("thresholds are missing");
    const raw = await (d.fetchJson ?? defaultFetchJson)(openMeteoUrl());
    const now = d.now?.() ?? new Date();
    const answer = buildAnswer(raw, now, t);
    await d.sql`
      insert into private.weather_cache (id, body, fetched_at) values (1, ${d.sql.json(answer as postgres.JSONValue)}, ${now})
      on conflict (id) do update set body = excluded.body, fetched_at = excluded.fetched_at`;
    return { status: 200, body: { ok: true, updated: answer.updated } };
  } catch (e) {
    console.error(JSON.stringify({ action: "fetch_weather", error: String(e) }));
    // `reason` is new and additive: the cron response (net._http_response) now says why, not only "fetch_failed".
    return { status: 502, body: { error: "fetch_failed", reason: String(e).slice(0, 300) } };
  }
}

// One page for Gudauri and Kobi (the new MTA resort page; the old status.mta.ski is not used, see
// docs/handoff/2026-12-12-lift-status-source/REPORT.md).
const MTA_PAGE = "https://mta.ski/en/resorts/gudauri-kobi";

// Fetch the MTA page and replace the stored answer (S-20). Only what was observed is stored: OPEN and CLOSED. Nothing
// readable, or a failed fetch, leaves the previous answer and says 502.
async function fetchStatus(d: Deps): Promise<Result> {
  try {
    const html = await (d.fetchText ?? defaultFetchText)(MTA_PAGE);
    const now = d.now?.() ?? new Date();
    const { status, unknown } = buildStatus(html, TRAIL_KEYS, now);
    if (unknown.length) console.error(JSON.stringify({ action: "fetch_status", unknown }));
    if (!status) throw new Error("nothing readable");
    await d.sql`
      insert into private.lift_status_cache (id, body, fetched_at) values (1, ${d.sql.json(status as unknown as postgres.JSONValue)}, ${now})
      on conflict (id) do update set body = excluded.body, fetched_at = excluded.fetched_at`;
    return { status: 200, body: { ok: true, updated: status.updated } };
  } catch (e) {
    console.error(JSON.stringify({ action: "fetch_status", error: String(e) }));
    return { status: 502, body: { error: "fetch_failed" } };
  }
}

async function defaultFetchText(url: string): Promise<string> {
  const r = await fetch(url, {
    signal: AbortSignal.timeout(20000),
    headers: { "user-agent": "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36", accept: "text/html" },
  });
  if (!r.ok) throw new Error(`mta answered ${r.status}`);
  return await r.text();
}

function defaultFetchJson(url: string): Promise<unknown> {
  return fetchOpenMeteo(url, fetch, undefined, Deno.env.get("OPEN_METEO_API_KEY") || undefined);
}

// The daily keepalive (decision 28): open to anyone, it only bumps a
// counter, and at most once a day cleans up. Anonymous identities older
// than the limit with no group, pending request, trip, score or recording
// are removed (their own data stays on their phone); old invite
// attempts and audit entries go too.
async function keepalive(d: Deps): Promise<Result> {
  let removed: string[] = [];
  let pending: string[] = [];
  let stale = false;
  let guardedDay = 0;
  const beat = await d.sql.begin(async (tx) => {
    // More than 36 hours since the last beat: the daily task missed a day, and says so (R-12).
    const [prev] = await tx`select beat_at < now() - interval '36 hours' as late from private.heartbeat where id = 1`;
    stale = !!prev?.late;
    const [gd] = await tx`select count(*)::int as n from private.audit_log
                          where action = 'invite_guarded' and at > now() - interval '1 day'`;
    guardedDay = gd.n;
    const [b] = await tx`
      update private.heartbeat set beat_at = now(), beats = beats + 1 where id = 1
      returning beat_at, beats, cleaned_at`;
    if (!b.cleaned_at || Date.now() - new Date(b.cleaned_at).getTime() > 20 * 3600 * 1000) {
      await tx`update private.heartbeat set cleaned_at = now() where id = 1`;
      await tx`delete from private.invite_attempts where at < now() - interval '2 days'`;
      await tx`delete from private.merge_tickets where expires_at < now()`;
      await tx`delete from private.audit_log where at < now() - make_interval(days => (private.limits() ->> 'audit_days')::int)`;
      // Push tokens not registered again for 60 days (M-16): the app re-registers on every start while allowed.
      await tx`delete from public.push_tokens
               where updated_at < now() - make_interval(days => (private.limits() ->> 'push_token_days')::int)`;
      removed = (await tx`
        select u.id from auth.users u
        where u.is_anonymous
          and u.created_at < now() - make_interval(days => (private.limits() ->> 'anon_cleanup_days')::int)
          and not exists (select 1 from public.group_members m where m.user_id = u.id)
          and not exists (select 1 from public.join_requests q where q.user_id = u.id and q.status = 'pending')
          and not exists (select 1 from private.merge_tickets t where t.anon_user_id = u.id)
          and not exists (select 1 from public.trips t where t.owner_id = u.id)
          and not exists (select 1 from public.scores s where s.user_id = u.id)
          and not exists (select 1 from public.dayrec_uploads r where r.user_id = u.id)
        limit 500`).map((r) => r.id);
      pending = (await tx`select user_id from private.pending_deletions order by at limit 500`).map((r) => r.user_id);
    }
    return b;
  });
  for (const id of removed) await d.deleteAuthUser(id);
  // identities whose deletion did not finish (R-15); one that fails again waits for tomorrow
  let finished = 0;
  for (const id of pending) {
    try {
      await d.deleteAuthUser(id);
      await d.sql`delete from private.pending_deletions where user_id = ${id}`;
      finished++;
    } catch (e) {
      console.error(JSON.stringify({ action: "keepalive", pending_deletion: id, error: String(e) }));
    }
  }
  // Recordings: the hourly sweep once more, in case its job did not run.
  try {
    await sweepDayrec(d);
  } catch (e) {
    dayrecError("keepalive", e);
  }
  return {
    status: 200,
    body: {
      ok: true, beats: Number(beat.beats), removed_guests: removed.length, finished_deletions: finished, stale,
      guarded_last_day: guardedDay,
    },
  };
}

// Run one action for one caller. `user` is the verified user id from the
// session, or null when the request has none.
// The actions, for the authorization matrix in tests/api.test.ts.
export const ACTION_NAMES = Object.keys(actions);

export async function handle(d: Deps, user: string | null, action: string, body: Body, meta: Meta = {}): Promise<Result> {
  if (action === "keepalive") return await keepalive(d);
  // The recordings' switch, for the apps to read before they create an identity.
  if (action === "dayrec_config") return await dayrecConfig(d);
  // Public reads of a stored answer: no session, no body.
  if (action === "weather" || action === "status") return await readStored(d, action);
  // The scheduled fetches: only with the secret (index.ts compares it). `fetch_status` reads the MTA resort page
  // (mta_status.ts); a failed or unreadable fetch keeps the stored answer and says 502.
  if (action === "fetch_weather" || action === "fetch_status") {
    if (!meta.fetchAuthorized) return { status: 401, body: { error: "not_signed_in" } };
    return action === "fetch_weather" ? await fetchWeather(d) : await fetchStatus(d);
  }
  if (action === "sweep_dayrec") {
    if (!meta.fetchAuthorized) return { status: 401, body: { error: "not_signed_in" } };
    await sweepDayrec(d);
    return { status: 200, body: { ok: true } };
  }
  const fn = Object.hasOwn(actions, action) ? actions[action] : undefined;
  if (!fn) return { status: 404, body: { error: "unknown_action" } };
  if (!user) return { status: 401, body: { error: "not_signed_in" } };
  if (typeof body !== "object" || body === null || Array.isArray(body)) {
    return { status: 400, body: { error: "invalid_input" } };
  }
  const after: Array<() => Promise<void>> = [];
  const background: Array<() => Promise<void>> = [];
  try {
    const data = await d.sql.begin((tx) => fn({ deps: d, tx, user, body, meta, after, background }));
    // What runs after the commit (deleting an identity) cannot undo it; a failure is retried by the keepalive.
    for (const f of after) {
      try {
        await f();
      } catch (e) {
        console.error(JSON.stringify({ action, user, after_commit: String(e) }));
      }
    }
    // Never changes the answer: every error is caught here (and logged without tokens).
    for (const f of background) {
      const p = f().catch((e) => console.error(JSON.stringify({ action, background: String(e) })));
      if (d.waitUntil) d.waitUntil(p);
      else await p;
    }
    // An answer that is an error but whose transaction had to commit (dayrec_upload_done over the cap).
    if (data instanceof ApiError) return { status: data.status, body: { error: data.code } };
    return { status: 200, body: data };
  } catch (e) {
    if (e instanceof ApiError) return { status: e.status, body: { error: e.code } };
    // A rule in the database said no (a check constraint, or a guard trigger).
    const pg = e as { code?: string; message?: string };
    if (pg.code === "23514" || pg.code === "22P02" || pg.code === "22007" || pg.code === "22008") {
      return { status: 400, body: { error: "invalid_input" } };
    }
    if (pg.code === "P0001" && pg.message && /^[a-z_]+$/.test(pg.message)) {
      return { status: 409, body: { error: pg.message } };
    }
    if (pg.code === "23503") return { status: 409, body: { error: "conflict" } };
    throw e;
  }
}
