# Instructions for coding agents (and humans)

Sutr is a B2B industrial marketplace for Pune suppliers and buyers. Read before changing anything:

- Product scope: `/mnt/project-files/knowledge/industrial_b2b_marketplace_business_plan.md` (outside the repo) and the
  delivery plan. The MVP scope is authoritative: do not build future features early.
- Architecture decisions: `docs/decisions/` (ADRs 001 to 015). Change a decision only with a new ADR.
- Data model, RLS, state machines, endpoint inventory: `docs/architecture/` and `docs/api/`.

## Rules (business plan, section 0)

1. TypeScript everywhere. Keep business rules, permissions, validation and data access on the server; never trust the client.
2. Prefer simple, maintainable code. No microservices, no duplicate abstractions "to look enterprise-ready".
3. Build accessible, responsive UI with loading, empty, error and success states.
4. Never create fake verification, reviews, prices, inventory or transactions in production. Label seed data "Sample data".
5. Add tests for business rules, permissions, RFQ and quotation workflows. Every endpoint gets a permission test.
6. Update the docs when an implementation materially differs from them.
7. Do not invent requirements. Ask when a decision touches security, payments, legal compliance, data ownership or core workflows.
8. Keep `main` deployable.

## How this repo works

- **Database:** SQL migrations in `supabase/migrations` are the source of truth (ADR 003). Never run `prisma migrate` or
  `prisma db push`. To change the schema: `pnpm exec supabase migration new <name>`, write SQL, `pnpm db:reset`, update
  `packages/database/prisma/schema.prisma` to match, `pnpm db:drift`. Never edit a migration that has been merged.
- **RLS:** every table in the `app` schema has RLS forced. New tables need policies and pgTAP tests in
  `supabase/tests/database`. User requests must use `runAsUser` from `@sutr/database`; the root Prisma client bypasses
  RLS and is only for jobs and audited admin work (ADR 004).
- **Access control:** every controller route declares exactly one of `@Public()`, `@Internal()`, `@SignedIn()` or
  `@RequirePermission('...')`. Permission strings live in `packages/permissions` (ADR 008). Org and user ids come from
  the verified token, never from the request body.
- **Contracts:** request and response schemas are Zod schemas in `packages/contracts`, validated with `ZodValidationPipe` (ADR 009).
- **Money:** bigint paise, quantities as decimal strings; use `@sutr/utils` (ADR 011).
- **Jobs:** enqueue with `app.enqueue(queue, payload)` inside the same transaction as the business write; payloads
  need an `event_key`; handlers must be idempotent (ADR 005).
- **API modules:** `apps/api/src/modules/<name>/` and import other modules only through their `index.ts` (ADR 001).
- **Logs:** never log tokens, OTPs, phone numbers, emails or document contents.

## Feature workflow

Inspect conventions, write a short plan in the PR, then: migration + RLS + tests, contract, API with guard and policy,
UI, tests, `pnpm lint && pnpm typecheck && pnpm test && pnpm build && pnpm test:db`. Summarise changed files,
decisions, tests and risks in the PR.

## Design work (Impeccable)

The Impeccable design skill is installed for Claude Code in `.claude/skills/impeccable/`, with its design-check hooks in
`.claude/settings.json`. Use `/impeccable` for UI design, critique and polish. Product context lives in `PRODUCT.md`
(once written) and the visual system in `DESIGN.md`. Upgrade with `npx impeccable update`; don't hand-edit the skill files.
