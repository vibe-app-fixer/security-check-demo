-- before/schema.sql
-- INTENTIONALLY BROKEN STATE. Synthetic demo data only.
-- Tables are created in public WITHOUT Row Level Security, mirroring the
-- classic vibe-coded Supabase mistake. Do not use this in production.

-- Idempotency for local re-runs: drop objects if present.
drop table if exists public.notes cascade;
drop table if exists public.invoices cascade;
drop table if exists public.profiles cascade;

-- Minimal stand-ins for the Supabase roles so this works on plain Postgres.
-- On a real Supabase project these roles already exist.
do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then
    create role anon nologin;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then
    create role authenticated nologin;
  end if;
end
$$;

-- Broad default privileges, as in a freshly scaffolded Supabase public schema.
grant usage on schema public to anon, authenticated;

-- ---------------------------------------------------------------------------
-- profiles: one row per user. No RLS -> anyone can read every profile.
-- ---------------------------------------------------------------------------
create table public.profiles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique,
  display_name text,
  email text,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- notes: private user notes. No RLS -> anon can read all notes.
-- ---------------------------------------------------------------------------
create table public.notes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  title text not null,
  body text,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- invoices: payment records. No RLS -> anon can read all invoices.
-- ---------------------------------------------------------------------------
create table public.invoices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  amount_cents integer not null,
  currency text not null default 'USD',
  status text not null default 'draft',
  created_at timestamptz not null default now()
);

grant select, insert, update, delete on public.profiles, public.notes, public.invoices to anon, authenticated;

-- ---------------------------------------------------------------------------
-- Synthetic rows: 68 total across the three tables (24 + 24 + 20).
-- All user_ids are generated UUID-like constants; no real identities.
-- ---------------------------------------------------------------------------

-- Deterministic pseudo-UUIDs keep the demo reproducible.
insert into public.profiles (user_id, display_name, email)
select
  ('00000000-0000-4000-a000-' || lpad(n::text, 12, '0'))::uuid,
  'Demo User ' || n,
  'user' || n || '@example.invalid'
from generate_series(1, 24) as n;

insert into public.notes (user_id, title, body)
select
  ('00000000-0000-4000-a000-' || lpad(n::text, 12, '0'))::uuid,
  'Synthetic note ' || n,
  'This is generated filler text for the local demo, row ' || n || '.'
from generate_series(1, 24) as n;

insert into public.invoices (user_id, amount_cents, currency, status)
select
  ('00000000-0000-4000-a000-' || lpad(n::text, 12, '0'))::uuid,
  (n * 1250),
  'USD',
  case when n % 2 = 0 then 'paid' else 'draft' end
from generate_series(1, 20) as n;

-- Verify the broken state:
--   select tablename, rowsecurity from pg_tables where schemaname = 'public';
-- Expected: false for all three tables.
