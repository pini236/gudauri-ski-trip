// Group live location (docs/ARCHITECTURE.md M-14 and M-15): the database rules and the actions, against a real
// database (as tests/api.test.ts). The visibility and write cases come from the shared fixture
// tools/fixtures/live-share.json, the same file both apps prove their own code on.
//
//   DB_URL=... deno test -A --config supabase/functions/api/deno.json tests/live.test.ts

import postgres from "postgres";
import { handle, type Deps } from "../supabase/functions/api/actions.ts";

const sql = postgres(Deno.env.get("DB_URL") ?? "postgresql://postgres:postgres@127.0.0.1:54322/postgres", {
  onnotice: () => {},
});
const deps: Deps = {
  sql,
  deleteAuthUser: async (id) => {
    await sql`delete from auth.users where id = ${id}`;
  },
};

// deno-lint-ignore no-explicit-any
type Any = any;
const FIXTURE: Any = JSON.parse(await Deno.readTextFile(new URL("../../tools/fixtures/live-share.json", import.meta.url)));

function eq(actual: unknown, expected: unknown, what: string) {
  const a = JSON.stringify(actual), e = JSON.stringify(expected);
  if (a !== e) throw new Error(`${what}: expected ${e}, got ${a}`);
}

function test(name: string, fn: () => Promise<void>) {
  Deno.test({ name, fn, sanitizeOps: false, sanitizeResources: false });
}

async function user(name: string, anonymous = false): Promise<string> {
  const id = crypto.randomUUID();
  await sql`insert into auth.users (id, email, is_anonymous, raw_user_meta_data)
            values (${id}, ${anonymous ? null : `${name}.${id}@example.com`}, ${anonymous},
                    ${sql.json(anonymous ? {} : { full_name: name })})`;
  return id;
}

async function call(u: string | null, action: string, body: Record<string, unknown> = {}, status = 200): Promise<Any> {
  const r = await handle(deps, u, action, body);
  if (r.status !== status) throw new Error(`${action}: expected ${status}, got ${r.status} ${JSON.stringify(r.body)}`);
  return r.body;
}

async function fails(u: string | null, action: string, body: Record<string, unknown>, error: string) {
  const r = await handle(deps, u, action, body);
  eq((r.body as { error?: string }).error, error, `${action} error`);
}

async function n(q: Promise<postgres.RowList<postgres.Row[]>>) {
  return Number((await q)[0].n);
}

async function newGroup(admin: string, extra: Record<string, unknown> = {}): Promise<string> {
  return (await call(admin, "create_group", { name: "Ski", display_name: "Admin", ...extra })).group_id;
}

async function join(g: string, u: string, name = "M") {
  const [i] = await sql`select code from public.invites where group_id = ${g} and revoked_at is null limit 1`;
  eq((await call(u, "join_group", { code: i.code, display_name: name })).status, "joined", "joins");
}

// Act as a user (or as no one) inside a transaction, as the apps do through the API with their own key.
async function as(tx: postgres.TransactionSql, id: string | null) {
  const claims = id ? JSON.stringify({ sub: id, role: "authenticated" }) : JSON.stringify({ role: "anon" });
  await tx`select set_config('request.jwt.claims', ${claims}, true), set_config('role', ${id ? "authenticated" : "anon"}, true)`;
}
async function asOwner(tx: postgres.TransactionSql) {
  await tx`select set_config('role', 'none', true), set_config('request.jwt.claims', '', true)`;
}

// Run fn in a transaction that is always rolled back.
class Rollback extends Error {}
async function scratch<T>(fn: (tx: postgres.TransactionSql) => Promise<T>): Promise<T> {
  let out: T | undefined;
  try {
    await sql.begin(async (tx) => {
      out = await fn(tx);
      throw new Rollback();
    });
  } catch (e) {
    if (!(e instanceof Rollback)) throw e;
  }
  return out as T;
}

// A position written straight into the table (the guard off for this one insert; the owner may), with a given age: the state a case starts from.
async function rawPosition(tx: postgres.TransactionSql, id: string, ageS: number, lat = 424578, lon = 444800) {
  await tx`alter table public.live_positions disable trigger live_positions_guard`;
  await tx`insert into public.live_positions (user_id, lat_e4, lon_e4, acc_m, updated_at)
           values (${id}, ${lat}, ${lon}, 20, now() - make_interval(secs => ${ageS}))`;
  await tx`alter table public.live_positions enable trigger live_positions_guard`;
}

// ---------------------------------------------------------------------
// The shared fixture, on the real rules
// ---------------------------------------------------------------------

