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
grant select, update (name) on public.profiles to authenticated;

-- Read only: households and memberships are created by the activation trigger for now; joining and
-- leaving come with invites (F10).
grant select on public.households, public.household_members to authenticated;

create policy "members read their households" on public.households
for select to authenticated
using (id in (select private.household_ids_for((select auth.uid()))));

create policy "members read their households' memberships" on public.household_members
for select to authenticated
using (household_id in (select private.household_ids_for((select auth.uid()))));
