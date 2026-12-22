-- Ski-day recordings: no client reaches the table or the bucket, the switch starts off, and retention deletes.
select plan(14);

select tests.user('dana');
insert into public.dayrec_uploads (rec_id, user_id, folder, platform, app_version, started_at, kb)
values ('11111111-1111-4111-8111-111111111111', tests.id('dana'), tests.id('dana'), 'ios', '1.0', now(), 10);

select is((private.limits() ->> 'dayrec_upload')::boolean, false, 'the switch starts off');
select is((select public from storage.buckets where id = 'dayrec'), false, 'the bucket is private');
select is((select count(*)::int from pg_policies where schemaname = 'storage' and tablename = 'objects'), 0,
  'no client policy on storage objects');
select ok((select relrowsecurity from pg_class where oid = 'public.dayrec_uploads'::regclass), 'row security on');

select tests.as('dana');
select throws_ok($$ select * from public.dayrec_uploads $$, '42501', null, 'the owner cannot read the table');
select throws_ok($$ delete from public.dayrec_uploads $$, '42501', null, 'nor delete from it');
select throws_ok($$ insert into public.dayrec_uploads (rec_id, user_id, folder, platform, app_version, started_at, kb)
  values (gen_random_uuid(), auth.uid(), auth.uid(), 'ios', '1', now(), 1) $$, '42501', null, 'nor write to it');
select is((select count(*)::int from storage.objects where bucket_id = 'dayrec'), 0, 'sees no file');
select throws_ok($$ insert into storage.objects (bucket_id, name) values ('dayrec', 'x/y') $$, '42501', null,
  'cannot write a file directly');

select tests.as_anon();
select throws_ok($$ select * from public.dayrec_uploads $$, '42501', null, 'anon cannot read the table');
select throws_ok($$ insert into storage.objects (bucket_id, name) values ('dayrec', 'x/y') $$, '42501', null,
  'anon cannot write a file');

select tests.as_owner();
select private.dayrec_retention('2027-05-30T23:00:00Z');
select is((select count(*)::int from public.dayrec_uploads), 1, 'kept the day before the date');
select private.dayrec_retention('2027-05-31T00:30:00Z');
select is((select count(*)::int from public.dayrec_uploads), 0, 'deleted on 31.5.2027');
select is((select count(*)::int from private.dayrec_trash where rec_id = '11111111-1111-4111-8111-111111111111'), 1,
  'and its files are queued for removal');

select * from finish();
