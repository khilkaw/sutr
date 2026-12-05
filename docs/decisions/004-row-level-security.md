# ADR 004: Row-Level Security on every org-owned table, applied to API queries

- Status: Accepted (founder, 2026-12-05, PR 1)
- Date: 2026-12-05
- Deciders: Akhil Kawle (founder), engineering lead (to be named)
- Plan reference: delivery plan 1.3 (ADR 004), 1.4, 5.1, 5.2; business plan 5.1, 7.5, Scenario F

## Context

Cross-tenant leaks are the most damaging bug a B2B marketplace can ship: one supplier seeing a competitor's quotation,
or an RFQ drawing reaching a non-recipient. Application guards (ADR 008) are the first line of defence. A single missed
`where orgId = ...` would leak data, so the database must refuse it as well.

## Decision

1. RLS is enabled (and forced) on every table in the `app` schema, including reference tables (which get read-only
   policies). A migration test fails if any table in `app` lacks RLS.
2. Database roles:
   - `authenticated` (Supabase role, our "app_user"): every API request that acts for a user runs as this role.
     RLS applies.
   - `service_role` (our "app_admin"): bypasses RLS. Used only by (a) job handlers that must act across orgs, such as
     RFQ distribution and search refresh, and (b) platform-admin endpoints, which must also write an audit event.
     Each use goes through one `AdminDb` provider so usages are greppable and reviewed.
   - `postgres` / Supabase CLI ("migrator"): migrations only. Never used by the running app.
   - `anon`: no grants on `app`. Public pages read through API endpoints that run as `service_role` against
     visibility-filtered queries, or as `authenticated` for signed-in users. (See "Public reads" below.)
3. **Request context.** Each API request that touches org data runs in one interactive Prisma transaction that first
   executes:

   ```sql
   select set_config('role', 'authenticated', true),
          set_config('request.jwt.claims', $1, true),   -- verified JWT claims as JSON
          set_config('app.request_id', $2, true);
   ```

   `true` makes each setting local to the transaction, so a pooled connection never carries one user's identity into
   another request. Policies call `auth.uid()` and our helper functions, which read the same claims. One round trip
   is added per request.
4. **Helper functions** (SQL, `security definer`, `stable`, `search_path` pinned, owned by a non-login role):
   - `app.current_user_id()`: `auth.uid()`.
   - `app.active_org_id()`: the `active_org_id` claim added by the custom access token hook (ADR 007).
   - `app.is_member(org uuid)`: true if the caller has an active membership in that org. It checks the table, not the
     claim, so removing a member takes effect on the next query, not at token expiry.
   - `app.has_org_role(org uuid, roles app.org_role[])`.
   - `app.is_rfq_recipient(rfq uuid)`: the caller's active org is a recipient of the RFQ.
   - `app.is_conversation_participant(conv uuid)`.
   - `app.is_platform_admin()`.
   The full policy list per table is in `docs/architecture/rls-policies.md`.
5. **Denormalized owner columns.** Child tables carry `buyer_org_id` / `supplier_org_id` / `org_id` so most policies are
   a column comparison plus `app.is_member()`, with no joins. Triggers keep them consistent with the parent row.
6. **Policies scope to the active org,** not every org the user belongs to: `org_id = app.active_org_id() and
   app.is_member(org_id)`. A user who belongs to two orgs sees only one at a time, which matches the UI and keeps a
   wrong-context write impossible.
7. **Public reads.** Published products, approved supplier profiles and categories are public. They are served from
   `product_search_documents` and dedicated public views (`app.public_supplier_profiles`, `app.public_products`)
   that select only public columns. Private columns (GSTIN documents, phone numbers not marked public, drafts) are not
   in these views at all.

## Consequences

- A missing `where` clause in the API returns zero rows instead of another org's rows. Permission tests (Scenario F)
  run against the API and also directly against the database as `authenticated` with forged claims.
- Every query that touches org data must run inside the request transaction. A NestJS interceptor opens it and a
  request-scoped `Db` provider exposes it; using the root Prisma client in a module is a lint error.
- Policies cost CPU. Helper functions are `stable` and indexed (`organization_members(user_id, status)`), and policies
  wrap them as `(select app.active_org_id())` so Postgres evaluates them once per statement, per Supabase guidance.
- Long-running transactions must be avoided: no external HTTP calls inside the request transaction. Outbound work goes
  through the outbox (ADR 005).

## Alternatives considered

- Application-only scoping (Prisma middleware adding `where orgId`): one layer only, and middleware is easy to bypass.
- Schema-per-tenant: thousands of suppliers make this unmanageable; cross-org flows (RFQs) span tenants by design.

## Revisit when

Policy overhead shows up in p95 latency (target in `docs/architecture/non-functional-targets.md`), or a read-heavy path
needs a replica without RLS.
