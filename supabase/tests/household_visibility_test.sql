-- Two users, each with a household of one: each sees only their own profile and household.
begin;
select plan(12);

insert into auth.users (id, email, aud, role, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000000a2', 'a@example.com', 'authenticated', 'authenticated', now()),
  ('00000000-0000-0000-0000-0000000000b2', 'b@example.com', 'authenticated', 'authenticated', now());

create temp table homes as
select user_id, household_id from public.household_members
where user_id in ('00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000b2');
grant select on homes to authenticated, anon;

-- The helper RLS policies use.
select results_eq(
  $$ select private.household_ids_for('00000000-0000-0000-0000-0000000000a2') $$,
  $$ select household_id from homes where user_id = '00000000-0000-0000-0000-0000000000a2' $$,
  'household_ids_for returns the households a user is a member of'
);
select is_empty(
  $$ select private.household_ids_for('00000000-0000-0000-0000-0000000000ff') $$,
  'household_ids_for returns nothing for a user without households'
);
select is_empty(
  $$ select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where p.proname = 'household_ids_for' and n.nspname = 'public' $$,
  'household_ids_for is not exposed through the Data API (not in public)'
);

-- Signed in as user A.
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-0000-0000-0000000000a2", "role": "authenticated"}';

select results_eq(
  'select id from public.profiles',
  $$ values ('00000000-0000-0000-0000-0000000000a2'::uuid) $$,
  'a user sees only their own profile'
);
select results_eq(
  'select id from public.households',
  $$ select household_id from homes where user_id = '00000000-0000-0000-0000-0000000000a2' $$,
  'a user sees only their own household'
);
select results_eq(
  'select user_id from public.household_members',
  $$ values ('00000000-0000-0000-0000-0000000000a2'::uuid) $$,
  'a user sees only the memberships of their own household'
);

update public.profiles set name = 'Ana' where id = '00000000-0000-0000-0000-0000000000a2';
update public.profiles set name = 'Hacked' where id = '00000000-0000-0000-0000-0000000000b2';
select results_eq(
  'select name from public.profiles',
  $$ values ('Ana') $$,
  'a user can name their own profile'
);

select throws_ok(
  'insert into public.households default values',
  '42501',
  null,
  'a user cannot create households directly'
);
select throws_ok(
  $$ insert into public.household_members (household_id, user_id, role)
     select household_id, '00000000-0000-0000-0000-0000000000a2', 'member' from homes
     where user_id = '00000000-0000-0000-0000-0000000000b2' $$,
  '42501',
  null,
  'a user cannot join another household directly'
);

-- Not signed in.
reset role;
set local role anon;
select throws_ok('select 1 from public.profiles', '42501', null, 'anon cannot read profiles');
select throws_ok('select 1 from public.households', '42501', null, 'anon cannot read households');

reset role;
select is(
  (select name from public.profiles where id = '00000000-0000-0000-0000-0000000000b2'),
  null,
  'a user cannot rename another user''s profile'
);

select * from finish();
rollback;
