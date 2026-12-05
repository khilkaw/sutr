# Sutr: Business, Connected

B2B industrial marketplace for Pune suppliers and buyers: discovery, RFQs, quotations, comparison and procurement.

## Quick start (local)

Needs Node 22, pnpm 10 (`corepack enable`) and Docker.

```bash
git clone https://github.com/khilkaw/sutr.git && cd sutr
pnpm install
pnpm exec supabase start          # local Postgres, Auth, Storage, Realtime, Studio (first run downloads images)
pnpm db:reset                     # apply migrations + sample seed, generate the Prisma client
node scripts/write-local-env.mjs  # writes apps/api/.env and apps/web/.env.local from `supabase status`
pnpm dev                          # web on http://localhost:3000, API on http://localhost:4000/api/v1
```

Sign in with a sample phone number (`+91 98000 00001` to `+91 98000 00004`) and OTP `123456`. Run `pnpm jobs:local`
in another terminal to process background jobs. Supabase Studio is at http://localhost:54323.

| Command                                                     | What it does                                                       |
| ----------------------------------------------------------- | ------------------------------------------------------------------ |
| `pnpm dev`                                                  | Web and API with hot reload                                        |
| `pnpm lint` / `pnpm typecheck` / `pnpm test` / `pnpm build` | Checks for every workspace (Turborepo, cached)                     |
| `pnpm db:reset`                                             | Rebuild the local database from migrations and seed                |
| `pnpm test:db`                                              | pgTAP database tests (RLS, triggers, functions)                    |
| `pnpm db:lint` / `pnpm db:drift`                            | Lint SQL functions; check the Prisma schema matches the migrations |
| `pnpm jobs:local`                                           | Drain the job queues locally every 10 s                            |

## Layout

```text
apps/web          Next.js: public pages, buyer and supplier workspaces, /admin
apps/api          NestJS modular monolith, REST /api/v1
apps/worker       optional Railway worker (not built yet)
packages/         contracts (Zod), permissions, database (Prisma client), utils (money, units, GSTIN), ui, config
supabase/         config, SQL migrations, seed, pgTAP tests
docs/             decisions (ADRs), architecture, api, operations
```

## Documentation

- [CLAUDE.md](CLAUDE.md): rules for coding agents and engineers
- [CONTRIBUTING.md](CONTRIBUTING.md): branches, reviews, database changes, releases
- [Architecture decisions](docs/decisions/README.md) and [architecture overview](docs/architecture/overview.md)
- [Environments, CI/CD and setup checklist](docs/operations/environments.md)
- Phase 1 package: [data model](docs/architecture/data-model.md), [RLS](docs/architecture/rls-policies.md),
  [state machines](docs/architecture/state-machines.md), [endpoints](docs/api/endpoint-inventory.md),
  [targets](docs/architecture/non-functional-targets.md), [threat model](docs/architecture/threat-model.md)

## Stack

Next.js and NestJS on Vercel (functions in Mumbai, `bom1`); Supabase in Mumbai for Postgres with RLS, Auth (phone and
email OTP), Storage, Realtime, Queues and pg_cron; Firebase only for push; Railway only if a long-running worker is needed.
