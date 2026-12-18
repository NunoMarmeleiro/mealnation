SET local check_function_bodies = off;

REVOKE ALL ON FUNCTION "private"."activate_confirmed_user"() FROM "service_role";

REVOKE ALL ON FUNCTION "private"."check_household_has_owner"() FROM "service_role";

REVOKE ALL ON FUNCTION "private"."delete_household_without_members"() FROM "service_role";
