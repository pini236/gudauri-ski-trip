// Ski-day day summaries (server/CONTRACT.md, "Ski-day day summaries"), against a real database.
//
//   DB_URL=... deno test -A --config supabase/functions/api/deno.json tests/dayrec.test.ts

import postgres from "postgres";
import { allowedSummary } from "../supabase/functions/api/dayrec_allow.mjs";
import { handle, type Deps } from "../supabase/functions/api/actions.ts";

const sql = postgres(Deno.env.get("DB_URL") ?? "postgresql://postgres:postgres@127.0.0.1:54322/postgres", {
  onnotice: () => {},
});
const fixture = JSON.parse(await Deno.readTextFile(new URL("../../tools/fixtures/dayrec-day.json", import.meta.url)));

const deps: Deps = {
  sql,
  deleteAuthUser: async (id) => {
    await sql`delete from auth.users where id = ${id}`;
  },
};

function eq(actual: unknown, expected: unknown, what: string) {
  const a = JSON.stringify(actual), e = JSON.stringify(expected);
  if (a !== e) throw new Error(`${what}: expected ${e}, got ${a}`);
}

async function user(anonymous = false): Promise<string> {
  const id = crypto.randomUUID();
  await sql`insert into auth.users (id, email, is_anonymous) values (${id}, ${anonymous ? null : `${id}@example.com`}, ${anonymous})`;
  return id;
}

// deno-lint-ignore no-explicit-any
async function call(u: string, action: string, body: Record<string, unknown> = {}, status = 200, d = deps): Promise<any> {
  const r = await handle(d, u, action, body);
  if (r.status !== status) throw new Error(`${action}: expected ${status}, got ${r.status} ${JSON.stringify(r.body)}`);
  return r.body;
}

const summary = () => structuredClone(fixture.cases[0].summary);
const put = (rec: string, extra: Record<string, unknown> = {}) => ({
  rec_id: rec, day: "2027-01-11", platform: "android", app_version: "0.1.1", summary: summary(), disclosure: 1, ...extra,
});
const id = () => crypto.randomUUID();
const rows = async (u: string) => (await sql`select count(*)::int as n from public.dayrec_days where user_id = ${u}`)[0].n;
const counted = async (u: string) => (await sql`select count(*)::int as n from private.dayrec_log where user_id = ${u}`)[0].n;

// The switch is a value in private.limits(); the tests turn it on and put the function back as it was.
async function withFlag(fn: () => Promise<void>) {
  const [{ def }] = await sql`select pg_get_functiondef('private.limits()'::regprocedure) as def`;
  await sql.unsafe(def.replace("'dayrec_summary', false", "'dayrec_summary', true"));
  try {
    await fn();
  } finally {
    await sql.unsafe(def);
  }
}

function test(name: string, fn: () => Promise<void>) {
  Deno.test({ name, fn, sanitizeOps: false, sanitizeResources: false });
}

test("switch off: answers off and writes nothing", async () => {
  const u = await user();
  eq((await call(u, "dayrec_day_put", put(id()), 409)).error, "off", "off");
  eq([await rows(u), await counted(u)], [0, 0], "nothing written");
});

test("the file upload of 22.12 is always off, and touches nothing", () =>
  withFlag(async () => {
    const u = await user(), rec = id();
    const old = { rec_id: rec, platform: "ios", app_version: "1.0", started_at: "2027-01-11T09:00:00Z", kb: 5 };
    eq((await call(u, "dayrec_upload_begin", old, 409)).error, "off", "begin");
    eq((await call(u, "dayrec_upload_done", { rec_id: rec }, 409)).error, "off", "done");
    await call(u, "dayrec_delete", { rec_id: rec });
    eq([await rows(u), await counted(u)], [0, 0], "nothing written");
  }));

test("put, and the same rec_id again replaces the row and is counted once", () =>
  withFlag(async () => {
    const u = await user(true), rec = id();
    await call(u, "dayrec_day_put", put(rec));
    const [first] = await sql`select day::text, platform, app_version, summary from public.dayrec_days where rec_id = ${rec}`;
    eq([first.day, first.platform, first.app_version], ["2027-01-11", "android", "0.1.1"], "row");
    eq(first.summary.seq[1].n, ["Soliko 1", "New Goodaura", "u473280432"], "stored as sent");
    const again = summary();
    again.totals.falls = 3;
    await call(u, "dayrec_day_put", put(rec, { summary: again, app_version: "0.1.2" }));
    const [row] = await sql`select app_version, summary from public.dayrec_days where rec_id = ${rec}`;
    eq([await rows(u), await counted(u), row.app_version, row.summary.totals.falls], [1, 1, "0.1.2", 3], "replaced");
  }));

