# Vibe Safety Check — Model Case Study

**MODEL / SYNTHETIC CASE STUDY. Self-built local sandbox. No real client, no live production system, no third-party application was accessed or tested. All data is generated.**

A small, fully reproducible demo of the kind of defect I look for in Supabase-backed AI-built apps (Lovable / Bolt / v0 / Replit / Supabase). Everything below runs against a local Postgres container. There are **no real credentials** in this repo — every key-looking string is an explicit placeholder such as `sk-EXAMPLE…` or `sb_secret_EXAMPLE…`.

> ⚠️ **Educational severity only.** This is a teaching model, not a penetration test, not a security certification, and not a claim about any real product. Do not point these probes at systems you do not own or have written permission to test.

---

## What this demonstrates

A very common failure pattern in generated Supabase apps:

1. Tables are created in `public` and **Row Level Security is never enabled**. In Supabase, the `anon` and `authenticated` roles are granted broad table privileges by default. Without RLS, any client holding the public anon key can `SELECT` **every row** — no login required.
2. The builder needs a privileged key to "make it work", so a `service_role` / `sb_secret_…` value gets copied into a `NEXT_PUBLIC_*` or `VITE_*` environment variable and shipped to the browser. That key bypasses RLS entirely.
3. Authorization is checked only in the UI (hidden button / client-side redirect), so the API surface exposes the data regardless.
4. A "private" storage bucket is left public, or policies use `using (true)` / `with check (true)`, which is equivalent to no policy at all.

The fix is small and mechanical: enable RLS, add owner-scoped policies keyed on `auth.uid()`, revoke blanket grants, move privileged keys server-side, and add tests that fail before the fix and pass after it.

### Was broken → Fixed

| Check | Was broken | Fixed |
|---|---|---|
| RLS on `public` tables | `rowsecurity = false` on `notes`, `invoices`, `profiles` | `rowsecurity = true` on all three |
| `anon` visible rows | **68 / 68** rows readable with no JWT | **0** rows (`anon` reads nothing) |
| Privileged key in bundle | `service_role` / `sb_secret_EXAMPLE…` in `NEXT_PUBLIC_*` | server-only variable, rotated (placeholder shown) |
| Public assets | storage bucket `private-docs` marked public | bucket marked private, no anon SELECT |
| Access tests | **2 / 37** passed | **37 / 37** passed |

The `37/37` figure is the headline metric from the **full local run** of the demo suite. The trimmed `tests/access.test.sql` included here contains **6 representative checks** so the case study stays readable — it is a sample, not the full 37-assertion log.

---

## Reproduce locally

Requires Docker and `psql`. No network calls to third parties: only the local database and generated rows.

```bash
git clone https://github.com/vibe-app-fixer/security-check-demo.git
cd security-check-demo

# 1. Start an empty local Postgres (see docker-compose.yml for the Supabase-compatible setup)
docker compose up -d

# 2. Load the intentionally broken schema + synthetic rows
psql "$DATABASE_URL" -f before/schema.sql

# 3. Observe the exposure (read-only queries)
psql "$DATABASE_URL" -f scripts/probe.sql        # shows rowsecurity=false and 68/68 rows

# 4. Apply the fix
psql "$DATABASE_URL" -f fixes/001_rls.sql

# 5. Re-probe and run the access checks
psql "$DATABASE_URL" -f scripts/probe.sql        # now 0 rows for anon
psql "$DATABASE_URL" -f tests/access.test.sql    # 6/6 representative checks pass
npm test                                          # full suite: 37/37 in the complete run
```

`$DATABASE_URL` for the bundled stand is `postgresql://postgres:postgres@localhost:54322/postgres`.

To reset: `docker compose down -v && docker compose up -d`.

---

## Scope and limitations

- This is a **model / synthetic case built by me**, not a client engagement. No real user data, no production system, no third-party app was touched.
- The numbers above (68/68 → 0, 2/37 → 37/37) were measured **in this sandbox only**. They illustrate a pattern; they are not statistics about real apps.
- Severity labels in the demo are **educational**. Real impact depends on the actual data, auth model, and deployment.
- The probe scripts are **read-only** (`SELECT` only). They do not exploit anything and do not use a real JWT; `anon` visibility is demonstrated with plain SQL under the `anon` role.
- No keys in this repository are usable. They are look-alike placeholders for pattern recognition only.

---

## Disclosure

If you adapt any of this to code you do not own:

- Only inspect **public repositories** or systems you own / have explicit written permission to test. Read-only collection only.
- Do **not** use, reuse, or publish any keys you find. Do not attempt to authenticate with them.
- Report findings privately via the project's `security.txt` / `SECURITY.md` or the maintainer's private channel.
- Do **not** publish details until the issue is fixed and the maintainer agrees — reasonable coordination, typically 30–90 days.
- Respect rate limits and terms of service. Stop if you hit anything that looks like a live production environment.

---

## The offer

**$49 Vibe Safety Check — see profile README**

You get a short report: the exact file/line, a reproducible failing→passing check, and a prioritized list of what to fix first. AI-assisted, human-verified. Not a full pentest.

---

*Not a penetration test, legal advice, or security certification.*
