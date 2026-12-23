-- Ski-day recordings, light version (docs/handoff/2026-12-23-dayrec-light/BRIEF.md, docs/ARCHITECTURE.md follow-up 6;
-- contract: server/CONTRACT.md, "Ski-day day summaries"). One small row per recorded day instead of files.
--
--   public.dayrec_days   one row per recording. No client policy; written only by the function's actions.
--   private.dayrec_log   stays: which recordings a person started, for the day and season limits.
--   gone                 the "dayrec" bucket, public.dayrec_uploads, the files' queue and the quota guard.
--
-- The switch: 'dayrec_summary' in private.limits() is FALSE. Turning it on is a separate step (server/README.md).

-- The file upload was never switched on. Stop, and change nothing, if anything was ever stored after all.
do $$
declare files bigint := 0;
begin
  if to_regclass('storage.objects') is not null then
    select count(*) into files from storage.objects where bucket_id = 'dayrec';
  end if;
  if files > 0 or exists (select 1 from public.dayrec_uploads) then
    raise exception 'dayrec light: the old upload holds data (% files); nothing was changed', files;
  end if;
end $$;

do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.unschedule(jobname) from cron.job where jobname in ('dayrec-quota-hourly', 'dayrec-sweep-hourly');
  end if;
  if to_regclass('storage.buckets') is not null then
    -- Storage refuses a direct delete unless the transaction says it means it. The bucket is empty (checked above).
    perform set_config('storage.allow_delete_query', 'true', true);
    delete from storage.buckets where id = 'dayrec';
  end if;
end $$;

drop table public.dayrec_uploads; -- with its trigger
drop function private.dayrec_queue_purge();
drop function private.dayrec_quota_guard();
drop table private.dayrec_trash;
drop table private.dayrec_quota_stop;

create table public.dayrec_days (
  rec_id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null,
  platform text not null check (platform in ('android', 'ios')),
  app_version text not null check (length(app_version) between 1 and 32),
  summary jsonb not null check (pg_column_size(summary) <= 16384),
  updated_on date not null default current_date -- a date only: a time would rebuild the clock times from the seconds
);
create index dayrec_days_user_idx on public.dayrec_days (user_id, day);
alter table public.dayrec_days enable row level security;
revoke all on public.dayrec_days from anon, authenticated;

-- The same for the count of recordings: the day, never the moment of the send.
alter table private.dayrec_log
  alter column at drop default,
  alter column at type date using (at at time zone 'utc')::date,
  alter column at set default current_date;

-- The same numbers as before, without the file and quota ones. 'dayrec_upload' stays false for good (the function no
-- longer reads it).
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
    'dayrec_summary', false,
    'dayrec_per_day', 6,
    'dayrec_per_season', 60,
    'dayrec_global_per_day', 500,
    'dayrec_delete_after', '2027-05-31'
  )
$$;

-- The daily retention job ('dayrec-retention-daily') calls the same function; it now empties the new table.
create or replace function private.dayrec_retention(p_now timestamptz default now()) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if (p_now at time zone 'utc')::date >= (private.limits() ->> 'dayrec_delete_after')::date then
    delete from public.dayrec_days;
    delete from private.dayrec_log;
  end if;
end $$;