test("every case of the shared fixture: taken, or bad_shape and nothing written", () =>
  withFlag(async () => {
    for (const c of fixture.cases) {
      const u = await user(), body = put(id(), { summary: c.summary });
      if (c.ok) {
        await call(u, "dayrec_day_put", body);
        eq(await rows(u), 1, c.name);
      } else {
        eq((await call(u, "dayrec_day_put", body, 400)).error, "bad_shape", c.name);
        eq([await rows(u), await counted(u)], [0, 0], c.name);
      }
    }
    const u = await user();
    for (const none of [undefined, null, "x", [], 1]) {
      eq((await call(u, "dayrec_day_put", put(id(), { summary: none }), 400)).error, "bad_shape", `summary ${none}`);
    }
  }));

test("disclosure: every case of the shared fixture, for a checkpoint and for the end; a refusal changes nothing", () =>
  withFlag(async () => {
    for (const end of ["running", "user"]) {
      for (const c of fixture.disclosures) {
        const u = await user(), what = `${end}, ${c.name}`;
        const body: Record<string, unknown> = put(id(), at(end));
        if ("disclosure" in c) body.disclosure = c.disclosure;
        else delete body.disclosure;
        if (c.ok) {
          await call(u, "dayrec_day_put", body);
          eq([await rows(u), await putsToday(u)], [1, 1], what);
        } else {
          eq((await call(u, "dayrec_day_put", body, 400)).error, "bad_shape", what);
          eq([await rows(u), await counted(u), await putsToday(u)], [0, 0, 0], what);
        }
      }
    }
    // An old build's send does not touch what is stored, and a disclosure inside the summary does not count.
    const u = await user(), rec = id();
    await call(u, "dayrec_day_put", put(rec, at("user", 1)));
    await call(u, "dayrec_day_put", put(rec, { ...at("user", 2), disclosure: undefined }), 400);
    const inside = { ...summary(), disclosure: 1 };
    await call(u, "dayrec_day_put", put(rec, { summary: inside }), 400);
    eq([await stored(rec), await putsToday(u)], [["user", 1], 1], "unchanged");
  }));

// The apps' mapping fixture (result in, summary out; the Android session owns it): whatever an app builds, we take.
const mapping = await Deno.readTextFile(new URL("../../tools/fixtures/dayrec-summary.json", import.meta.url))
  .then(JSON.parse, () => null);
Deno.test({
  name: "every summary of the apps' mapping fixture is taken",
  ignore: !mapping,
  fn: () => {
    for (const c of mapping.cases) {
      const s = c.summary ?? c.expect ?? c.expected;
      if (s && !allowedSummary(s)) throw new Error(`refused: ${c.name}`);
    }
  },
});

test("input, and another person's recording", () =>
  withFlag(async () => {
    const u = await user(), other = await user(), rec = id();
    for (const bad of [{ rec_id: "1" }, { day: null }, { day: "11.1.2027" }, { day: "2027-02-31" }, { platform: "web" }, { app_version: "" }]) {
      eq((await call(u, "dayrec_day_put", put(rec, bad), 400)).error, "invalid_input", JSON.stringify(bad));
    }
    await call(u, "dayrec_day_put", put(rec));
    eq((await call(other, "dayrec_day_put", put(rec), 403)).error, "not_yours", "put");
    await call(other, "dayrec_day_delete", { rec_id: rec });
    await call(other, "dayrec_delete_all");
    eq([await rows(u), await rows(other)], [1, 0], "untouched");
  }));

