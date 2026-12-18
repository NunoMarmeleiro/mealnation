-- Unverified → Active (docs/domain/user-lifecycle.md): confirming the email creates a profile, a
-- household of one and an owner membership; requesting a code creates nothing.
begin;
select plan(10);

-- Requesting a code: GoTrue inserts an auth user whose email is not confirmed yet.
insert into auth.users (id, email, aud, role)
values ('00000000-0000-0000-0000-00000000000a', 'a@example.com', 'authenticated', 'authenticated');

select is(
  (select count(*)::int from public.profiles where id = '00000000-0000-0000-0000-00000000000a'),
  0,
  'requesting a code creates no profile'
);
select is(
  (select count(*)::int from public.household_members
   where user_id = '00000000-0000-0000-0000-00000000000a'),
  0,
  'requesting a code creates no membership'
);

-- Requesting a second code changes the user but still confirms nothing.
update auth.users set recovery_sent_at = now() where id = '00000000-0000-0000-0000-00000000000a';
select is(
  (select count(*)::int from public.profiles where id = '00000000-0000-0000-0000-00000000000a'),
  0,
  'requesting another code still creates no profile'
);

-- GoTrue confirms the email as supabase_auth_admin, which has no rights on public tables, so every
-- function that runs in that transaction (including the owner check at commit) must be definer.
select ok(
  (select bool_and(p.prosecdef) from pg_proc p
   join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'private'
     and p.proname in ('activate_confirmed_user', 'check_household_has_owner')
   having count(*) = 2),
  'the activation trigger and the owner check run with definer rights'
);

-- The first successful code confirms the email.
update auth.users set email_confirmed_at = now() where id = '00000000-0000-0000-0000-00000000000a';

select is(
  (select name from public.profiles where id = '00000000-0000-0000-0000-00000000000a'),
  null,
  'confirming the email creates a profile with an empty name'
);
select results_eq(
  $$ select role::text from public.household_members
     where user_id = '00000000-0000-0000-0000-00000000000a' $$,
  array['owner'],
  'confirming the email makes the user owner of exactly one household'
);
select isnt(
  (select joined_at from public.household_members
   where user_id = '00000000-0000-0000-0000-00000000000a'),
  null,
  'the owner membership records joined_at'
);
select is(
  (select count(*)::int from public.household_members m
   where m.household_id = (select household_id from public.household_members
                           where user_id = '00000000-0000-0000-0000-00000000000a')),
  1,
  'the new household has one member'
);

-- Later sign-ins update the auth user again; nothing is created twice.
update auth.users set last_sign_in_at = now(), email_confirmed_at = now()
where id = '00000000-0000-0000-0000-00000000000a';
select is(
  (select count(*)::int from public.household_members
   where user_id = '00000000-0000-0000-0000-00000000000a'),
  1,
  'signing in again creates no second household'
);

-- An auth user created already confirmed (admin API, autoconfirm) is activated too.
insert into auth.users (id, email, aud, role, email_confirmed_at)
values ('00000000-0000-0000-0000-00000000000b', 'b@example.com', 'authenticated', 'authenticated', now());
select is(
  (select count(*)::int from public.household_members
   where user_id = '00000000-0000-0000-0000-00000000000b' and role = 'owner'),
  1,
  'a user inserted already confirmed gets a household of one'
);

select * from finish();
rollback;
