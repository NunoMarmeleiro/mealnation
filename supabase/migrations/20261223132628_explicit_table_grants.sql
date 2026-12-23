ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" REVOKE ALL ON TABLES FROM "anon";

ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" REVOKE ALL ON TABLES FROM "authenticated";

REVOKE ALL ON TABLE "public"."household_members" FROM "anon";

REVOKE ALL ON TABLE "public"."households" FROM "anon";

REVOKE ALL ON TABLE "public"."profiles" FROM "anon";

REVOKE ALL ON TABLE "public"."household_members" FROM "authenticated";

GRANT SELECT ON TABLE "public"."household_members" TO "authenticated";

REVOKE ALL ON TABLE "public"."households" FROM "authenticated";

GRANT SELECT ON TABLE "public"."households" TO "authenticated";

REVOKE ALL ON TABLE "public"."profiles" FROM "authenticated";

REVOKE ALL ("name") ON TABLE "public"."profiles" FROM "authenticated";

GRANT UPDATE ("name") ON TABLE "public"."profiles" TO "authenticated";

GRANT SELECT ON TABLE "public"."profiles" TO "authenticated";