test("the box in the database is the box in the fixture", async () => {
  const [r] = await sql`select private.live_box() as b, private.limits() as l`;
  const sorted = (o: Record<string, number>) => Object.fromEntries(Object.entries(o).sort());
  eq(sorted(r.b), sorted(FIXTURE.box), "box");
  eq([r.l.live_rate_s, r.l.live_gone_min * 60, r.l.live_consent_days, r.l.live_consent_max_days],
    [FIXTURE.rate_s, FIXTURE.gone_s, FIXTURE.consent_days, FIXTURE.consent_max_days], "limits");
});

test("fixture: who sees whom (every visibility case, as the viewer, through the row rules)", async () => {
  for (const c of FIXTURE.visibility) {
    const got = await scratch(async (tx) => {
      const ids: Record<string, string> = {};
      const everyone = new Set<string>([c.viewer, ...Object.values<string[]>(c.groups).flat(),
        ...c.positions.map((p: Any) => p.user)]);
      for (const name of everyone) {
        ids[name] = crypto.randomUUID();
        await tx`insert into auth.users (id, email) values (${ids[name]}, ${`${name}.${ids[name]}@example.com`})`;
      }
      for (const [gname, members] of Object.entries<string[]>(c.groups)) {
        const ends = c.trip_ends_in_days == null ? null
          : new Date(Date.now() + c.trip_ends_in_days * 864e5).toISOString().slice(0, 10);
        const [g] = await tx`insert into public.groups (name, ends_on) values (${gname}, ${ends}) returning id`;
        for (const m of members) {
          await tx`insert into public.group_members (group_id, user_id, display_name) values (${g.id}, ${ids[m]}, ${m})`;
        }
        for (const s of c.shares.filter((s: Any) => s.group === gname)) {
          await tx`insert into public.live_shares (user_id, group_id, consented_at, consent_until, paused)
                   values (${ids[s.user]}, ${g.id}, now() - interval '1 day', now() + make_interval(secs => ${s.ends_in_s}), ${s.paused})`;
        }
      }
      for (const b of c.blocks ?? []) {
        await tx`insert into public.live_blocks (blocker, blocked) values (${ids[b[0]]}, ${ids[b[1]]})`;
      }
      for (const p of c.positions) await rawPosition(tx, ids[p.user], p.age_s);
      await as(tx, ids[c.viewer]);
      const rows = await tx`select user_id from public.live_positions`;
      const back = Object.fromEntries(Object.entries(ids).map(([k, v]) => [v, k]));
      return rows.map((r) => back[r.user_id]).sort();
    });
    eq(got, c.expect, `visibility: ${c.name}`);
  }
});

test("fixture: my share's state (consent ended also when the 60-day cap ended it before a distant trip)", async () => {
  const admin = await user("admin");
  for (const c of FIXTURE.share_states) {
    const g = await newGroup(admin, c.trip_ends_in_days == null ? {}
      : { ends_on: new Date(Date.now() + c.trip_ends_in_days * 864e5).toISOString().slice(0, 10) });
    const u = await user("s");
    await join(g, u);
    await sql`insert into public.live_shares (user_id, group_id, consented_at, consent_until, paused)
              values (${u}, ${g}, now() - interval '59 days', now() + make_interval(secs => ${c.ends_in_s}), ${c.paused})`;
    const [r] = await sql`select private.has_active_share(${u}) as active`;
    eq(r.active, c.expect === "active", `share state, active: ${c.name}`);
    if (c.expect === "consent_ended") {
      await fails(u, "live_share_pause", { group_id: g, paused: false }, "consent_ended");
      const yes = await call(u, "live_share_consent", { group_id: g });
      eq(Date.parse(yes.consent_until) > Date.now(), true, `share state, a new yes renews: ${c.name}`);
    }
  }
});

test("the guard itself refuses another person's row (not only the row rules)", async () => {
  const a = await user("a"), b = await user("b");
  const g = await newGroup(a);
  await join(g, b);
  for (const u of [a, b]) await call(u, "live_share_consent", { group_id: g });
  const got = await scratch(async (tx) => {
    // Take the row rules and the column grants out of the way, so only the guard can say no.
    await tx`alter table public.live_positions disable row level security`;
    await tx`grant insert on public.live_positions to authenticated`;
    await as(tx, a);
    try {
      await tx.savepoint((sp) => sp`insert into public.live_positions (user_id, lat_e4, lon_e4, acc_m) values (${b}, 424578, 444800, 20)`);
      return "ok";
    } catch (e) {
      return (e as { message?: string }).message;
    }
  });
  eq(got, "not_yours", "the guard refuses a row that is not mine");
});