test("caps: six a day, sixty a season, 500 a day from everyone", () =>
  withFlag(async () => {
    await sql`delete from private.dayrec_log`;
    const u = await user(), first = id();
    await call(u, "dayrec_day_put", put(first));
    for (let i = 0; i < 5; i++) await call(u, "dayrec_day_put", put(id()));
    eq((await call(u, "dayrec_day_put", put(id()), 400)).error, "rate_limited", "the seventh of the day");
    await call(u, "dayrec_day_put", put(first)); // a re-send is not a new one
    await call(u, "dayrec_day_delete", { rec_id: first });
    eq((await call(u, "dayrec_day_put", put(id()), 400)).error, "rate_limited", "a delete gives no room back");

    const s = await user();
    for (let i = 0; i < 60; i++) {
      await sql`insert into private.dayrec_log (user_id, rec_id, at) values (${s}, ${id()}, now() - interval '3 days')`;
    }
    eq((await call(s, "dayrec_day_put", put(id()), 400)).error, "rate_limited", "the 61st of the season");

    const filler = await user(), w = await user();
    await sql`insert into private.dayrec_log (user_id, rec_id) select ${filler}, gen_random_uuid() from generate_series(1, 500)`;
    eq((await call(w, "dayrec_day_put", put(id()), 400)).error, "rate_limited", "the 501st");
    await sql`delete from private.dayrec_log`;
  }));

const at = (end: string, falls = 0) => {
  const s = summary();
  s.health.end = end;
  s.totals.falls = falls;
  return { summary: s };
};
const stored = async (rec: string) => {
  const [r] = await sql`select summary from public.dayrec_days where rec_id = ${rec}`;
  return [r.summary.health.end, r.summary.totals.falls];
};
const putsToday = async (u: string) =>
  (await sql`select n from private.dayrec_puts where user_id = ${u} and day = current_date`)[0]?.n ?? 0;

test("checkpoints: one row, the end replaces them, and a late one does not replace the end", () =>
  withFlag(async () => {
    const u = await user(true), rec = id();
    for (let i = 1; i <= 3; i++) await call(u, "dayrec_day_put", put(rec, at("running", i)));
    eq(await stored(rec), ["running", 3], "the last checkpoint");
    await call(u, "dayrec_day_put", put(rec, at("user", 4)));
    eq(await stored(rec), ["user", 4], "the end");
    eq(await call(u, "dayrec_day_put", put(rec, at("running", 3))), {}, "a late checkpoint is answered as usual");
    eq([await stored(rec), await putsToday(u)], [["user", 4], 5], "and changes nothing, but it is counted");
    await call(u, "dayrec_day_put", put(rec, at("idle", 5)));
    eq(await stored(rec), ["idle", 5], "an end still replaces an end");
    eq([await rows(u), await counted(u)], [1, 1], "one recording");
  }));

test("the cap on sends: 150 a day for each person, 30 more for final summaries, and room again the next day", () =>
  withFlag(async () => {
    const u = await user(), other = await user(), rec = id();
    await call(u, "dayrec_day_put", put(rec, at("running")));
    await call(u, "dayrec_day_put", put(rec, at("Running")), 400);
    eq(await putsToday(u), 1, "a refused shape is not counted");
    await sql`update private.dayrec_puts set n = 149 where user_id = ${u}`;
    await call(u, "dayrec_day_put", put(rec, at("running", 7)));
    eq(await putsToday(u), 150, "the 150th is taken");
    for (const body of [put(rec, at("running", 8)), put(id(), at("running"))]) {
      eq((await call(u, "dayrec_day_put", body, 400)).error, "rate_limited", "a checkpoint as the 151st");
    }
    eq([await stored(rec), await putsToday(u), await counted(u)], [["running", 7], 150, 1], "nothing changed");
    await call(u, "dayrec_day_put", put(rec, at("user", 8)));
    eq([await stored(rec), await putsToday(u)], [["user", 8], 151], "the end is taken as the 151st");
    await sql`update private.dayrec_puts set n = 179 where user_id = ${u}`;
    await call(u, "dayrec_day_put", put(id()));
    eq([await putsToday(u), await counted(u)], [180, 2], "a new recording's end as the 180th");
    for (const body of [put(rec, at("user", 9)), put(id()), put(rec, at("running", 9))]) {
      eq((await call(u, "dayrec_day_put", body, 400)).error, "rate_limited", "the 181st");
    }
    eq([await stored(rec), await putsToday(u), await counted(u)], [["user", 8], 180, 2], "nothing changed");
    await call(other, "dayrec_day_put", put(id()));
    eq(await putsToday(other), 1, "another person is not affected");
    await call(u, "dayrec_day_delete", { rec_id: rec });
    eq((await call(u, "dayrec_day_put", put(rec), 400)).error, "rate_limited", "a delete gives no room back");
    await sql`update private.dayrec_puts set day = current_date - 1 where user_id = ${u}`;
    await call(u, "dayrec_day_put", put(rec, at("user", 9)));
    eq([await stored(rec), await putsToday(u)], [["user", 9], 1], "the next day");
  }));

