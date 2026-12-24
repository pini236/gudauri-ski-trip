-- Ski-day checkpoints (docs/handoff/2026-12-24-dayrec-checkpoints/SERVER-BRIEF.md, docs/ARCHITECTURE.md follow-up 8;
-- contract: server/CONTRACT.md, "Ski-day day summaries"). A recording that is still running sends the same summary
-- every 15 minutes under one rec_id. A replacement takes no place in the recordings' limits, so the sends get their own.
--
--   private.dayrec_puts                      one row per person: how many summaries were taken today (UTC). A date
--                                            only, like everything else here: never the moment of a send.
--   'dayrec_puts_per_day' in private.limits  150. Six recordings of six hours, 25 sends each. Past it a checkpoint is
--                                            refused.
--   'dayrec_puts_final_extra'                30 more, for final summaries only, so that the end never waits a day.
--
-- Apply it BEFORE deploying the function that uses it; the function before it does not notice.

create table private.dayrec_puts (
  user_id uuid primary key references auth.users (id) on delete cascade,
  day date not null default current_date,
  n integer not null default 1
);
alter table private.dayrec_puts enable row level security;
revoke all on private.dayrec_puts from public, anon, authenticated;

-- Two numbers are added to private.limits() as it stands, because the live switch ('dayrec_summary') is set in the
-- function's own text: writing the whole function again from here would turn it off. Stops if anything else changed.
do $$
declare before jsonb := private.limits();
begin
  execute replace(pg_get_functiondef('private.limits()'::regprocedure),
    '''dayrec_per_day'',', '''dayrec_puts_per_day'', 150, ''dayrec_puts_final_extra'', 30, ''dayrec_per_day'',');
  if private.limits() is distinct from before || '{"dayrec_puts_per_day": 150, "dayrec_puts_final_extra": 30}' then
    raise exception 'dayrec checkpoints: private.limits() is not as expected; nothing was changed';
  end if;
end $$;

-- As before, and the new count.
create or replace function private.dayrec_retention(p_now timestamptz default now()) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if (p_now at time zone 'utc')::date >= (private.limits() ->> 'dayrec_delete_after')::date then
    delete from public.dayrec_days;
    delete from private.dayrec_log;
    delete from private.dayrec_puts;
  end if;
end $$;