test("fixture: the server's answer to a direct write of my own row", async () => {
  for (const w of FIXTURE.writes) {
    const got = await scratch(async (tx) => {
      const id = crypto.randomUUID();
      await tx`insert into auth.users (id, email) values (${id}, ${`w.${id}@example.com`})`;
      const [g] = await tx`insert into public.groups (name) values ('w') returning id`;
      await tx`insert into public.group_members (group_id, user_id, display_name) values (${g.id}, ${id}, 'W')`;
      if (w.sharing) {
        await tx`insert into public.live_shares (user_id, group_id, consent_until) values (${id}, ${g.id}, now() + interval '1 day')`;
      }
      if (w.prev_age_s !== null) await rawPosition(tx, id, w.prev_age_s);
      await as(tx, id);
      try {
        await tx.savepoint(async (sp) => {
          await sp`insert into public.live_positions (lat_e4, lon_e4, acc_m) values (${w.lat_e4}, ${w.lon_e4}, ${w.acc_m})
                   on conflict (user_id) do update set lat_e4 = excluded.lat_e4, lon_e4 = excluded.lon_e4, acc_m = excluded.acc_m`;
        });
        return "ok";
      } catch (e) {
        return (e as { message?: string }).message;
      }
    });
    eq(got, w.expect, `write: ${w.name}`);
  }
});

test("fixture: when a yes ends (the consent action, dates moved to today)", async () => {
  const admin = await user("admin");
  for (const c of FIXTURE.consent) {
    // Move the case to today: same day offsets from now, same time of day where the answer depends on it.
    const fixedNow = Date.parse(c.now);
    const shiftDays = Math.round((Date.parse(new Date().toISOString().slice(0, 10)) - Date.parse(c.now.slice(0, 10))) / 864e5);
    const shift = (d: string) => new Date(Date.parse(d + "T00:00:00Z") + shiftDays * 864e5).toISOString().slice(0, 10);
    const g = await newGroup(admin, c.ends_on ? { ends_on: shift(c.ends_on) } : {});
    const r = await handle(deps, admin, "live_share_consent", { group_id: g });
    if (c.expect.error) {
      eq((r.body as Any).error, c.expect.error, `consent: ${c.name}`);
      continue;
    }
    eq(r.status, 200, `consent: ${c.name}`);
    const got = Date.parse((r.body as Any).consent_until);
    const want = Date.parse(c.expect.until) + shiftDays * 864e5;
    // A date-bound answer is exact; an answer counted from "now" differs by the time of day the test runs.
    const fromNow = c.ends_on === null || c.name.includes("capped");
    const tol = fromNow ? Math.abs(Date.now() - (fixedNow + shiftDays * 864e5)) + 60e3 : 1e3;
    if (Math.abs(got - want) > tol) throw new Error(`consent: ${c.name}: ${new Date(got).toISOString()} vs ${new Date(want).toISOString()}`);
  }
});

// ---------------------------------------------------------------------
// The actions
// ---------------------------------------------------------------------

