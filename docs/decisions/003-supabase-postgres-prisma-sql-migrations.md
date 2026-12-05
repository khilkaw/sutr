# ADR 003: Supabase Postgres (Mumbai) as source of truth; Prisma as typed client; SQL migrations via Supabase CLI

- Status: Accepted (founder, 2026-12-05, PR 1)
- Date: 2026-12-05
- Deciders: Akhil Kawle (founder), engineering lead (to be named)
- Plan reference: delivery plan 1.3 (ADR 003), 1.4; business plan 7.5

## Context

The business plan calls for PostgreSQL and Prisma. The confirmed hosting stack is Supabase in Mumbai. Much of what the
platform relies on is SQL that Prisma Migrate cannot express: RLS policies, helper functions, pgmq queues, pg_cron
schedules, storage policies, Realtime authorization, PostGIS and tsvector columns, and triggers that freeze submitted
quotation revisions.

## Decision

- **Source of truth:** Supabase Postgres in `ap-south-1` (Mumbai). Business tables live in a dedicated `app`
  schema that the Supabase Data API does not expose.
- **Migrations:** plain SQL files in `supabase/migrations`, created with `supabase migration new`, applied locally
  with `supabase db reset` and to staging and production by CI with `supabase db push`. Supabase branching runs the
  same migrations for preview environments.
- **Typed client:** Prisma ORM 7 (`prisma-client` generator, `@prisma/adapter-pg` driver adapter) used only for
  queries. After every migration, `prisma db pull` regenerates `packages/database/prisma/schema.prisma`; CI fails if
  the committed schema differs from the introspected one. `prisma migrate` is never run.
- Columns Prisma cannot model (tsvector, geography) are `Unsupported` in the schema and used through Prisma TypedSQL
  files (`packages/database/prisma/sql/*.sql`), which stay type-checked.
- **Connections:** the API uses the Supavisor transaction pooler (port 6543) at runtime, and the Supabase CLI uses the
  direct or session connection for migrations. Prepared statements are not named (node-postgres default), which the
  transaction pooler supports.
- Required extensions (enabled in the first migration): `citext`, `pg_trgm`, `postgis`, `pgmq`, `pg_cron`,
  `pg_net`, `unaccent`.
- The draft schema in this PR is the design artifact for review. Phase 2 turns it into the first SQL migration.

## Consequences

- RLS, queues, cron and storage policies are versioned and reviewed like code.
- Engineers write SQL for DDL. Coding agents must be told (in CLAUDE.md/AGENTS.md) never to run `prisma migrate`.
- Two representations of the schema exist; the CI drift check keeps them aligned.

## Alternatives considered

- Prisma Migrate as the migration tool, with raw SQL appended: works for tables, but RLS and functions in Prisma
  migrations fight Supabase branching and `supabase db diff`.
- Drizzle ORM: closer to SQL and handles RLS well, but the business plan and team default to Prisma; can be revisited.

## Revisit when

Prisma's query performance or the introspection step become a measurable bottleneck, or Supabase stops being the host.
