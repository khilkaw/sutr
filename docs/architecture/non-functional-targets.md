# Non-functional targets (MVP)

Status: Phase 1 draft for agreement. From delivery plan 1.5, with how each target is measured and what enforces it.
Targets apply to production unless noted; staging is used for load tests.

| Area | MVP target | How measured | Enforced by |
|---|---|---|---|
| Public page LCP | under 2.5 s at p75 on 4G, mid-range Android | Vercel Speed Insights (field data); Lighthouse CI in PRs with "Moto G Power, slow 4G" profile | Lighthouse CI budget fails the PR above 2.5 s lab LCP on home, category, product and supplier pages |
| Public page JS | under 200 KB gzipped first-load JS per public route | Next.js build output | CI bundle-size check |
| API latency (reads) | p95 under 300 ms | Sentry performance traces and Vercel function metrics, per route | Alert when a route's p95 is above target for 30 minutes |
| API latency (writes) | p95 under 600 ms | same | same |
| Search latency | p95 under 400 ms with 50,000 products | k6 load test on staging with a 50,000-product synthetic catalogue (Sprint 4), `EXPLAIN ANALYZE` on top queries | Sprint 4 exit check; repeated before pilot and before launch |
| Cold start | NestJS bootstrap under 1 s; p95 including cold starts still within the latency targets | Vercel function logs | Measured in Phase 2; lazy-load heavy modules if exceeded |
| Notification delivery | in-app within 10 s of the triggering commit (p95); email and SMS handed to provider within 2 minutes | queue message age, delivery timestamps | Alert when any queue's oldest message is over 5 minutes |
| Availability | 99.5% monthly in pilot; 99.9% after commercial launch | external uptime check on `/health/ready` and the home page every minute (Better Stack or similar) | Status page and on-call from Phase 6 |
| Recovery (pilot) | RPO 24 hours (daily backups); RTO 4 hours | restore drill into a scratch Supabase project | Phase 6 exit criterion: restore drill passed |
| Recovery (from public launch) | RPO about 2 minutes (PITR add-on); RTO 4 hours | PITR restore drill | Phase 8 launch checklist |
| Accessibility | WCAG 2.2 AA on core flows (sign-in, onboarding, search, product, RFQ create, quote, compare, chat) | axe in Playwright e2e; manual keyboard and screen-reader pass (TalkBack on Android) | axe violations fail CI; manual pass before pilot |
| Security | no critical or high findings open at pilot; OWASP ASVS L2 controls | internal review week 18; external pentest weeks 18 to 20 | Phase 5 gate |
| Tenant isolation | zero cross-org reads or writes | permission tests per endpoint; RLS tests per table; pentest | CI; Phase 5 gate |
| Data residency | Postgres, Storage and Auth data in Mumbai | Supabase project region; vendor inventory | ADR 014; Phase 5 data inventory |
| Browser support | last 2 versions of Chrome, Edge, Safari, Firefox; Chrome on Android 10+ | Playwright projects (Chromium, WebKit, Firefox) | CI |
| Scale assumption (pilot) | 50 supplier orgs, 200 buyer users, 5,000 products, 1,000 RFQs a month, 50 concurrent users | | Load test at 10x these numbers before public launch |

Error budget: at 99.5%, about 3.6 hours a month. If the budget is spent, feature work pauses for reliability work
(delivery plan 9.2).