test("consent, pause, resume and withdraw; the point goes with the last active share", async () => {
  const pini = await user("pini"), dobi = await user("dobi"), out = await user("outsider");
  const guest = await user("guest", true);
  const g = await newGroup(pini), w = await newGroup(pini);
  await join(g, dobi);
  await join(g, guest);
  await join(w, dobi);

  await fails(out, "live_share_consent", { group_id: g }, "not_member");
  await fails(null, "live_share_consent", { group_id: g }, "not_signed_in");
  await fails(pini, "live_share_consent", { group_id: "x" }, "invalid_input");
  await call(pini, "live_share_consent", { group_id: g });
  await call(guest, "live_share_consent", { group_id: g }); // an anonymous member may take part (M-14, M-15)
  eq(await n(sql`select count(*) n from public.live_shares where group_id = ${g}`), 2, "two yeses");

  await sql`insert into public.live_positions (user_id, lat_e4, lon_e4, acc_m) values (${pini}, 424578, 444800, 20)`;
  await fails(pini, "live_share_pause", { group_id: g }, "invalid_input");
  await fails(pini, "live_share_pause", { group_id: w, paused: true }, "not_sharing");
  await fails(out, "live_share_pause", { group_id: g, paused: true }, "not_member");
  eq((await call(pini, "live_share_pause", { paused: true })).groups, 1, "the pill pauses every group");
  eq(await n(sql`select count(*) n from public.live_positions where user_id = ${pini}`), 0, "pausing the last share deletes the point");
  eq((await call(pini, "live_share_pause", { group_id: g, paused: false })).groups, 1, "resume");

  // two groups: pausing one keeps the point, withdrawing the last deletes it
  await call(dobi, "live_share_consent", { group_id: g });
  await call(dobi, "live_share_consent", { group_id: w });
  await sql`insert into public.live_positions (user_id, lat_e4, lon_e4, acc_m) values (${dobi}, 424578, 444800, 20)`;
  await call(dobi, "live_share_pause", { group_id: g, paused: true });
  eq(await n(sql`select count(*) n from public.live_positions where user_id = ${dobi}`), 1, "still sharing in the other group");
  await call(dobi, "live_share_withdraw", { group_id: w });
  eq(await n(sql`select count(*) n from public.live_positions where user_id = ${dobi}`), 0, "withdrawing the last active share deletes it");
  await call(dobi, "live_share_withdraw", { group_id: w }); // twice is harmless

  // a consent that ended cannot be resumed; saying yes again renews it
  await sql`update public.live_shares set consented_at = now() - interval '2 days', consent_until = now() - interval '1 second', paused = true
            where user_id = ${dobi} and group_id = ${g}`;
  await fails(dobi, "live_share_pause", { group_id: g, paused: false }, "consent_ended");
  eq((await call(dobi, "live_share_pause", { paused: false })).groups, 0, "the pill does not resume an ended consent");
  const r = await call(dobi, "live_share_consent", { group_id: g });
  eq(Date.parse(r.consent_until) > Date.now() + 29 * 864e5, true, "renewed for 30 days (no end date)");
  eq((await sql`select paused from public.live_shares where user_id = ${dobi} and group_id = ${g}`)[0].paused, false, "and resumed");
});

test("leaving, removal, group deletion and account deletion remove the share and the point in the same transaction", async () => {
  const admin = await user("admin"), a = await user("a"), b = await user("b"), c = await user("c");
  const g = await newGroup(admin);
  for (const u of [a, b, c]) {
    await join(g, u);
    await call(u, "live_share_consent", { group_id: g });
    await sql`insert into public.live_positions (user_id, lat_e4, lon_e4, acc_m) values (${u}, 424578, 444800, 20)`;
  }
  const has = async (u: string) =>
    [await n(sql`select count(*) n from public.live_shares where user_id = ${u}`),
     await n(sql`select count(*) n from public.live_positions where user_id = ${u}`)];

  // a plain delete of the membership row (no action): the cascade and the trigger, one statement
  await sql`delete from public.group_members where group_id = ${g} and user_id = ${a}`;
  eq(await has(a), [0, 0], "membership deleted: share and point gone");
  await call(admin, "remove_member", { group_id: g, user_id: b });
  eq(await has(b), [0, 0], "removed: share and point gone");
  await call(c, "delete_my_account");
  eq(await has(c), [0, 0], "account deleted: gone");

  const d = await user("d");
  await join(g, d);
  await call(d, "live_share_consent", { group_id: g });
  await call(admin, "delete_group", { group_id: g });
  eq(await has(d), [0, 0], "group deleted: gone");
});

test("block and unblock: only someone I share a group with; hides both ways", async () => {
  const a = await user("a"), b = await user("b"), stranger = await user("s");
  const g = await newGroup(a);
  await join(g, b);
  await fails(a, "live_block", { user_id: a }, "invalid_input");
  await fails(a, "live_block", { user_id: stranger }, "not_member");
  await fails(stranger, "live_block", { user_id: a }, "not_member");
  await call(a, "live_block", { user_id: b });
  await call(a, "live_block", { user_id: b }); // twice is harmless
  eq(await n(sql`select count(*) n from public.live_blocks where blocker = ${a}`), 1, "one block");
  await call(b, "live_unblock", { user_id: a }); // not b's block: nothing
  eq(await n(sql`select count(*) n from public.live_blocks where blocker = ${a}`), 1, "only the blocker can unblock");
  await call(a, "live_unblock", { user_id: b });
  eq(await n(sql`select count(*) n from public.live_blocks where blocker = ${a}`), 0, "unblocked");
});

// ---------------------------------------------------------------------
// The row rules (what an app may read and write with its own key)
// ---------------------------------------------------------------------

