-- Saves a meal with its dishes, all or nothing. Saving a known ID replaces that meal, so a retry after
-- a lost response is harmless. security definer: clients have no write access to these tables (ADR-0017).
create function public.save_meal(payload jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  dishes jsonb := coalesce(nullif(payload -> 'dishes', 'null'), '[]');
begin
  if not exists (
    select 1 from private.household_ids_for((select auth.uid())) as h (id)
    where h.id = (payload ->> 'household_id')::uuid
  ) then
    raise exception 'not_a_household_member'
      using detail = 'the caller is not a member of the household in the payload';
  end if;
  if jsonb_array_length(dishes) = 0 then
    raise exception 'meal_without_dish' using detail = 'a meal needs at least one dish';
  end if;
  if exists (
    select 1 from jsonb_array_elements(dishes) as d (dish)
    where coalesce(d.dish ->> 'name', '') !~ '\S'
  ) then
    raise exception 'dish_without_name' using detail = 'every dish needs a name that is not blank';
  end if;

  insert into public.meals as m (id, household_id, date, eats_at, eat_minutes)
  values (
    (payload ->> 'id')::uuid,
    (payload ->> 'household_id')::uuid,
    (payload ->> 'date')::date,
    (payload ->> 'eats_at')::time,
    coalesce((payload ->> 'eat_minutes')::int, 30)
  )
  on conflict (id) do update
  set date = excluded.date, eats_at = excluded.eats_at, eat_minutes = excluded.eat_minutes
  -- Without this, a user could overwrite any household's meal by sending its ID with their own.
  where m.household_id = excluded.household_id;
  if not found then
    raise exception 'meal_in_another_household'
      using detail = 'a meal with this id exists in a household other than the one in the payload';
  end if;

  delete from public.meal_dishes d where d.meal_id = (payload ->> 'id')::uuid;
  insert into public.meal_dishes (household_id, meal_id, position, name)
  select (payload ->> 'household_id')::uuid, (payload ->> 'id')::uuid, d.position, d.dish ->> 'name'
  from jsonb_array_elements(dishes) with ordinality as d (dish, position);
end;
$$;

revoke execute on function public.save_meal(jsonb) from public, anon;

grant execute on function public.save_meal(jsonb) to authenticated;
