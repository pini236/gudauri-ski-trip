-- Group live location (docs/ARCHITECTURE.md M-14, changed by M-15; contract: server/CONTRACT.md, "Live location").
-- Additive only: three new tables, their rules, a cleanup job. No existing table, rule or action changes.
--
--   live_shares     one row per person per group: "yes" on the group's card. Written only by the server's actions.
--                   Leaving the group, being removed, the group's deletion and account deletion delete it in the same
--                   transaction (a foreign key to the membership row).
--   live_positions  one row per person, the latest rounded point. Written by the app itself (upsert of its own row),
--                   only while it has an active share, only inside the Gudauri box, at most every 5 s. No history.
--   live_blocks     a block hides two people from each other in every group, both ways. Written by the actions.
--
-- Who sees whose point (private.can_see_live): both share a group where both have an active share (not paused,
-- consent not ended), neither blocked the other, and the point is less than 10 minutes old. Everything else returns
-- nothing, without an error. The shared fixture tools/fixtures/live-share.json holds the same rule as cases.

-- ---------------------------------------------------------------------
-- The Gudauri box: site/data/terrain.json bounds plus 1 km, rounded outward, in 1e-4 degrees (repeated in
-- tools/fixtures/live-share.json, "box"). One place in the database: this function.
-- ---------------------------------------------------------------------

create function private.live_box() returns jsonb language sql immutable set search_path = '' as $$
  select jsonb_build_object('lat_min_e4', 424310, 'lat_max_e4', 425890, 'lon_min_e4', 443878, 'lon_max_e4', 445922)
$$;

-- ---------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------

create table public.live_shares (
  user_id uuid not null references public.profiles (id) on delete cascade,
  group_id uuid not null references public.groups (id) on delete cascade,
  consented_at timestamptz not null default now(),
  -- The day after the group's trip ends, or 30 days after consent without an end date; never more than 60 days.
  consent_until timestamptz not null,
  paused boolean not null default false,
  primary key (user_id, group_id),
  -- Leaving, removal and group deletion remove the share with the membership, in the same transaction.
  foreign key (group_id, user_id) references public.group_members (group_id, user_id) on delete cascade,
  check (consent_until > consented_at and consent_until <= consented_at + interval '60 days')
);
create index live_shares_group_idx on public.live_shares (group_id);

create table public.live_positions (
  user_id uuid primary key default auth.uid() references public.profiles (id) on delete cascade,
  -- Degrees times 10,000 (about 11 m), so nothing finer can be stored.
  lat_e4 integer not null,
  lon_e4 integer not null,
  -- Accuracy in metres, rounded up to 10, 10 to 200.
  acc_m smallint not null check (acc_m between 10 and 200 and acc_m % 10 = 0),
  updated_at timestamptz not null default now(),
  constraint live_positions_in_area check (lat_e4 between 424310 and 425890 and lon_e4 between 443878 and 445922)
);
create index live_positions_updated_idx on public.live_positions (updated_at);

create table public.live_blocks (
  blocker uuid not null references public.profiles (id) on delete cascade,
  blocked uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker, blocked),
  check (blocker <> blocked)
);
create index live_blocks_blocked_idx on public.live_blocks (blocked);

-- ---------------------------------------------------------------------
-- Helpers (security definer, so they read the tables without recursing into their own rules)
-- ---------------------------------------------------------------------

-- An active share: consented, not paused, consent not ended.
create function private.has_active_share(p_user uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.live_shares s
                 where s.user_id = p_user and not s.paused and s.consent_until > now())
$$;

-- A block between the caller and p_user, either way.
create function private.live_blocked(p_user uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.live_blocks b
                 where (b.blocker = auth.uid() and b.blocked = p_user) or (b.blocker = p_user and b.blocked = auth.uid()))
$$;