test("row rules: only my own row, no one else's, nothing for no session", async () => {
  const a = await user("a"), b = await user("b"), out = await user("out");
  const g = await newGroup(a);
  await join(g, b);
  for (const u of [a, b]) await call(u, "live_share_consent", { group_id: g });
  await call(a, "live_block", { user_id: b });

  const tryAs = (id: string | null, q: (tx: postgres.TransactionSql) => Promise<unknown>) =>
    scratch(async (tx) => {
      await as(tx, id);
      try {
        await tx.savepoint(async (sp) => {
          await q(sp);
        });
        return "ok";
      } catch (e) {
        return (e as { code?: string; message?: string }).message ?? (e as { code?: string }).code;
      }
    });

  // write another person's row
  eq(await tryAs(a, (tx) => tx`insert into public.live_positions (user_id, lat_e4, lon_e4, acc_m) values (${b}, 424578, 444800, 20)`) === "ok",
    false, "cannot insert someone else's row");
  // no delete, no write of updated_at
  eq(await tryAs(a, (tx) => tx`delete from public.live_positions`) === "ok", false, "no delete");
  eq(await tryAs(a, (tx) => tx`insert into public.live_positions (lat_e4, lon_e4, acc_m, updated_at) values (424578, 444800, 20, now() - interval '1 hour')`) === "ok",
    false, "cannot set the time");
  // the share and block tables change only through the actions
  eq(await tryAs(a, (tx) => tx`insert into public.live_shares (user_id, group_id, consent_until) values (${a}, ${g}, now() + interval '1 day')`) === "ok",
    false, "no direct share");
  eq(await tryAs(a, (tx) => tx`update public.live_shares set paused = false`) === "ok", false, "no direct pause");
  eq(await tryAs(a, (tx) => tx`delete from public.live_blocks`) === "ok", false, "no direct unblock");
  // no session: nothing at all
  eq(await tryAs(null, (tx) => tx`select * from public.live_positions`) === "ok", false, "anon cannot read");
  eq(await tryAs(null, (tx) => tx`insert into public.live_positions (lat_e4, lon_e4, acc_m) values (424578, 444800, 20)`) === "ok",
    false, "anon cannot write");

  // what each sees of the shares and blocks
  const seen = (id: string) =>
    scratch(async (tx) => {
      await as(tx, id);
      return {
        shares: (await tx`select user_id from public.live_shares order by user_id`).map((r) => r.user_id === id ? "me" : "other"),
        blocks: Number((await tx`select count(*) n from public.live_blocks`)[0].n),
      };
    });
  eq(await seen(a), { shares: ["me"], blocks: 1 }, "a blocked b: b's share hidden from a; a sees its own block");
  eq(await seen(b), { shares: ["me"], blocks: 0 }, "and a's share hidden from b; b does not see a's block");
  eq(await seen(out), { shares: [], blocks: 0 }, "an outsider sees no share");
  await call(a, "live_unblock", { user_id: b });
  eq((await seen(b)).shares.length, 2, "after unblocking, a member sees who in the group said yes");

  // my own write through the rules, then the rate
  const got = await scratch(async (tx) => {
    await as(tx, a);
    await tx`insert into public.live_positions (lat_e4, lon_e4, acc_m) values (424578, 444800, 13)`;
    const [r] = await tx`select acc_m, user_id from public.live_positions where user_id = ${a}`;
    let second = "ok";
    try {
      await tx.savepoint((sp) => sp`update public.live_positions set lat_e4 = 424579 where user_id = ${a}`);
    } catch (e) {
      second = (e as { message: string }).message;
    }
    return [r.acc_m, r.user_id === a, second];
  });
  eq(got, [20, true, "rate_limited"], "accuracy rounded up to 10 m, owner is me, a second write within 5 s refused");
});

test("cleanup: points 10 minutes after the last send, shares after their consent", async () => {
  const a = await user("a"), b = await user("b");
  const g = await newGroup(a);
  await join(g, b);
  for (const u of [a, b]) await call(u, "live_share_consent", { group_id: g });
  await sql`insert into public.live_positions (user_id, lat_e4, lon_e4, acc_m) values (${a}, 424578, 444800, 20), (${b}, 424578, 444800, 20)`;
  await sql.begin(async (tx) => {
    await tx`alter table public.live_positions disable trigger live_positions_guard`;
    await tx`update public.live_positions set updated_at = now() - interval '11 minutes' where user_id = ${a}`;
    await tx`alter table public.live_positions enable trigger live_positions_guard`;
  });
  await sql`update public.live_shares set consented_at = now() - interval '2 days', consent_until = now() - interval '1 second' where user_id = ${b}`;
  await sql`select private.live_cleanup()`;
  eq(await n(sql`select count(*) n from public.live_positions where user_id in (${a}, ${b})`), 0, "old point and ended consent's point gone");
  eq(await n(sql`select count(*) n from public.live_shares where user_id = ${b}`), 0, "ended share gone");
  eq(await n(sql`select count(*) n from public.live_shares where user_id = ${a}`), 1, "a live share stays");
});
