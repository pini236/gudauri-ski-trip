-- Ski-day recordings stored on the server (docs/ARCHITECTURE.md, "Ski-day recordings stored on the server"; contract:
-- server/CONTRACT.md, "Ski-day recordings upload"). Additive only.
--
--   storage bucket "dayrec"   private, no client policy at all: apps reach a file only through a signed upload URL the
--                             function hands out. Path: <folder>/<rec_id>/{samples.jsonl.gz,analysis.json,moments.json}
--   public.dayrec_uploads     one row per recording. No client policy; written only by the function's actions.
--                             folder is the user id the files sit under (it differs from user_id only while a guest
--                             merge is still moving them).
--   private.dayrec_log        which recordings a person started, for the day and season limits (a delete does not
--                             give the room back).
--   private.dayrec_trash      files to remove from Storage. SQL cannot remove them, so every deleted row (an action, an
--                             account deletion cascade, the retention job) lands here and the function removes them.
--
-- The switch: 'dayrec_upload' in private.limits() is FALSE. Turning it on is a separate step (server/README.md).

create table public.dayrec_uploads (
  rec_id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  folder uuid not null,
  platform text not null check (platform in ('android', 'ios')),
  app_version text not null check (length(app_version) between 1 and 32),
  started_at timestamptz not null,
  kb integer not null check (kb > 0),
  done_at timestamptz,
  begun_at timestamptz not null default now(), -- the latest begin: an upload not done 3 hours later is swept
  created_at timestamptz not null default now()
);
create index dayrec_uploads_user_idx on public.dayrec_uploads (user_id, started_at);
alter table public.dayrec_uploads enable row level security;
revoke all on public.dayrec_uploads from anon, authenticated;

create table private.dayrec_log (
  user_id uuid not null references auth.users (id) on delete cascade,
  rec_id uuid not null,
  at timestamptz not null default now(),
  primary key (user_id, rec_id)
);
create index dayrec_log_at_idx on private.dayrec_log (at); -- the cap for everyone together

create table private.dayrec_trash (
  folder uuid not null,
  rec_id uuid not null,
  at timestamptz not null default now(),
  primary key (folder, rec_id)
);
-- The quota guard tripped: a row here means "off", whatever the switch says. Removed by hand (server/README.md).
create table private.dayrec_quota_stop (
  id integer primary key default 1 check (id = 1),
  at timestamptz not null default now()
);
alter table private.dayrec_quota_stop enable row level security;
revoke all on private.dayrec_quota_stop from public, anon, authenticated;
alter table private.dayrec_log enable row level security;
alter table private.dayrec_trash enable row level security;
revoke all on private.dayrec_log, private.dayrec_trash from public, anon, authenticated;

create function private.dayrec_queue_purge() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into private.dayrec_trash (folder, rec_id)
  select distinct f, old.rec_id from unnest(array[old.folder, old.user_id]) as f
  on conflict (folder, rec_id) do update set at = now();
  return old;
end $$;
revoke all on function private.dayrec_queue_purge() from public, anon, authenticated;
create trigger dayrec_uploads_purge after delete on public.dayrec_uploads
  for each row execute function private.dayrec_queue_purge();

-- The bucket (absent on a database without Storage).
do $$
begin
  if to_regclass('storage.buckets') is not null then
    insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
    values ('dayrec', 'dayrec', false, 4194304, array['application/gzip', 'application/json'])
    on conflict (id) do nothing;
  end if;
end $$;

-- ---------------------------------------------------------------------
-- Limits: the recording numbers and the switch join the others.
-- ---------------------------------------------------------------------

create or replace function private.limits() returns jsonb language sql immutable set search_path = '' as $$
  select jsonb_build_object(
    'trips_per_user', 20,
    'groups_created_per_user', 20,
    'members_per_group', 100,
    'meetups_per_group', 300,
    'fails_per_15_min', 5,
    'fails_per_day', 20,
    'fails_per_ip_hour', 60,
    'guard_fails_per_hour', 1000,
    'anon_cleanup_days', 30,
    'audit_days', 180,
    'live_rate_s', 5,
    'live_gone_min', 10,
    'live_consent_days', 30,
    'live_consent_max_days', 60,
    'push_tokens_per_user', 10,
    'push_collapse_min', 10,
    'push_token_days', 60,
    'dayrec_upload', false,
    'dayrec_max_kb', 4096,
    'dayrec_per_day', 6,
    'dayrec_per_season', 60,
    'dayrec_global_per_day', 500,
    'dayrec_quota_mb', 1024, -- the free plan's file storage
    'dayrec_quota_warn_percent', 70,
    'dayrec_quota_off_percent', 90,
    'dayrec_delete_after', '2027-05-31'
  )
$$;

-- ---------------------------------------------------------------------
-- Retention: from dayrec_delete_after on, every row goes (the files follow through dayrec_trash). Daily with pg_cron
-- where it exists (the live project); without it the function is there and nothing is scheduled.
-- ---------------------------------------------------------------------

create function private.dayrec_retention(p_now timestamptz default now()) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if (p_now at time zone 'utc')::date >= (private.limits() ->> 'dayrec_delete_after')::date then
    delete from public.dayrec_uploads;
    delete from private.dayrec_log;
  end if;
end $$;
revoke all on function private.dayrec_retention(timestamptz) from public, anon, authenticated;

do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('dayrec-retention-daily', '20 3 * * *', 'select private.dayrec_retention()');
  end if;
end $$;

-- ---------------------------------------------------------------------
-- Quota guard, on the plan's file storage (all buckets together): a warning in the database log from 70 percent,
-- uploads stop at 90 percent. Hourly with pg_cron.
-- ---------------------------------------------------------------------

create function private.dayrec_quota_guard() returns void
language plpgsql security definer set search_path = '' as $$
declare used bigint; quota bigint := (private.limits() ->> 'dayrec_quota_mb')::bigint * 1048576;
begin
  if to_regclass('storage.objects') is null then return; end if;
  select coalesce(sum((o.metadata ->> 'size')::bigint), 0) into used from storage.objects o;
  if used * 100 >= quota * (private.limits() ->> 'dayrec_quota_off_percent')::int then
    insert into private.dayrec_quota_stop (id) values (1) on conflict do nothing;
  end if;
  if used * 100 >= quota * (private.limits() ->> 'dayrec_quota_warn_percent')::int then
    raise warning 'dayrec: file storage at % percent of the quota', used * 100 / quota;
  end if;
end $$;
revoke all on function private.dayrec_quota_guard() from public, anon, authenticated;

do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('dayrec-quota-hourly', '40 * * * *', 'select private.dayrec_quota_guard()');
  end if;
end $$;
