-- A household has an owner: checked at commit, so the two can be inserted in either order.
-- Deletion cases: docs/domain/user-lifecycle.md. security definer: docs/architecture.md.
create function private.check_household_has_owner()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  checked_ids uuid[];
  checked_id uuid;
begin
  if tg_table_name = 'households' then
    checked_ids := array[new.id];
  elsif tg_op = 'DELETE' then
    checked_ids := array[old.household_id];
  else
    checked_ids := array[old.household_id, new.household_id];
  end if;

  foreach checked_id in array checked_ids loop
    if exists (select 1 from public.households where id = checked_id)
       and not exists (select 1 from public.household_members
                       where household_id = checked_id and role = 'owner') then
      raise exception 'household % has no owner', checked_id;
    end if;
  end loop;
  return null;
end;
$$;

revoke execute on function private.check_household_has_owner() from public, anon, authenticated;

-- A household is never empty (GLOSSARY.md: Household): when its last member goes, it goes too.
-- security definer: docs/architecture.md.
create function private.delete_household_without_members()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.households h
  where h.id = old.household_id
    and not exists (select 1 from public.household_members m where m.household_id = old.household_id);
  return null;
end;
$$;

revoke execute on function private.delete_household_without_members() from public, anon, authenticated;

-- Runs inside the transaction that confirms the email, so the user never exists half-activated.
-- security definer: the auth admin role that confirms the email has no rights on public tables.
create function private.activate_confirmed_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_household_id uuid;
begin
  if exists (select 1 from public.profiles where id = new.id) then
    return new; -- already active: a later sign-in or a second confirmation
  end if;

  insert into public.profiles (id) values (new.id);
  insert into public.households default values returning id into new_household_id;
  insert into public.household_members (household_id, user_id, role)
  values (new_household_id, new.id, 'owner');
  return new;
end;
$$;

revoke execute on function private.activate_confirmed_user() from public, anon, authenticated;

-- The households a user is a member of; the policy pattern is in docs/architecture.md.
-- security definer: reading household_members from a household_members policy would recurse.
create function private.household_ids_for(user_id uuid)
returns setof uuid
language sql
stable
security definer
set search_path = ''
as $$
  select m.household_id from public.household_members m where m.user_id = household_ids_for.user_id;
$$;

revoke execute on function private.household_ids_for(uuid) from public, anon;

grant execute on function private.household_ids_for(uuid) to authenticated;
