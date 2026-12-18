-- Guards the two-schema rule: `public` holds only what clients may use, so trigger functions live
-- in `private`.
begin;
select plan(1);

select is(
  array(
    select p.proname::text
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.prorettype = 'pg_catalog.trigger'::regtype
    order by 1
  ),
  array[]::text[],
  'no trigger function is in public'
);

select * from finish();
rollback;
