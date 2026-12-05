# Phase 1 review checklist and open questions

## Exit criteria (delivery plan, Phase 1)

- [x] ADRs 001 to 015 merged and approved by the founder (PR 1, 2026-12-05); engineering lead review when hired
- [ ] ER diagram, Prisma schema draft and RLS policy list reviewed
- [ ] API endpoint inventory with permissions per endpoint reviewed
- [ ] Non-functional targets agreed

Suggested review order: overview, ADRs 003/004/005/007 (the ones with the most consequences), data model, RLS
policies, state machines, endpoint inventory, targets, threat model.

## Founder decisions (Akhil Kawle, 2026-12-05)

1. **Session cookie trade-off (ADR 007): accepted.** The access-token cookie is readable by browser JavaScript so
   Supabase Realtime works, with 15-minute tokens, strict CSP and refresh rotation as mitigations.
2. **RFQ "open" vs "sent": confirmed.** Open = submitted, waiting for first-RFQ review; sent = distributed.
3. **Competition counts: show them.** Recipient suppliers see how many suppliers received the RFQ and how many have
   quoted, to increase competition. Counts only, never names or prices (state-machines.md).
4. **Retention periods** marked "confirm" in data-model.md still go to the lawyer and CA in Phase 5.

## Plan document updates suggested

- Section 0.4 still lists "Better Auth library inside NestJS" for auth and "AWS Mumbai" for hosting. The confirmed
  stack and ADRs 007 and 014 use Supabase Auth and Vercel + Supabase; section 0.4 should say the same.
- Section 0.2 mentions "supplier density in Nashik"; the go-to-market is now Pune first.

## Choices made in this package beyond the plan text (please check)

- Business tables live in an `app` schema not exposed by the Supabase Data API (ADR 003/004).
- Org roles are not put in the JWT; only `active_org_id` and `platform_role` are, so role changes apply at once (ADR 007).
- Platform admins get no RLS bypass policies; admin endpoints use `service_role` and must audit (rls-policies.md).
- Numeric attribute facets use a separate `product_search_numbers` table because jsonb GIN cannot serve range filters (ADR 006).
- Quotation terms are stored in immutable revisions with their own items, rather than a JSON snapshot (data-model.md).
- Realtime uses Broadcast from database triggers with thin payloads, not Postgres Changes (ADR 010).
- pg_cron + pg_net is the primary job trigger and Vercel Cron the backstop (ADR 005).
- `app.uuidv7()` is defined in SQL because Supabase Postgres 17 lacks a native `uuidv7()` (ADR 013).
- Billing, payments and reputation tables are left out until Phase 8.
