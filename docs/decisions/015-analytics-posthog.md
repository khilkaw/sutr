# ADR 015: PostHog for product analytics

- Status: Accepted (founder, 2026-12-05, PR 1)
- Date: 2026-12-05
- Deciders: Akhil Kawle (founder), engineering lead (to be named)
- Plan reference: delivery plan 1.3 (ADR 015), 7.4; business plan section 13

## Decision

- PostHog for product events, funnels and feature-flag experiments in the web app and API (server-side events for
  business facts such as `rfq_submitted`, `quotation_submitted`, `rfq_awarded`).
- Region: PostHog EU Cloud or self-hosted, decided in Phase 5 after the DPDP data inventory. Until then events carry
  no phone numbers, emails or names: only user id, org id, org capability, and event properties from the analytics
  event dictionary (Phase 0).
- Consent: product analytics follows the `analytics` consent purpose; marketing is separate.
- Operational dashboards that need exact counts (admin ops dashboard) read Postgres, not PostHog. A warehouse export
  starts in Phase 9 so reporting never loads the production database.

## Consequences

- KPIs in business plan section 13 are instrumented from Sprint 1; each event has an owner.

## Revisit when

Event volume exceeds the free tier materially, or the data inventory requires India-only storage.
