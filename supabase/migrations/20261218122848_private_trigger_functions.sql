-- Trigger functions move to `private`, so `public` holds only what clients may use (#27).
-- `set schema` keeps each function's definer rights, search_path and grants, and its triggers.
alter function public.activate_confirmed_user() set schema private;
alter function public.check_household_has_owner() set schema private;
alter function public.delete_household_without_members() set schema private;
