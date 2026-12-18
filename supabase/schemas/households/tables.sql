-- One per user, created when the email is confirmed. The name may stay empty.
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text,
  created_at timestamptz not null default now()
);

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
