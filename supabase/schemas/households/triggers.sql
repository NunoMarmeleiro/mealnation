create constraint trigger household_has_owner
after insert on public.households
deferrable initially deferred
for each row execute function private.check_household_has_owner();

create constraint trigger household_keeps_owner
after update or delete on public.household_members
deferrable initially deferred
for each row execute function private.check_household_has_owner();

create trigger household_goes_with_last_member
after delete on public.household_members
for each row execute function private.delete_household_without_members();

create trigger activate_on_insert_confirmed
after insert on auth.users
for each row
when (new.email_confirmed_at is not null)
execute function private.activate_confirmed_user();

create trigger activate_on_email_confirmed
after update of email_confirmed_at on auth.users
for each row
when (old.email_confirmed_at is null and new.email_confirmed_at is not null)
execute function private.activate_confirmed_user();
