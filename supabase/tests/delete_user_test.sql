-- Deleting a user's auth row (Studio, the admin API, the purge of #18) cascades through the profile
-- and the membership. GLOSSARY.md, Household: when its last member goes, the household goes too.
begin;
select plan(5);

insert into auth.users (id, email, aud, role, email_confirmed_at)
values ('00000000-0000-0000-0000-0000000000d1', 'd@example.com', 'authenticated', 'authenticated',
        now());

create temp table h as
select household_id as id from public.household_members
where user_id = '00000000-0000-0000-0000-0000000000d1';

-- The admin API deletes as supabase_auth_admin, which has no rights on public tables, so the
-- trigger that deletes the emptied household must run with definer rights.
select ok(
  (select p.prosecdef from pg_proc p
   join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'private' and p.proname = 'delete_household_without_members'),
  'the household cleanup runs with definer rights'
);

select lives_ok(
  $$ delete from auth.users where id = '00000000-0000-0000-0000-0000000000d1';
     set constraints all immediate $$,
  'deleting the auth user of a household of one succeeds'
);
select is(
  (select count(*)::int from public.households where id = (select id from h)),
  0,
  'the household of one goes with its last member'
);
select is(
  (select count(*)::int from public.profiles where id = '00000000-0000-0000-0000-0000000000d1'),
  0,
  'the profile goes with the user'
);
select is(
  (select count(*)::int from public.household_members
   where user_id = '00000000-0000-0000-0000-0000000000d1'),
  0,
  'the membership goes with the user'
);

select * from finish();
rollback;
