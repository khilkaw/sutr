# Architecture Decision Records

Every architecture choice that a new engineer or coding agent would otherwise have to guess is recorded here.
Copy `000-template.md`, take the next number, open a PR, and get one approval from the engineering lead and
the founder for anything that touches security, payments, legal compliance, data ownership or core workflows
(business plan, section 0, rule 11).

A decision is changed only by a new ADR that supersedes it. Never edit the Decision section of an accepted ADR.

| ADR | Decision | Status |
|-----|----------|--------|
| [001](001-modular-monolith.md) | Modular monolith; no microservices | Accepted |
| [002](002-pnpm-turborepo-monorepo.md) | pnpm workspaces + Turborepo monorepo | Accepted |
| [003](003-supabase-postgres-prisma-sql-migrations.md) | Supabase Postgres (Mumbai) as source of truth; Prisma as typed client; SQL migrations via Supabase CLI | Accepted |
| [004](004-row-level-security.md) | Row-Level Security on every org-owned table, applied to API queries | Accepted |
| [005](005-outbox-supabase-queues.md) | Transactional outbox through Supabase Queues (pgmq) | Accepted |
| [006](006-denormalized-search-document.md) | One denormalized search document per product in Postgres | Accepted |
| [007](007-supabase-auth-otp.md) | Supabase Auth with phone and email OTP; our own org and role tables | Accepted |
| [008](008-rbac-permissions.md) | RBAC permission strings plus ownership policies | Accepted |
| [009](009-zod-contracts.md) | Zod contracts shared by API and web; OpenAPI generated | Accepted |
| [010](010-supabase-realtime.md) | Supabase Realtime private channels for live updates | Accepted |
| [011](011-money-time-units.md) | Money in integer paise; UTC timestamps; explicit, normalized units | Accepted |
| [012](012-files-supabase-storage.md) | Private Supabase Storage, signed URLs, quarantine and malware scan | Accepted |
| [013](013-ids-and-document-numbers.md) | UUIDv7 primary keys; human document numbers for display | Accepted |
| [014](014-hosting-vercel-supabase.md) | Vercel Pro (bom1) + Supabase Pro (Mumbai); Firebase for push only | Accepted |
| [015](015-analytics-posthog.md) | PostHog for product analytics | Accepted |

All fifteen were accepted by the founder when PR 1 merged on 2026-12-05.
