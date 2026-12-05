# ADR 002: pnpm workspaces + Turborepo monorepo

- Status: Accepted (founder, 2026-12-05, PR 1)
- Date: 2026-12-05
- Deciders: Akhil Kawle (founder), engineering lead (to be named)
- Plan reference: delivery plan 2.1; business plan 7.4

## Context

Web, API, worker and shared packages (contracts, permissions, UI, database client) change together. Coding agents work
best when the whole system is in one repository with shared types.

## Decision

- One private GitHub repository, `khilkaw/sutr`, with pnpm workspaces and Turborepo.
- Layout:

```text
apps/
  web/            Next.js (App Router): public, buyer, supplier, /admin
  api/            NestJS modular monolith
  worker/         optional NestJS standalone for long jobs (Railway, only if needed)
packages/
  contracts/      Zod schemas and inferred types (ADR 009)
  permissions/    permission strings and role map (ADR 008)
  database/       Prisma schema, generated client, seed and taxonomy files
  ui/             shared React components (shadcn/ui based)
  config/         eslint, tsconfig, prettier presets
  utils/          safe shared utilities (money, units, dates)
supabase/
  migrations/     SQL migrations (ADR 003)
  functions/      Edge Functions (Send SMS hook if not handled by the API)
  config.toml
docs/             product, architecture, api, decisions, operations
.github/workflows/
```

- Node 22 LTS pinned in `.nvmrc` and `packageManager`. TypeScript strict everywhere.
- Turborepo remote cache through Vercel (free with the Vercel team) so CI runs only affected packages.

## Consequences

- One PR can change a contract, the API and the form that uses it, and CI checks all three.
- Vercel builds two projects (web and api) from the same repo with root directories `apps/web` and `apps/api` and
  the "ignored build step" set to Turborepo's affected check, so a docs change deploys nothing.

## Alternatives considered

- Nx: more powerful, more configuration; Turborepo is enough and is native on Vercel.
- Separate repositories: contract drift and harder agent work.

## Revisit when

CI time on a typical PR exceeds 10 minutes even with remote caching.
