-- Guards ADR-0017: a table in `public` grants nothing until its schema file says so, and `anon` never
-- gets access. A read without a user token then fails instead of returning no rows.
begin;
select plan(3);

select is(
  array(
    select c.relname::text
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind in ('r', 'p', 'v', 'm', 'f')
      and (has_table_privilege('anon', c.oid,
             'select, insert, update, delete, truncate, references, trigger, maintain')
           or has_any_column_privilege('anon', c.oid, 'select, insert, update, references'))
    order by 1
  ),
  array[]::text[],
  'anon has no privilege on any public table or view'
);

create table public.new_table (id int);
create view public.new_view as select 1 as id;

select is(
  array(
    select r.name || ' on ' || t.name
    from unnest(array['anon', 'authenticated']) r (name)
    cross join unnest(array['new_table', 'new_view']) t (name)
    where has_table_privilege(r.name, 'public.' || t.name,
      'select, insert, update, delete, truncate, references, trigger')
    order by 1
  ),
  array[]::text[],
  'a new public table or view is granted to no client role'
);

-- RLS does not apply to truncate, so no client role may hold it.
select is(
  array(
    select c.relname::text
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind in ('r', 'p')
      and has_table_privilege('authenticated', c.oid, 'truncate, references, trigger')
    order by 1
  ),
  array[]::text[],
  'signed-in users may at most read and write rows'
);

select * from finish();
rollback;
