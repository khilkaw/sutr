# Environments, CI/CD and setup checklist

Status: Phase 2. The repository side is done; the account-side steps below need the founder (or the engineering lead)
because they use Vercel, Supabase, GitHub, Sentry and Firebase accounts.

## Environments

| Environment | Web and API | Database | Deploys | Data |
|---|---|---|---|---|
| Local | `pnpm dev` | Supabase CLI stack (`supabase start`) | manual | `supabase/seed.sql` sample data |
| Preview (per PR) | Vercel preview deployments (Git integration), Deployment Protection on | Supabase branch (GitHub integration) | automatic on PR | seed data, ephemeral |
| Staging | Vercel custom environment `staging` | Supabase project `sutr-staging` (Mumbai) | `deploy-staging.yml` on merge to main | seed and synthetic, never real personal data |
| Production | Vercel production | Supabase project `sutr-prod` (Mumbai) | `release-production.yml`, manual with approval | real data |

## Pipelines

- **CI** (`.github/workflows/ci.yml`, every PR and push to main):
  - `checks`: Prettier, ESLint, TypeScript, Vitest, production builds (Turborepo, cached).
  - `database`: starts Supabase from zero (all migrations + seed), `db lint`, pgTAP tests, Prisma drift check,
    destructive-migration blocker, and a check that merged migrations are never edited.
  - `security`: gitleaks secret scan and `pnpm audit` (high and critical).
- **CodeQL** (`codeql.yml`): security-extended queries on every PR and weekly.
- **Preview smoke** (`preview-e2e.yml`): when Vercel reports a successful `sutr-web` deployment, Playwright smoke tests
  (desktop and mobile) and the Lighthouse budget (LCP under 2.5 s, accessibility 90+) run against it.
- **Staging** (`deploy-staging.yml`): on merge to main, `supabase db push` to staging, Vercel deploy of API then web to
  the `staging` environment, smoke tests. Skips until `SUPABASE_STAGING_PROJECT_REF` is set.
- **Production** (`release-production.yml`): manual; needs approval on the `production` GitHub environment; migrations,
  API, web, smoke tests, automatic Vercel rollback if smoke fails, tag `vYYYY.MM.DD-N`.
- **Dependabot**: weekly grouped npm and Actions updates.

Vercel auto-deploys from `main` are turned off in each `vercel.json` so that staging and production go only through
the workflows; PR previews still come from the Vercel Git integration.

## Setup checklist (account side)

### GitHub (`khilkaw/sutr`)
- [ ] Branch protection on `main`: require PR, 1 approval, status checks `Lint, types, unit tests, build`,
      `Migrations, RLS tests, schema drift`, `Secrets and dependency audit`, `CodeQL`; require linear history; squash only.
- [ ] Create environments `staging` and `production`; on `production` add the engineering lead as required reviewer.
- [ ] Label `allow-destructive-migration`.
- [ ] Secrets: `SUPABASE_ACCESS_TOKEN`, `VERCEL_TOKEN`, `VERCEL_AUTOMATION_BYPASS_SECRET`, `TURBO_TOKEN`;
      per environment `SUPABASE_DB_PASSWORD`.
- [ ] Variables: `VERCEL_ORG_ID`, `VERCEL_WEB_PROJECT_ID`, `VERCEL_API_PROJECT_ID`, `TURBO_TEAM`,
      `SUPABASE_STAGING_PROJECT_REF`, `SUPABASE_PRODUCTION_PROJECT_REF`, `STAGING_WEB_URL`, `PRODUCTION_WEB_URL`.

### Supabase (one organization, MFA required for every member)
- [ ] Projects `sutr-staging` and `sutr-prod` in **ap-south-1 (Mumbai)**, Postgres 17. Pro plan before real suppliers join.
- [ ] Turn on **JWT signing keys** (asymmetric, ES256) in each project (ADR 007).
- [ ] Auth settings (dashboard-only or via `supabase config push`): phone provider on; email OTP on; OTP expiry 300 s;
      resend interval 30 s; access token expiry 900 s; refresh token rotation on; CAPTCHA (Turnstile) on; MFA TOTP on;
      **Custom access token hook** = `app.custom_access_token_hook`; **Send SMS hook** = HTTPS
      `https://<api-domain>/api/v1/internal/auth/send-sms` (built in Sprint 1 with the DLT provider).
- [ ] Vault secrets in each project, so pg_cron can trigger jobs:
      `select vault.create_secret('https://<api-domain>', 'jobs_api_url');`
      `select vault.create_secret('<JOBS_SECRET>', 'jobs_secret');`
- [ ] GitHub integration for **branching** (preview databases), pointed at `supabase/` in this repo.
- [ ] Network restrictions on direct database connections; SSL enforced; Security Advisor clean.

### Vercel (team with two-factor sign-in enforced)
- [ ] Project `sutr-api`: root directory `apps/api`, framework NestJS, Fluid compute on, region bom1.
- [ ] Project `sutr-web`: root directory `apps/web`, framework Next.js, region bom1.
- [ ] Custom environment `staging` in both projects; Deployment Protection on previews and staging.
- [ ] Environment variables from `apps/api/.env.example` and `apps/web/.env.example` for preview, staging and
      production. `DATABASE_URL` uses the Supavisor transaction pooler (port 6543). On `sutr-api` also set
      `CRON_SECRET` to the same value as `JOBS_SECRET`. On `sutr-web` set `API_ORIGIN` to the API project URL for
      that environment. Production variables visible to the engineering lead only.
- [ ] Domains: production web domain; API stays on its Vercel domain behind the web rewrite.

### Sentry, Firebase, others
- [ ] Sentry projects `sutr-web` and `sutr-api`; DSNs into Vercel env; `SENTRY_AUTH_TOKEN` for source maps.
- [ ] Firebase projects per environment, Cloud Messaging only (push arrives in Sprint 6).
- [ ] Uptime check on `https://<web>/healthz` and `https://<web>/api/v1/health/ready` (Phase 6).

## Exit criteria status (delivery plan, Phase 2)

| Criterion | Status |
|---|---|
| Clean clone to running local stack in under 30 minutes | Repo side done: 5 commands in the README. First image download takes most of the time. |
| PR pipeline green and under 12 minutes | See the CI run on the Phase 2 PR |
| Merge to main deploys staging automatically | Workflow ready; runs once the staging accounts and secrets above exist |
| Preview environments work for UI PRs | Ready once the Vercel projects and Supabase branching are connected |
| Health checks, structured logs and Sentry in web, API and job handlers | Done in code; Sentry reports once DSNs are set |
