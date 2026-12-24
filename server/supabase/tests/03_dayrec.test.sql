-- Ski-day summaries: no client reaches the table, the switch starts off, the old upload is gone, and retention deletes.
select plan(19);

select tests.user('dana');
insert into public.dayrec_days (rec_id, user_id, day, platform, app_version, summary)
values ('11111111-1111-4111-8111-111111111111', tests.id('dana'), '2027-01-11', 'ios', '1.0', '{"v":1}');
insert into private.dayrec_puts (user_id) values (tests.id('dana'));

select is((private.limits() ->> 'dayrec_summary')::boolean, false, 'the switch starts off');
select is((private.limits() ->> 'dayrec_puts_per_day')::int, 150, 'the cap on sends');
select is((private.limits() ->> 'dayrec_puts_final_extra')::int, 30, 'and the room kept for the end');
select is((select count(*)::int from storage.buckets where id = 'dayrec'), 0, 'no bucket');
select hasnt_table('public', 'dayrec_uploads', 'no upload table');
select hasnt_table('private', 'dayrec_trash', 'no file queue');
select ok((select relrowsecurity from pg_class where oid = 'public.dayrec_days'::regclass), 'row security on');
select is((select count(*)::int from pg_policies where tablename = 'dayrec_days'), 0, 'no client policy');
select is((select count(*)::int from information_schema.columns
           where table_name in ('dayrec_days', 'dayrec_log', 'dayrec_puts') and data_type like 'timestamp%'), 0, 'dates only, no time of a send');
select throws_ok($$ insert into public.dayrec_days (rec_id, user_id, day, platform, app_version, summary)
  values (gen_random_uuid(), tests.id('dana'), '2027-01-11', 'ios', '1', to_jsonb(repeat(md5('x'), 600))) $$,
  '23514', null, 'a row over 16 KB is refused by the table too');

select tests.as('dana');
select throws_ok($$ select * from public.dayrec_days $$, '42501', null, 'the owner cannot read the table');
select throws_ok($$ delete from public.dayrec_days $$, '42501', null, 'nor delete from it');
select throws_ok($$ insert into public.dayrec_days (rec_id, user_id, day, platform, app_version, summary)
  values (gen_random_uuid(), auth.uid(), '2027-01-11', 'ios', '1', '{}') $$, '42501', null, 'nor write to it');

select throws_ok($$ select * from private.dayrec_puts $$, '42501', null, 'nor see the count of sends');

select tests.as_anon();
select throws_ok($$ select * from public.dayrec_days $$, '42501', null, 'anon cannot read the table');

select tests.as_owner();
select private.dayrec_retention('2027-05-30T23:00:00Z');
select is((select count(*)::int from public.dayrec_days), 1, 'kept the day before the date');
select private.dayrec_retention('2027-05-31T00:30:00Z');
select is((select count(*)::int from public.dayrec_days), 0, 'deleted on 31.5.2027');
select is((select count(*)::int from private.dayrec_log), 0, 'and the count of recordings');
select is((select count(*)::int from private.dayrec_puts), 0, 'and of sends');

select * from finish();
