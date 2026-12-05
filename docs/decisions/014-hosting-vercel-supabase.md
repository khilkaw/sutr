# ADR 014: Vercel Pro (bom1) + Supabase Pro (Mumbai); Firebase for push only

- Status: Accepted (founder, 2026-12-05, PR 1)
- Date: 2026-12-05
- Deciders: Akhil Kawle (founder), engineering lead (to be named)
- Plan reference: delivery plan 1.3 (ADR 014), 6.1, running costs; confirmed by the founder on 2026-12-05

## Context

Infrastructure cost must stay low until suppliers pay (about May 2028). The team already runs Supabase and Vercel for
another product. Data should stay in India for DPDP comfort and latency to Pune users.

## Decision

- **Vercel Pro**, two projects from the monorepo, functions pinned to `bom1` (Mumbai), Fluid compute on:
  - `sutr-web`: `apps/web` (Next.js). Public pages are server-rendered and cached at the edge with tag revalidation.
  - `sutr-api`: `apps/api` (NestJS on Vercel Functions). Reached through the web project's `/api/v1` rewrite.
  - Vercel Cron as the backstop job trigger (ADR 005); Vercel Firewall for rate limits and bot rules.
- **Supabase Pro**, region `ap-south-1` (Mumbai): Postgres, Auth, Storage, Realtime, Queues, pg_cron, Edge Functions,
  Vault. Separate projects for staging and production; Supabase branching for PR previews.
- **Firebase Cloud Messaging** for web and (later) mobile push only. No other Firebase product.
- **Railway** (about US$5 to 10 a month) only when a job outgrows function limits: ClamAV scanning, catalogue imports,
  heavy image work. Same NestJS code, `apps/worker`.
- **Not used:** AWS, Oracle Cloud, Redis.
- **Email:** Resend. **SMS:** DLT-registered Indian provider (Phase 0). **Errors:** Sentry. **Analytics:** ADR 015.
- **Exit plan to AWS** (documented, not built): Postgres dump and restore to RDS Mumbai; Storage objects to S3 with the
  same keys; Supabase Auth users exported (phone/email, no passwords); NestJS already runs as a plain Node app;
  pgmq consumers move to a long-lived worker. Triggers: compliance need, sustained spend above the AWS equivalent,
  or limits we cannot work around.

## Consequences

- Expected pilot running cost: Vercel Pro (US$20 per seat) + Supabase Pro (US$25 plus compute) + SMS and email usage.
  See the plan's running-cost table.
- Vercel function limits apply: 4.5 MB request body (handled by ADR 012), max duration (handled by batching in
  ADR 005). Cold starts are reduced by Fluid compute; NestJS bootstrap time must be measured in Phase 2 and kept under
  about 1 s.
- Some vendor logs and backups (Vercel, Sentry, PostHog, Resend) may be stored outside India; recorded in the Phase 5
  data inventory.

## Alternatives considered

- AWS Mumbai with ECS/RDS (the plan's earlier default): more control, several times the cost and ops work.
- Oracle Cloud free ARM VM with Coolify: cheapest, but the team would run its own servers and backups.

## Revisit when

Monthly infra spend passes about US$300, a compliance requirement needs it, or a Vercel or Supabase limit blocks a feature.
