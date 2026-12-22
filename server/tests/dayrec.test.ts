// Ski-day recordings (server/CONTRACT.md, "Ski-day recordings upload"): the three actions against a real database,
// with a stand-in for the Storage bucket (a map of path to size).
//
//   DB_URL=... deno test -A --config supabase/functions/api/deno.json tests/dayrec.test.ts

import postgres from "postgres";
import { handle, type DayStorage, type Deps } from "../supabase/functions/api/actions.ts";

const sql = postgres(Deno.env.get("DB_URL") ?? "postgresql://postgres:postgres@127.0.0.1:54322/postgres", {
  onnotice: () => {},
});

const files = new Map<string, number>();
const signed: string[] = [];
let storageDown = false;
const storage: DayStorage = {
  signUpload: (path) => {
    signed.push(path);
    return Promise.resolve(`https://storage.test/${path}?token=x`);
  },
  list: (dir) =>
    Promise.resolve(Object.fromEntries(
      [...files].filter(([p]) => p.startsWith(dir + "/")).map(([p, n]) => [p.slice(dir.length + 1), n]),
    )),
  move: (from, to) => {
    if (storageDown) return Promise.reject(new Error("down"));
    files.set(to, files.get(from)!);
    files.delete(from);
    return Promise.resolve();
  },
  remove: (paths) => {
    for (const p of paths) files.delete(p);
    return Promise.resolve();
  },
};
const deps: Deps = {
  sql,
  storage,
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

const begin = (rec: string, extra: Record<string, unknown> = {}) => ({
  rec_id: rec, platform: "android", app_version: "0.1.1", started_at: "2027-01-11T09:00:00Z", kb: 500, ...extra,
});
const id = () => crypto.randomUUID();
const rows = async (u: string) => (await sql`select count(*)::int as n from public.dayrec_uploads where user_id = ${u}`)[0].n;
const filesOf = (rec: string) => [...files.keys()].filter((p) => p.includes(rec));

// What the phone does with the URLs of `begin`.
function put(u: string, rec: string, kb = 100, names = ["samples.jsonl.gz", "analysis.json", "moments.json"]) {
  for (const n of names) files.set(`${u}/${rec}/${n}`, Math.floor(kb * 1024 / names.length));
}
async function upload(u: string, rec: string) {
  await call(u, "dayrec_upload_begin", begin(rec));
  put(u, rec);
  await call(u, "dayrec_upload_done", { rec_id: rec });
}

// The switch is a value in private.limits(); the tests turn it on and put the function back as it was.
async function withFlag(fn: () => Promise<void>) {
  const [{ def }] = await sql`select pg_get_functiondef('private.limits()'::regprocedure) as def`;
  await sql.unsafe(def.replace("'dayrec_upload', false", "'dayrec_upload', true"));
  try {
    await fn();
  } finally {
    await sql.unsafe(def);
  }
}

// Test rows only. The real Storage blocks a direct delete unless the transaction says it means it.
async function dropObjects(like: string) {
  await sql.begin(async (tx) => {
    await tx`select set_config('storage.allow_delete_query', 'true', true)`;
    await tx`delete from storage.objects where name like ${like}`;
  });
}

function test(name: string, fn: () => Promise<void>) {
  Deno.test({ name, fn, sanitizeOps: false, sanitizeResources: false });
}

test("switch off: answers off and writes nothing", async () => {
  const u = await user(), before = signed.length;
  eq((await call(u, "dayrec_upload_begin", begin(id()), 409)).error, "off", "off");
  eq(await rows(u), 0, "no row");
  eq((await sql`select count(*)::int as n from private.dayrec_log where user_id = ${u}`)[0].n, 0, "not counted");
  eq(signed.length, before, "no URL");
});

test("upload, done, and the same rec_id again", () =>
  withFlag(async () => {
    const u = await user(true), rec = id();
    const r = await call(u, "dayrec_upload_begin", begin(rec));
    eq(Object.keys(r.urls), ["samples", "analysis", "moments"], "one URL per file");
    eq(r.expires_in_s, 7200, "expiry");
    eq(signed.slice(-3)[0], `${u}/${rec}/samples.jsonl.gz`, "path");

    eq((await call(u, "dayrec_upload_done", { rec_id: rec }, 409)).error, "incomplete", "nothing arrived");
    put(u, rec, 100, ["samples.jsonl.gz", "analysis.json"]); // no moments file: still complete
    await call(u, "dayrec_upload_done", { rec_id: rec });
    const [row] = await sql`select kb, done_at, folder from public.dayrec_uploads where rec_id = ${rec}`;
    eq([row.kb, row.done_at !== null, row.folder], [100, true, u], "measured and complete");

    await call(u, "dayrec_upload_begin", begin(rec, { kb: 600 }));
    eq(await rows(u), 1, "still one row");
    eq((await sql`select done_at from public.dayrec_uploads where rec_id = ${rec}`)[0].done_at, null, "open again");
    eq((await sql`select count(*)::int as n from private.dayrec_log where user_id = ${u}`)[0].n, 1, "counted once");
  }));

test("input, and another person's recording", () =>
  withFlag(async () => {
    const u = await user(), other = await user(), rec = id();
    for (const bad of [{ kb: 0 }, { kb: 1.5 }, { kb: "9" }, { platform: "web" }, { app_version: "" }, { started_at: "today" }]) {
      eq((await call(u, "dayrec_upload_begin", begin(rec, bad), 400)).error, "invalid_input", JSON.stringify(bad));
    }
    await upload(u, rec);
    eq((await call(other, "dayrec_upload_begin", begin(rec), 403)).error, "not_yours", "begin");
    eq((await call(other, "dayrec_upload_done", { rec_id: rec }, 404)).error, "not_found", "done");
    await call(other, "dayrec_delete", { rec_id: rec });
    eq([await rows(u), filesOf(rec).length], [1, 3], "untouched");
  }));

test("caps: size, six a day, sixty a season", () =>
  withFlag(async () => {
    const u = await user();
    eq((await call(u, "dayrec_upload_begin", begin(id(), { kb: 4097 }), 400)).error, "too_big", "declared");
    eq(await rows(u), 0, "nothing kept");

    // declared small, sent large: measured at done
    const big = id();
    await call(u, "dayrec_upload_begin", begin(big));
    put(u, big, 4200);
    eq((await call(u, "dayrec_upload_done", { rec_id: big }, 400)).error, "too_big", "measured");
    eq([await rows(u), filesOf(big).length], [0, 0], "no row, no file");

    for (let i = 0; i < 5; i++) await call(u, "dayrec_upload_begin", begin(id()));
    eq((await call(u, "dayrec_upload_begin", begin(id()), 400)).error, "rate_limited", "the seventh of the day");
    await call(u, "dayrec_upload_begin", begin(big)); // a re-send is not a new one

    const s = await user();
    for (let i = 0; i < 60; i++) {
      await sql`insert into private.dayrec_log (user_id, rec_id, at) values (${s}, ${id()}, now() - interval '3 days')`;
    }
    eq((await call(s, "dayrec_upload_begin", begin(id()), 400)).error, "rate_limited", "the 61st of the season");
  }));

test("from the deletion date on: off", () =>
  withFlag(async () => {
    const u = await user();
    const later: Deps = { ...deps, now: () => new Date("2027-05-31T01:00:00Z") };
    eq((await call(u, "dayrec_upload_begin", begin(id()), 409, later)).error, "off", "off");
  }));

test("delete: no row and no file, even for an upload that lands late", () =>
  withFlag(async () => {
    const u = await user(), rec = id();
    await upload(u, rec);
    await call(u, "dayrec_delete", { rec_id: rec });
    eq([await rows(u), filesOf(rec).length], [0, 0], "gone");
    await call(u, "dayrec_delete", { rec_id: rec }); // harmless again

    put(u, rec); // a signed URL used after the delete
    await sql`update private.dayrec_trash set at = now() - interval '4 hours' where rec_id = ${rec}`;
    await call(u, "keepalive");
    eq(filesOf(rec).length, 0, "removed by the daily task");
    eq((await sql`select count(*)::int as n from private.dayrec_trash where rec_id = ${rec}`)[0].n, 0, "queue emptied");
  }));

test("account deletion removes rows and files", () =>
  withFlag(async () => {
    const u = await user(), a = id(), b = id();
    await upload(u, a);
    await upload(u, b);
    await call(u, "delete_my_account");
    eq([await rows(u), filesOf(a).length, filesOf(b).length], [0, 0, 0], "gone");
  }));

test("guest merge moves rows and files, and a failed move is finished later", () =>
  withFlag(async () => {
    for (const fail of [false, true]) {
      const guest = await user(true), account = await user(), rec = id();
      await upload(guest, rec);
      const { ticket } = await call(guest, "create_merge_ticket");
      storageDown = fail;
      try {
        await call(account, "merge_guest", { ticket });
      } finally {
        storageDown = false;
      }
      eq([await rows(account), await rows(guest)], [1, 0], "the row moved");
      if (fail) {
        eq(filesOf(rec).every((p) => p.startsWith(guest)), true, "files still in the old folder");
        await call(account, "keepalive");
      }
      eq(filesOf(rec).length, 3, "all three files");
      eq(filesOf(rec).every((p) => p.startsWith(account + "/")), true, "in the account's folder");
      eq((await sql`select folder from public.dayrec_uploads where rec_id = ${rec}`)[0].folder, account, "folder");
      await call(account, "dayrec_delete", { rec_id: rec });
      eq(filesOf(rec).length, 0, "and deletable there");
    }
  }));

test("measured over what was declared: too_big and nothing kept", () =>
  withFlag(async () => {
    const u = await user(), rec = id();
    await call(u, "dayrec_upload_begin", begin(rec, { kb: 50 }));
    put(u, rec, 80);
    eq((await call(u, "dayrec_upload_done", { rec_id: rec }, 400)).error, "too_big", "more than declared");
    eq([await rows(u), filesOf(rec).length], [0, 0], "nothing kept");
  }));

test("500 new recordings a day for everyone together", () =>
  withFlag(async () => {
    const u = await user(), filler = await user();
    await sql`insert into private.dayrec_log (user_id, rec_id) select ${filler}, gen_random_uuid() from generate_series(1, 500)`;
    eq((await call(u, "dayrec_upload_begin", begin(id()), 400)).error, "rate_limited", "the 501st");
    await sql`delete from private.dayrec_log where user_id = ${filler}`;
  }));

test("quota guard: at 90 percent of the storage the uploads stop", () =>
  withFlag(async () => {
    const u = await user(), name = `quota/${id()}`;
    await sql`insert into storage.objects (bucket_id, name, metadata) values ('dayrec', ${name}, ${sql.json({ size: 900 * 1048576 })})`;
    await sql`select private.dayrec_quota_guard()`;
    await call(u, "dayrec_upload_begin", begin(id())); // 88 percent: still on
    await sql`update storage.objects set metadata = ${sql.json({ size: 922 * 1048576 })} where name = ${name}`;
    await sql`select private.dayrec_quota_guard()`;
    eq((await call(u, "dayrec_upload_begin", begin(id()), 409)).error, "off", "stopped");
    await sql`delete from private.dayrec_quota_stop`;
  }).finally(() => dropObjects("quota/%")));

test("delete all: every recording of an anonymous identity", () =>
  withFlag(async () => {
    const u = await user(true), a = id(), b = id();
    await upload(u, a);
    await upload(u, b);
    await call(u, "dayrec_delete_all");
    eq([await rows(u), filesOf(a).length, filesOf(b).length], [0, 0, 0], "gone");
  }));

test("sweep: needs the secret; unfinished uploads and ownerless files go after 3 hours, not before", () =>
  withFlag(async () => {
    const u = await user(), old = id(), fresh = id(), done = id();
    await upload(u, done);
    for (const rec of [old, fresh]) {
      await call(u, "dayrec_upload_begin", begin(rec));
      put(u, rec);
    }
    await sql`update public.dayrec_uploads set begun_at = now() - interval '4 hours' where rec_id in (${old}, ${done})`;
    // past the URL's 2 hours, not yet 3: an upload that finished late keeps its row
    await sql`update public.dayrec_uploads set begun_at = now() - interval '150 minutes' where rec_id = ${fresh}`;
    const orphan = `${u}/${id()}/samples.jsonl.gz`, young = `${u}/${id()}/samples.jsonl.gz`;
    files.set(orphan, 1);
    files.set(young, 1);
    await sql`insert into storage.objects (bucket_id, name, created_at)
              values ('dayrec', ${orphan}, now() - interval '4 hours'), ('dayrec', ${young}, now() - interval '150 minutes')`;
    eq((await handle(deps, null, "sweep_dayrec", {})).status, 401, "no secret");
    eq((await handle(deps, null, "sweep_dayrec", {}, { fetchAuthorized: true })).status, 200, "swept");
    eq([filesOf(old).length, filesOf(fresh).length, filesOf(done).length], [0, 3, 3], "only the stale upload");
    eq([files.has(orphan), files.has(young)], [false, true], "only the old orphan");
    await dropObjects(`${u}/%`);
  }));

test("anonymous cleanup: after 30 days, and never with a group, a trip, a score or a recording", () =>
  withFlag(async () => {
    const make = async () => {
      const u = await user(true);
      await sql`update auth.users set created_at = now() - interval '40 days' where id = ${u}`;
      return u;
    };
    const idle = await make(), trip = await make(), score = await make(), rec = await make(), group = await make(),
      young = await make(), owner = await user();
    await sql`insert into public.trips (owner_id, out_date) values (${trip}, '2027-01-10')`;
    await sql`insert into public.scores (user_id, game, best) values (${score}, 'descent', 1)`;
    await upload(rec, id());
    const [g] = await sql`insert into public.groups (name, created_by) values ('x', ${owner}) returning id`;
    await sql`insert into public.group_members (group_id, user_id, display_name) values (${g.id}, ${group}, 'G')`;
    await sql`update auth.users set created_at = now() - interval '29 days' where id = ${young}`;
    await sql`update private.heartbeat set cleaned_at = null`;
    await handle(deps, null, "keepalive", {});
    const left = async (u: string) => (await sql`select 1 from auth.users where id = ${u}`).length;
    eq(await left(idle), 0, "removed");
    for (const [name, u] of Object.entries({ trip, score, rec, group, young })) eq(await left(u), 1, name);
  }));

test("dayrec_config: the switch and nothing else, without a session; off on any doubt", async () => {
  const config = async (d: Deps = deps) => await handle(d, null, "dayrec_config", {});
  const on = { status: 200, body: { upload: true }, cache: "public, max-age=300, s-maxage=300" };
  const off = { ...on, body: { upload: false } };
  eq(await config(), off, "the switch starts off");
  await withFlag(async () => {
    eq(await config(), on, "on");
    eq(await config({ ...deps, now: () => new Date("2027-05-31T01:00:00Z") }), off, "after the deletion date");
    await sql`insert into private.dayrec_quota_stop (id) values (1)`;
    eq(await config(), off, "quota guard tripped");
    await sql`delete from private.dayrec_quota_stop`;
  });
  const broken = (() => Promise.reject(new Error("no database"))) as unknown as Deps["sql"];
  eq(await config({ ...deps, sql: broken }), { status: 200, body: { upload: false } }, "an error: false, not cached");
});
