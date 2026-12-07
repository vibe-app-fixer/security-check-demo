-- scripts/probe.sql
-- READ-ONLY exposure probe. Synthetic sandbox only.
-- Run against the broken schema to see what the public anon role can see.
-- No JWT, no exploits, no writes — just SELECTs.

\echo '=== 1. Tables with RLS disabled ==='
select schemaname, tablename, rowsecurity
from pg_tables
where schemaname = 'public'
order by tablename;

\echo ''
\echo '=== 2. Policies currently defined (empty in the broken state) ==='
select schemaname, tablename, policyname, permissive, roles, cmd, qual
from pg_policies
where schemaname = 'public'
order by tablename, policyname;

\echo ''
\echo '=== 3. Row counts visible to the public anon role (no JWT) ==='
-- "set role" simulates an unauthenticated Supabase client using only the
-- public anon key. It does not forge or use any real token.
set role anon;

select 'notes' as relation, count(*) as visible_rows from public.notes
union all
select 'invoices', count(*) from public.invoices
union all
select 'profiles', count(*) from public.profiles
union all
select 'TOTAL', count(*) from (
  select 1 from public.notes
  union all select 1 from public.invoices
  union all select 1 from public.profiles
) as all_rows;

reset role;

\echo ''
\echo '=== 4. Sample of what anon can read from invoices ==='
set role anon;
select id, user_id, amount_cents, currency, status
from public.invoices
order by created_at
limit 5;
reset role;

-- Expected BEFORE the fix: 68/68 rows visible, zero policies.
-- Expected AFTER fixes/001_rls.sql: 0 rows for anon, owner policies present.
