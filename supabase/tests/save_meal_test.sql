-- save_meal(payload) saves a meal and its dishes together (docs/features/F05-weekly-meal-prep-calendar.md).
begin;
select plan(17);

insert into auth.users (id, email, aud, role, email_confirmed_at)
values ('00000000-0000-0000-0000-0000000000a3', 'a@example.com', 'authenticated', 'authenticated',
        now());

-- A payload for user A's household; `changes` replaces or adds top-level fields.
create function pg_temp.meal(changes jsonb default '{}') returns jsonb language sql as $$
  select jsonb_build_object(
    'id', '10000000-0000-0000-0000-000000000001',
    'household_id', (select household_id from public.household_members),
    'date', '2026-07-06',
    'eats_at', '14:00',
    'dishes', '[{"name": "Lentil soup"}]'::jsonb
  ) || changes;
$$;

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-0000-0000-0000000000a3", "role": "authenticated"}';

select public.save_meal(pg_temp.meal());

select results_eq(
  'select date, eats_at, eat_minutes from public.meals',
  $$ values ('2026-07-06'::date, '14:00'::time, 30) $$,
  'a meal is saved on its day and time, and eating lasts 30 minutes by default'
);
select results_eq(
  'select meal_id, position, name from public.meal_dishes',
  $$ values ('10000000-0000-0000-0000-000000000001'::uuid, 1, 'Lentil soup') $$,
  'the typed name is saved as the meal''s first dish'
);

-- Refusals: the app tells them apart by these codes (ADR-0017).
select throws_ok(
  $$ select public.save_meal(pg_temp.meal('{"id": "10000000-0000-0000-0000-000000000002",
                                            "dishes": []}')) $$,
  'meal_without_dish',
  'a meal with an empty list of dishes is refused'
);
select throws_ok(
  $$ select public.save_meal(pg_temp.meal('{"id": "10000000-0000-0000-0000-000000000002"}')
                             - 'dishes') $$,
  'meal_without_dish',
  'a meal that says nothing about dishes is refused'
);
select throws_ok(
  $$ select public.save_meal(pg_temp.meal('{"id": "10000000-0000-0000-0000-000000000002",
                                            "dishes": [{"name": "Rice"}, {}]}')) $$,
  'dish_without_name',
  'a dish without a name is refused, even beside a named one'
);
select throws_ok(
  $$ select public.save_meal(pg_temp.meal('{"id": "10000000-0000-0000-0000-000000000002",
                                            "dishes": [{"name": " \t"}]}')) $$,
  'dish_without_name',
  'a name of only spaces is no name'
);
select throws_ok(
  $$ select public.save_meal(pg_temp.meal('{"id": "10000000-0000-0000-0000-000000000002",
                                            "eats_at": "24:00"}')) $$,
  '23514', null, 'a meal at 24:00 is refused: that is 00:00 on the next day'
);
select is_empty(
  $$ select id from public.meals where id = '10000000-0000-0000-0000-000000000002' $$,
  'a refused meal is not saved without its dishes'
);

-- Retries: the app sends the same ID again when it never heard the answer (ADR-0018).
select lives_ok(
  $$ select public.save_meal(pg_temp.meal()) $$,
  'saving the same meal again succeeds'
);
select results_eq(
  $$ select m.eats_at, d.name from public.meals m join public.meal_dishes d on d.meal_id = m.id $$,
  $$ values ('14:00'::time, 'Lentil soup') $$,
  'a retry adds no second meal and no second dish'
);
select lives_ok(
  $$ select public.save_meal(pg_temp.meal('{"date": "2026-07-07", "eats_at": "20:15",
                                            "eat_minutes": 45, "dishes": [{"name": "Dal"}]}')) $$,
  'a retry may carry what the user changed in the meantime'
);
select results_eq(
  $$ select m.date, m.eats_at, m.eat_minutes, d.position, d.name
     from public.meals m join public.meal_dishes d on d.meal_id = m.id $$,
  $$ values ('2026-07-07'::date, '20:15'::time, 45, 1, 'Dal') $$,
  'the last save of a meal wins, dishes included'
);
select throws_ok(
  $$ select public.save_meal(pg_temp.meal('{"eats_at": "09:00", "dishes": [{"name": ""}]}')) $$,
  'dish_without_name',
  'saving an existing meal follows the same rules'
);
select results_eq(
  $$ select m.eats_at, d.name from public.meals m join public.meal_dishes d on d.meal_id = m.id $$,
  $$ values ('20:15'::time, 'Dal') $$,
  'a refused save leaves the existing meal as it was'
);

-- The app allows and shows, it doesn't forbid (ADR-0021).
select lives_ok(
  $$ select public.save_meal(pg_temp.meal('{"id": "10000000-0000-0000-0000-000000000003",
                                            "date": "2026-07-07", "eats_at": "20:15"}')) $$,
  'a meal may overlap another one'
);
select lives_ok(
  $$ select public.save_meal(pg_temp.meal('{"id": "10000000-0000-0000-0000-000000000004",
                                            "date": "2020-01-01", "eats_at": "08:00"}')) $$,
  'a meal may be added in the past'
);

-- Wall-clock times: saved with the clock in one zone, read with it in another.
set local timezone = 'Pacific/Auckland';
select public.save_meal(pg_temp.meal('{"id": "10000000-0000-0000-0000-000000000005",
                                       "date": "2026-10-25", "eats_at": "00:30"}'));
set local timezone = 'America/Los_Angeles';
select results_eq(
  $$ select date::text, eats_at::text from public.meals
     where id = '10000000-0000-0000-0000-000000000005' $$,
  $$ values ('2026-10-25', '00:30:00') $$,
  'a meal keeps its day and time when the time zone changes'
);

select * from finish();
rollback;
