-- Users, profiles and households (F01, ADR-0014). States and transitions:
-- docs/domain/user-lifecycle.md. Soft-delete markers come with deleting a user (ADR-0016, #18).

-- Profiles ------------------------------------------------------------------------------------

-- One per user, created when the email is confirmed. The name may stay empty.
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text,
  created_at timestamptz not null default now()
);

-- Households ----------------------------------------------------------------------------------

-- No name yet: a household of one does not need one (F10 adds naming with sharing).
create table public.households (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now()
);

create type public.household_role as enum ('owner', 'member');

create table public.household_members (
  household_id uuid not null references public.households (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  role public.household_role not null default 'member',
  joined_at timestamptz not null default now(),
  primary key (household_id, user_id)
);

create index household_members_user_id_idx on public.household_members (user_id);

-- Exactly one owner per household. At most one: this index, checked at once, so handing over
-- ownership demotes the old owner before promoting the new one.
create unique index household_members_one_owner_idx on public.household_members (household_id)
where role = 'owner';

-- At least one: checked at commit, so a household and its owner can be inserted in either order.
-- A deleted household is not checked (its memberships cascade away with it), so deleting the user
-- of a household of one passes: the household goes with its last member (below). A shared
-- household whose owner is deleted still fails here: handing over ownership first comes with
-- deleting a user (#18).
-- security definer: the check also runs at commit of the auth server's confirming transaction,
-- whose role (supabase_auth_admin) cannot read public tables.
create function public.check_household_has_owner()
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

revoke execute on function public.check_household_has_owner() from public, anon, authenticated;

create constraint trigger household_has_owner
after insert on public.households
deferrable initially deferred
for each row execute function public.check_household_has_owner();

create constraint trigger household_keeps_owner
after update or delete on public.household_members
deferrable initially deferred
for each row execute function public.check_household_has_owner();

-- A household is never empty (GLOSSARY.md: Household): when its last member goes, it goes too.
-- Deleting an auth user cascades through the profile to the membership and on to here.
-- security definer: the cascade runs as whoever deletes the auth user (the auth admin role in
-- Studio or the admin API), which cannot delete from public tables.
create function public.delete_household_without_members()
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

revoke execute on function public.delete_household_without_members() from public, anon, authenticated;

create trigger household_goes_with_last_member
after delete on public.household_members
for each row execute function public.delete_household_without_members();

-- Unverified → Active -------------------------------------------------------------------------

-- Runs inside the transaction that confirms the email, so the user never exists half-activated.
-- security definer: the auth admin role that confirms the email has no rights on public tables.
create function public.activate_confirmed_user()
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

revoke execute on function public.activate_confirmed_user() from public, anon, authenticated;

create trigger activate_on_insert_confirmed
after insert on auth.users
for each row
when (new.email_confirmed_at is not null)
execute function public.activate_confirmed_user();

create trigger activate_on_email_confirmed
after update of email_confirmed_at on auth.users
for each row
when (old.email_confirmed_at is null and new.email_confirmed_at is not null)
execute function public.activate_confirmed_user();

-- Row level security ----------------------------------------------------------------------------

-- Helpers for policies live in `private`, which the Data API does not expose, so nobody can call
-- household_ids_for() with another user's id over RPC.
create schema private;
grant usage on schema private to authenticated;

-- The households a user is a member of. Every household-owned table's policy is
-- `household_id in (select private.household_ids_for((select auth.uid())))`.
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

alter table public.profiles enable row level security;
alter table public.households enable row level security;
alter table public.household_members enable row level security;

create policy "users read their own profile" on public.profiles
for select to authenticated
using (id = (select auth.uid()));

create policy "users update their own profile" on public.profiles
for update to authenticated
using (id = (select auth.uid()))
with check (id = (select auth.uid()));

-- Of a profile, only the name is the user's to change.
revoke update on public.profiles from authenticated, anon;
grant update (name) on public.profiles to authenticated;

-- Households and memberships are created only by the activation trigger for now; joining and
-- leaving come with invites (F10).
create policy "members read their households" on public.households
for select to authenticated
using (id in (select private.household_ids_for((select auth.uid()))));

create policy "members read their households' memberships" on public.household_members
for select to authenticated
using (household_id in (select private.household_ids_for((select auth.uid()))));
