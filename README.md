# Sutr: Business, Connected

B2B industrial marketplace for Pune suppliers and buyers: discovery, RFQs, quotations, comparison and procurement.

This repository currently holds the **Phase 1 architecture package** (delivery plan, "Phase 1: Architecture and tech
decisions"). Application code starts in Phase 2.

## Phase 1 deliverables

| Deliverable (plan 1.x / exit criteria) | Where |
|---|---|
| ADRs 001 to 015 | [`docs/decisions/`](docs/decisions/README.md) |
| Deployables and module boundaries | [`docs/architecture/overview.md`](docs/architecture/overview.md) |
| ER diagram, index plan, retention policy | [`docs/architecture/data-model.md`](docs/architecture/data-model.md) |
| Prisma schema draft | [`packages/database/prisma/schema.prisma`](packages/database/prisma/schema.prisma) |
| RLS policy list and database roles | [`docs/architecture/rls-policies.md`](docs/architecture/rls-policies.md) |
| RFQ and quotation state machines | [`docs/architecture/state-machines.md`](docs/architecture/state-machines.md) |
| API endpoint inventory with permissions | [`docs/api/endpoint-inventory.md`](docs/api/endpoint-inventory.md) |
| Non-functional targets | [`docs/architecture/non-functional-targets.md`](docs/architecture/non-functional-targets.md) |
| STRIDE threat model | [`docs/architecture/threat-model.md`](docs/architecture/threat-model.md) |
| Review checklist and open questions | [`docs/architecture/phase-1-review.md`](docs/architecture/phase-1-review.md) |

## Stack (confirmed 2026-12-05)

Next.js web app and NestJS API on Vercel (functions in Mumbai, `bom1`); Supabase in Mumbai for Postgres with RLS, Auth
(phone and email OTP), Storage, Realtime, Queues, pg_cron and Edge Functions; Firebase only for push; Railway only if a
long-running worker is needed. SQL migrations run through the Supabase CLI; Prisma is used only for queries.
