SET local check_function_bodies = off;

CREATE TABLE "public"."meal_dishes" (
  "household_id" uuid    NOT NULL,
  "meal_id"      uuid    NOT NULL,
  "position"     integer NOT NULL,
  "name"         text    NOT NULL,
  CONSTRAINT "meal_dishes_name_check" CHECK ((name ~ '\S'::text)),
  CONSTRAINT "meal_dishes_pkey" PRIMARY KEY (meal_id, "position")
);

ALTER TABLE "public"."meal_dishes"
  ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE "public"."meal_dishes" FROM "anon";

CREATE TABLE "public"."meals" (
  "id"           uuid                   NOT NULL,
  "household_id" uuid                   NOT NULL,
  "date"         date                   NOT NULL,
  "eats_at"      time without time zone NOT NULL,
  "eat_minutes"  integer                NOT NULL,
  CONSTRAINT "meals_eat_minutes_check" CHECK ((eat_minutes > 0)),
  CONSTRAINT "meals_eats_at_check" CHECK ((eats_at < '24:00:00'::time without time zone)),
  CONSTRAINT "meals_id_household_id_key" UNIQUE (id, household_id),
  CONSTRAINT "meals_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."meals"
  ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE "public"."meals" FROM "anon";

CREATE OR REPLACE FUNCTION public.save_meal (
  payload jsonb
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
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
$function$;

REVOKE ALL ON FUNCTION "public"."save_meal"(jsonb) FROM PUBLIC, "anon";

ALTER TABLE "public"."meals"
  ADD CONSTRAINT "meals_household_id_fkey" FOREIGN KEY (household_id) REFERENCES public.households(id) ON DELETE CASCADE;

ALTER TABLE "public"."meal_dishes"
  ADD CONSTRAINT "meal_dishes_meal_id_household_id_fkey" FOREIGN KEY (meal_id, household_id) REFERENCES public.meals(id, household_id) ON DELETE CASCADE;

CREATE INDEX meals_household_id_date_idx ON public.meals USING btree (household_id, date);

CREATE POLICY "members read their household's dishes" ON "public"."meal_dishes"
  FOR SELECT
  TO "authenticated"
  USING ((household_id IN ( SELECT private.household_ids_for(( SELECT auth.uid() AS uid)) AS household_ids_for)));

CREATE POLICY "members read their household's meals" ON "public"."meals"
  FOR SELECT
  TO "authenticated"
  USING ((household_id IN ( SELECT private.household_ids_for(( SELECT auth.uid() AS uid)) AS household_ids_for)));

GRANT EXECUTE ON FUNCTION "public"."save_meal"(jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."save_meal"(jsonb) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."save_meal"(jsonb) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."save_meal"(jsonb) TO "service_role";

REVOKE ALL ON TABLE "public"."meal_dishes" FROM "authenticated";

GRANT SELECT ON TABLE "public"."meal_dishes" TO "authenticated";

REVOKE ALL ON TABLE "public"."meal_dishes" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."meal_dishes" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."meal_dishes" TO "service_role";

REVOKE ALL ON TABLE "public"."meals" FROM "authenticated";

GRANT SELECT ON TABLE "public"."meals" TO "authenticated";

REVOKE ALL ON TABLE "public"."meals" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."meals" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."meals" TO "service_role";