test("a full ski day fits: six recordings of six hours, a checkpoint each 15 minutes and the end", () =>
  withFlag(async () => {
    await sql`delete from private.dayrec_log`;
    const u = await user();
    for (let r = 0; r < 6; r++) {
      const rec = id();
      for (let i = 1; i <= 24; i++) await call(u, "dayrec_day_put", put(rec, at("running", i)));
      await call(u, "dayrec_day_put", put(rec, at("user", 25)));
    }
    eq([await rows(u), await putsToday(u)], [6, 150], "all taken");
  }));

test("from the deletion date on: off", () =>
  withFlag(async () => {
    const u = await user();
    const later: Deps = { ...deps, now: () => new Date("2027-05-31T01:00:00Z") };
    eq((await call(u, "dayrec_day_put", put(id()), 409, later)).error, "off", "off");
  }));

test("delete, delete all, and account deletion", () =>
  withFlag(async () => {
    const u = await user(true), a = id(), b = id(), c = id();
    for (const rec of [a, b, c]) await call(u, "dayrec_day_put", put(rec));
    await call(u, "dayrec_day_delete", { rec_id: a });
    await call(u, "dayrec_day_delete", { rec_id: a }); // harmless again
    await call(u, "dayrec_delete", { rec_id: b }); // the old name
    eq(await rows(u), 1, "one left");
    await call(u, "dayrec_delete_all");
    eq(await rows(u), 0, "none");

    const gone = await user();
    await call(gone, "dayrec_day_put", put(id()));
    await call(gone, "delete_my_account");
    eq([await rows(gone), await counted(gone), await putsToday(gone)], [0, 0, 0], "with the account");
  }));

test("guest merge moves the days", () =>
  withFlag(async () => {
    const guest = await user(true), account = await user(), rec = id();
    await call(guest, "dayrec_day_put", put(rec));
    const { ticket } = await call(guest, "create_merge_ticket");
    await call(account, "merge_guest", { ticket });
    eq([await rows(account), await rows(guest), await counted(account)], [1, 0, 1], "moved");
    await call(account, "dayrec_day_delete", { rec_id: rec });
    eq(await rows(account), 0, "and deletable there");
  }));

test("anonymous cleanup: after 30 days, and never with a group, a trip, a score or a ski day", () =>
  withFlag(async () => {
    const make = async () => {
      const u = await user(true);
      await sql`update auth.users set created_at = now() - interval '40 days' where id = ${u}`;
      return u;
    };
    const idle = await make(), trip = await make(), score = await make(), ski = await make(), group = await make(),
      young = await make(), owner = await user();
    await sql`insert into public.trips (owner_id, out_date) values (${trip}, '2027-01-10')`;
    await sql`insert into public.scores (user_id, game, best) values (${score}, 'descent', 1)`;
    await call(ski, "dayrec_day_put", put(id()));
    const [g] = await sql`insert into public.groups (name, created_by) values ('x', ${owner}) returning id`;
    await sql`insert into public.group_members (group_id, user_id, display_name) values (${g.id}, ${group}, 'G')`;
    await sql`update auth.users set created_at = now() - interval '29 days' where id = ${young}`;
    await sql`update private.heartbeat set cleaned_at = null`;
    await handle(deps, null, "keepalive", {});
    const left = async (u: string) => (await sql`select 1 from auth.users where id = ${u}`).length;
    eq(await left(idle), 0, "removed");
    for (const [name, u] of Object.entries({ trip, score, ski, group, young })) eq(await left(u), 1, name);
  }));

test("dayrec_config: upload false for good, summary by the switch, without a session; off on any doubt", async () => {
  const config = async (d: Deps = deps) => await handle(d, null, "dayrec_config", {});
  const cache = "public, max-age=300, s-maxage=300";
  const on = { status: 200, body: { upload: false, summary: true }, cache };
  const off = { status: 200, body: { upload: false, summary: false }, cache };
  eq(await config(), off, "the switch starts off");
  await withFlag(async () => {
    eq(await config(), on, "on");
    eq(await config({ ...deps, now: () => new Date("2027-05-31T01:00:00Z") }), off, "after the deletion date");
  });
  const broken = (() => Promise.reject(new Error("no database"))) as unknown as Deps["sql"];
  eq(await config({ ...deps, sql: broken }), { status: 200, body: { upload: false, summary: false } }, "an error: false, not cached");
});