-- The caller may see p_user's point: a group where both have an active share, and no block either way. Freshness
-- (10 minutes) is in the row rule. Reciprocal: without my own active share in that group I see no one there.
create function private.can_see_live(p_user uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_user <> auth.uid()
     and exists (select 1 from public.live_shares me
                 join public.live_shares them on them.group_id = me.group_id and them.user_id = p_user
                 where me.user_id = auth.uid()
                   and not me.paused and me.consent_until > now()
                   and not them.paused and them.consent_until > now())
     and not private.live_blocked(p_user)
$$;

revoke all on function private.live_box(), private.has_active_share(uuid), private.live_blocked(uuid),
  private.can_see_live(uuid) from public, anon, authenticated;
grant execute on function private.live_box(), private.has_active_share(uuid), private.live_blocked(uuid),
  private.can_see_live(uuid) to authenticated;

-- ---------------------------------------------------------------------
-- Guards
-- ---------------------------------------------------------------------

-- A position write: only my own row, only while I share, only inside the box, at most every 5 s. The accuracy is
-- rounded up to 10 m (at least 10); worse than 200 m is refused (the app sends nothing then). The time is the
-- server's. Errors are short codes (P0001), like the other guards: not_sharing, outside_area, rate_limited,
-- invalid_input.
create function private.live_positions_guard() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  b jsonb := private.live_box();
begin
  -- Security definer: current_user is the owner here, so the caller is told by auth.uid() (null for the server).
  if auth.uid() is not null and new.user_id is distinct from auth.uid() then
    raise exception 'not_yours' using errcode = 'P0001';
  end if;
  if tg_op = 'UPDATE' and new.user_id <> old.user_id then
    raise exception 'not_yours' using errcode = 'P0001';
  end if;
  if not private.has_active_share(new.user_id) then
    raise exception 'not_sharing' using errcode = 'P0001';
  end if;
  if new.lat_e4 is null or new.lon_e4 is null or new.acc_m is null or new.acc_m < 0 or new.acc_m > 200 then
    raise exception 'invalid_input' using errcode = 'P0001';
  end if;
  if new.lat_e4 not between (b ->> 'lat_min_e4')::int and (b ->> 'lat_max_e4')::int
     or new.lon_e4 not between (b ->> 'lon_min_e4')::int and (b ->> 'lon_max_e4')::int then
    raise exception 'outside_area' using errcode = 'P0001';
  end if;
  if tg_op = 'UPDATE' and old.updated_at > now() - make_interval(secs => (private.limits() ->> 'live_rate_s')::int) then
    raise exception 'rate_limited' using errcode = 'P0001';
  end if;
  new.acc_m := greatest(10, ceil(new.acc_m / 10.0)::int * 10);
  new.updated_at := now();
  return new;
end $$;

create trigger live_positions_guard before insert or update on public.live_positions
  for each row execute function private.live_positions_guard();

-- When my last active share goes (paused, withdrawn, consent ended, left or removed from the group, account
-- deleted), my point goes in the same transaction.
create function private.live_shares_after() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if not private.has_active_share(old.user_id) then
    delete from public.live_positions where user_id = old.user_id;
  end if;
  return null;
end $$;

create trigger live_shares_after after update or delete on public.live_shares
  for each row execute function private.live_shares_after();

revoke all on function private.live_positions_guard(), private.live_shares_after() from public, anon, authenticated;

-- ---------------------------------------------------------------------
-- Limits: the position rate joins the others in private.limits().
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
    'live_consent_max_days', 60
  )
$$;

-- ---------------------------------------------------------------------
-- Row level security
-- ---------------------------------------------------------------------

alter table public.live_shares enable row level security;
alter table public.live_positions enable row level security;
alter table public.live_blocks enable row level security;

revoke all on public.live_shares, public.live_positions, public.live_blocks from anon, authenticated;

-- live_positions: my own row always; another member's only while visible (above) and less than 10 minutes old.
-- I write only my own row (upsert); no delete (pausing or withdrawing removes it).
grant select on public.live_positions to authenticated;
grant insert (lat_e4, lon_e4, acc_m) on public.live_positions to authenticated;
grant update (lat_e4, lon_e4, acc_m) on public.live_positions to authenticated;
create policy live_positions_select on public.live_positions for select to authenticated
  using (user_id = (select auth.uid())
         or (updated_at > now() - interval '10 minutes' and private.can_see_live(user_id)));
create policy live_positions_insert_own on public.live_positions for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy live_positions_update_own on public.live_positions for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- live_shares: my own, and the shares of my groups (who agreed, who paused: the group list), except between people
-- who blocked each other. Changes only through the actions.
grant select on public.live_shares to authenticated;
create policy live_shares_select on public.live_shares for select to authenticated
  using (user_id = (select auth.uid())
         or (private.is_member(group_id) and not private.live_blocked(user_id)));

-- live_blocks: only the blocks I made. Changes only through the actions.
grant select on public.live_blocks to authenticated;
create policy live_blocks_select_own on public.live_blocks for select to authenticated
  using (blocker = (select auth.uid()));

-- ---------------------------------------------------------------------
-- Cleanup: points 10 minutes after the last send, shares after their consent ends (the trigger above then removes
-- the point). The reads already filter by time, so this is hygiene, not security. Every minute with pg_cron where it
-- exists (the live project); without it (plain Postgres, local tests) the function is there and nothing is scheduled.
-- ---------------------------------------------------------------------

create function private.live_cleanup() returns void
language plpgsql security definer set search_path = '' as $$
begin
  delete from public.live_shares where consent_until <= now();
  delete from public.live_positions
  where updated_at < now() - make_interval(mins => (private.limits() ->> 'live_gone_min')::int);
end $$;
revoke all on function private.live_cleanup() from public, anon, authenticated;

do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('live-cleanup-1min', '* * * * *', 'select private.live_cleanup()');
  end if;
end $$;

-- ---------------------------------------------------------------------
-- Realtime: share and block changes wake a read (positions are polled every 15 s, never on Realtime).
-- ---------------------------------------------------------------------

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.live_shares, public.live_blocks;
  end if;
end $$;
