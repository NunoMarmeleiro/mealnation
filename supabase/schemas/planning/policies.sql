alter table public.meals enable row level security;

alter table public.meal_dishes enable row level security;

-- Read only: every write goes through save_meal, so a meal always has a named dish.
grant select on public.meals, public.meal_dishes to authenticated;

create policy "members read their household's meals" on public.meals
for select to authenticated
using (household_id in (select private.household_ids_for((select auth.uid()))));

create policy "members read their household's dishes" on public.meal_dishes
for select to authenticated
using (household_id in (select private.household_ids_for((select auth.uid()))));
