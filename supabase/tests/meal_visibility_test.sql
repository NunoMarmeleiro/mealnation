-- Members see and change only their household's meals and dishes, through save_meal or around it.
begin;
select plan(17);

-- A shares a household with C; B has a household of one.
insert into auth.users (id, email, aud, role, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000000a4', 'a@example.com', 'authenticated', 'authenticated', now()),
  ('00000000-0000-0000-0000-0000000000b4', 'b@example.com', 'authenticated', 'authenticated', now()),
  ('00000000-0000-0000-0000-0000000000c4', 'c@example.com', 'authenticated', 'authenticated', now());

create temp table homes as
select user_id, household_id from public.household_members
where user_id in ('00000000-0000-0000-0000-0000000000a4', '00000000-0000-0000-0000-0000000000b4');
grant select on homes to authenticated, anon;

insert into public.household_members (household_id, user_id)
select household_id, '00000000-0000-0000-0000-0000000000c4' from homes
where user_id = '00000000-0000-0000-0000-0000000000a4';

-- A payload with this ID and dish, for the household of A or of B.
create function pg_temp.meal(id text, home_of text, dish text) returns jsonb language sql as $$
  select jsonb_build_object(
    'id', meal.id,
    'household_id', (select h.household_id from homes h where h.user_id = home_of::uuid),
    'date', '2026-07-06',
    'eats_at', '14:00',
    'dishes', jsonb_build_array(jsonb_build_object('name', dish))
  );
$$;

set local role authenticated;

-- Signed in as A.
set local request.jwt.claims = '{"sub": "00000000-0000-0000-0000-0000000000a4", "role": "authenticated"}';
select lives_ok(
  $$ select public.save_meal(pg_temp.meal('10000000-0000-0000-0000-00000000000a',
       '00000000-0000-0000-0000-0000000000a4', 'Soup')) $$,
  'a member saves a meal in their household'
);

-- Signed in as C, the other member.
set local request.jwt.claims = '{"sub": "00000000-0000-0000-0000-0000000000c4", "role": "authenticated"}';
select results_eq(
  'select name from public.meal_dishes',
  $$ values ('Soup') $$,
  'another member of the household sees the meal'
);
select lives_ok(
  $$ select public.save_meal(pg_temp.meal('10000000-0000-0000-0000-00000000000a',
       '00000000-0000-0000-0000-0000000000a4', 'Lentil soup')) $$,
  'another member of the household changes the meal'
);

-- Signed in as B, from another household.
set local request.jwt.claims = '{"sub": "00000000-0000-0000-0000-0000000000b4", "role": "authenticated"}';
select is_empty('select 1 from public.meals', 'a user does not see another household''s meals');
select is_empty('select 1 from public.meal_dishes', 'a user does not see another household''s dishes');
select throws_ok(
  $$ select public.save_meal(pg_temp.meal('10000000-0000-0000-0000-00000000000b',
       '00000000-0000-0000-0000-0000000000a4', 'Intruder')) $$,
  'not_a_household_member',
  'a user cannot add a meal to another household'
);
select throws_ok(
  $$ select public.save_meal(pg_temp.meal('10000000-0000-0000-0000-00000000000a',
       '00000000-0000-0000-0000-0000000000a4', 'Intruder')) $$,
  'not_a_household_member',
  'a user cannot change another household''s meal'
);
select throws_ok(
  $$ select public.save_meal(pg_temp.meal('10000000-0000-0000-0000-00000000000a',
       '00000000-0000-0000-0000-0000000000b4', 'Intruder')) $$,
  'meal_in_another_household',
  'a user cannot take over another household''s meal by saving it as their own'
);
select throws_ok(
  $$ select public.save_meal(pg_temp.meal('10000000-0000-0000-0000-00000000000b',
       '00000000-0000-0000-0000-0000000000b4', 'Soup') - 'household_id') $$,
  'not_a_household_member',
  'a meal without a household is refused'
);

-- Around save_meal, as a member writing directly to their own household.
set local request.jwt.claims = '{"sub": "00000000-0000-0000-0000-0000000000a4", "role": "authenticated"}';
select results_eq(
  'select household_id, name from public.meal_dishes',
  $$ select household_id, 'Lentil soup' from homes
     where user_id = '00000000-0000-0000-0000-0000000000a4' $$,
  'the meal is as its household left it'
);
select throws_ok(
  $$ insert into public.meals (id, household_id, date, eats_at, eat_minutes)
     select '10000000-0000-0000-0000-00000000000c', household_id, '2026-07-06', '14:00', 30
     from homes where user_id = '00000000-0000-0000-0000-0000000000a4' $$,
  '42501', null, 'a member cannot insert a meal directly, which could have no dish'
);
select throws_ok(
  $$ update public.meals set eats_at = '15:00' $$,
  '42501', null, 'a member cannot update a meal directly'
);
select throws_ok(
  'delete from public.meals',
  '42501', null, 'a member cannot delete a meal directly'
);
select throws_ok(
  $$ insert into public.meal_dishes (household_id, meal_id, position, name)
     select household_id, '10000000-0000-0000-0000-00000000000a', 2, 'Rice'
     from homes where user_id = '00000000-0000-0000-0000-0000000000a4' $$,
  '42501', null, 'a member cannot insert a dish directly'
);
select throws_ok(
  $$ update public.meal_dishes set name = 'Rice' $$,
  '42501', null, 'a member cannot update a dish directly'
);
select throws_ok(
  'delete from public.meal_dishes',
  '42501', null, 'a member cannot delete a dish directly, which could be the last one'
);

-- Not signed in.
reset role;
set local role anon;
select throws_ok(
  $$ select public.save_meal('{}') $$,
  '42501', null, 'anon cannot save a meal'
);

select * from finish();
rollback;
