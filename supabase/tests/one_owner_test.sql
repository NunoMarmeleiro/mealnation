-- A household has exactly one owner (GLOSSARY.md: Owner), enforced in the database.
begin;
select plan(5);

-- Two confirmed users, each the owner of a household of one.
insert into auth.users (id, email, aud, role, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000000a1', 'a@example.com', 'authenticated', 'authenticated', now()),
  ('00000000-0000-0000-0000-0000000000b1', 'b@example.com', 'authenticated', 'authenticated', now());

create temp table h as
select household_id as id from public.household_members
where user_id = '00000000-0000-0000-0000-0000000000a1';

select throws_ok(
  $$ insert into public.household_members (household_id, user_id, role)
     select id, '00000000-0000-0000-0000-0000000000b1', 'owner' from h $$,
  '23505',
  null,
  'a household cannot get a second owner'
);

select lives_ok(
  $$ insert into public.household_members (household_id, user_id, role)
     select id, '00000000-0000-0000-0000-0000000000b1', 'member' from h $$,
  'a household can get an ordinary member'
);

savepoint before_demote;
update public.household_members set role = 'member'
where user_id = '00000000-0000-0000-0000-0000000000a1' and household_id = (select id from h);
select throws_ok(
  'set constraints all immediate',
  'P0001',
  null,
  'a household cannot be left without an owner'
);
rollback to savepoint before_demote;

savepoint before_empty;
insert into public.households default values;
select throws_ok(
  'set constraints all immediate',
  'P0001',
  null,
  'a household cannot be created without an owner'
);
rollback to savepoint before_empty;

-- Handing over ownership in one transaction: demote, then promote.
update public.household_members set role = 'member'
where user_id = '00000000-0000-0000-0000-0000000000a1' and household_id = (select id from h);
update public.household_members set role = 'owner'
where user_id = '00000000-0000-0000-0000-0000000000b1' and household_id = (select id from h);
select lives_ok('set constraints all immediate', 'ownership can pass to another member');

select * from finish();
rollback;
