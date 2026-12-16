-- Push to group admins on a new join request (docs/ARCHITECTURE.md M-16; contract: server/CONTRACT.md,
-- "Push to group admins"). Additive only: two new tables and three new numbers in private.limits().
--
--   push_tokens  one row per device token. Written only by the server's actions (register_push_token,
--                unregister_push_token), never readable by an app (no grants). Deleted with the account (cascade),
--                when Apple or Google says the token is gone, and by the daily keepalive after 60 days without a
--                new registration.
--   push_sent    one row per group: when its last push went out. The 10-minute collapse claims it atomically.

create table public.push_tokens (
  token text primary key check (length(token) between 16 and 4096),
  user_id uuid not null references public.profiles (id) on delete cascade,
  platform text not null check (platform in ('android', 'ios')),
  env text not null default 'prod' check (env in ('prod', 'sandbox')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index push_tokens_user_idx on public.push_tokens (user_id, updated_at);
create index push_tokens_updated_idx on public.push_tokens (updated_at);

create table public.push_sent (
  group_id uuid primary key references public.groups (id) on delete cascade,
  last_at timestamptz not null default now()
);

alter table public.push_tokens enable row level security;
alter table public.push_sent enable row level security;
-- No policies and no grants: only the server (the database's owner) reads or writes these.
revoke all on public.push_tokens, public.push_sent from anon, authenticated;

-- ---------------------------------------------------------------------
-- Limits: the push numbers join the others in private.limits().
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
    'push_token_days', 60
  )
$$;
