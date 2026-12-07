-- tests/access.test.sql
-- Lightweight pgTAP-style assertions using plain PL/pgSQL ASSERT.
-- 6 representative checks from the full 37-check local suite.
-- Run AFTER fixes/001_rls.sql. Exits with an error if any check fails.

\echo 'Running 6 representative access checks (expect 6/6)...'

do $$
declare
  v_count int;
begin
  -- 1. RLS is enabled on all three public tables.
  select count(*) into v_count
  from pg_tables
  where schemaname = 'public'
    and tablename in ('notes', 'invoices', 'profiles')
    and rowsecurity = true;
  assert v_count = 3, 'check 1/6 FAILED: expected RLS on 3 tables, got ' || v_count;
  raise notice 'check 1/6 OK: RLS enabled on notes, invoices, profiles';

  -- Helper pattern for the next checks: "set role anon" simulates an
  -- unauthenticated client holding only the public anon key (no JWT).
  execute 'set role anon';

  -- 2. anon cannot read notes.
  select count(*) into v_count from public.notes;
  assert v_count = 0, 'check 2/6 FAILED: anon sees ' || v_count || ' notes';
  raise notice 'check 2/6 OK: anon reads 0 notes';

  -- 3. anon cannot read invoices.
  select count(*) into v_count from public.invoices;
  assert v_count = 0, 'check 3/6 FAILED: anon sees ' || v_count || ' invoices';
  raise notice 'check 3/6 OK: anon reads 0 invoices';

  -- 4. anon cannot read profiles.
  select count(*) into v_count from public.profiles;
  assert v_count = 0, 'check 4/6 FAILED: anon sees ' || v_count || ' profiles';
  raise notice 'check 4/6 OK: anon reads 0 profiles';

  execute 'reset role';

  -- 5. No policy is granted to the anon role.
  select count(*) into v_count
  from pg_policies
  where schemaname = 'public'
    and 'anon' = any(roles);
  assert v_count = 0, 'check 5/6 FAILED: ' || v_count || ' policies grant to anon';
  raise notice 'check 5/6 OK: no anon policies';

  -- 6. The demo storage bucket is private.
  select count(*) into v_count
  from storage.buckets
  where id = 'private-docs' and public = false;
  assert v_count = 1, 'check 6/6 FAILED: private-docs bucket is not private';
  raise notice 'check 6/6 OK: storage bucket private-docs is private';

  raise notice 'ALL 6/6 CHECKS PASSED';
end
$$;
