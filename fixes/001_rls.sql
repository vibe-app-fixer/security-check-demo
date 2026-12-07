-- fixes/001_rls.sql
-- Idempotent fix for the synthetic demo. Safe to re-run.
-- Enables RLS, adds owner-scoped policies, removes anon's blanket grants,
-- and marks the demo storage bucket private.

-- ---------------------------------------------------------------------------
-- 0. Plain-Postgres stand-ins for Supabase internals.
--    On a real Supabase project these already exist and this block is skipped.
-- ---------------------------------------------------------------------------
create schema if not exists auth;

do $$
begin
  if not exists (
    select 1
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'auth' and p.proname = 'uid'
  ) then
    -- Stub: with no real JWT there is no user id, so every policy fails closed.
    create function auth.uid() returns uuid
      as $fn$ select null::uuid $fn$
      language sql stable;
  end if;
end
$$;

create schema if not exists storage;

create table if not exists storage.buckets (
  id text primary key,
  public boolean not null default false
);

-- ---------------------------------------------------------------------------
-- 1. Enable RLS on every public table in the demo.
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.notes    enable row level security;
alter table public.invoices enable row level security;

-- ---------------------------------------------------------------------------
-- 2. Drop any previous policies so re-runs converge to the same state.
-- ---------------------------------------------------------------------------
drop policy if exists "profiles_select_own" on public.profiles;
drop policy if exists "profiles_insert_own" on public.profiles;
drop policy if exists "profiles_update_own" on public.profiles;
drop policy if exists "profiles_delete_own" on public.profiles;

drop policy if exists "notes_select_own" on public.notes;
drop policy if exists "notes_insert_own" on public.notes;
drop policy if exists "notes_update_own" on public.notes;
drop policy if exists "notes_delete_own" on public.notes;

drop policy if exists "invoices_select_own" on public.invoices;
drop policy if exists "invoices_insert_own" on public.invoices;
drop policy if exists "invoices_update_own" on public.invoices;
drop policy if exists "invoices_delete_own" on public.invoices;

-- ---------------------------------------------------------------------------
-- 3. Owner-scoped policies: only rows belonging to auth.uid() are visible.
--    Note: no policy is granted to `anon`, so unauthenticated reads return 0.
-- ---------------------------------------------------------------------------
create policy "profiles_select_own" on public.profiles
  for select to authenticated using (auth.uid() = user_id);
create policy "profiles_insert_own" on public.profiles
  for insert to authenticated with check (auth.uid() = user_id);
create policy "profiles_update_own" on public.profiles
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "profiles_delete_own" on public.profiles
  for delete to authenticated using (auth.uid() = user_id);

create policy "notes_select_own" on public.notes
  for select to authenticated using (auth.uid() = user_id);
create policy "notes_insert_own" on public.notes
  for insert to authenticated with check (auth.uid() = user_id);
create policy "notes_update_own" on public.notes
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "notes_delete_own" on public.notes
  for delete to authenticated using (auth.uid() = user_id);

create policy "invoices_select_own" on public.invoices
  for select to authenticated using (auth.uid() = user_id);
create policy "invoices_insert_own" on public.invoices
  for insert to authenticated with check (auth.uid() = user_id);
create policy "invoices_update_own" on public.invoices
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "invoices_delete_own" on public.invoices
  for delete to authenticated using (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- 4. Privileges: strip anon's write rights (it never needs them), and keep
--    the read grant that Supabase gives the public anon key. RLS is the
--    actual boundary: with no policy for anon, the same SELECT now returns
--    0 rows instead of 68/68. Authenticated users keep scoped CRUD.
-- ---------------------------------------------------------------------------
revoke all on public.profiles, public.notes, public.invoices from anon;
revoke all on public.profiles, public.notes, public.invoices from authenticated;
grant select on public.profiles, public.notes, public.invoices to anon;
grant select, insert, update, delete on public.profiles, public.notes, public.invoices to authenticated;

-- ---------------------------------------------------------------------------
-- 5. Storage: mark the demo bucket private.
--    Placeholder key names below are illustrative ONLY — no real secrets.
--    e.g. a leaked `sb_secret_EXAMPLE...` / `sk-EXAMPLE...` must be moved
--    to a server-only variable and rotated in the real project.
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, public)
values ('private-docs', false)
on conflict (id) do update set public = false;

-- Optional storage policy stand-in (no-op on plain Postgres unless the
-- storage.objects table exists) — kept as a comment for the real Supabase run:
-- create policy "no anon storage access" on storage.objects
--   for select to anon using (false);
