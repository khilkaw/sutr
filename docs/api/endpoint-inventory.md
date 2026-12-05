# API endpoint inventory and permissions

Status: Phase 1 draft for review. All routes are under `/api/v1`, use the Zod contracts (ADR 009), and are protected by
the global permission guard (ADR 008): a route must declare `@RequirePermission(...)` or `@Public()`.
`orgId` and `userId` always come from the verified token and membership, never from the body.

Legend:

- **Permission**: string from `packages/permissions`. `public` = no sign-in; `signed-in` = any authenticated user, no
  org needed; `internal` = job or hook secret, not callable by users.
- **Policy**: ownership or state check in the module's `policies.ts`, run after loading the resource. Failing a policy
  on a resource the caller may not know exists returns 404.
- **RL**: rate limited (Vercel Firewall for IP, Postgres buckets per user/org; limits set in Sprint 1).
- **Audit**: writes an `audit_events` row in the same transaction.

## Role to permission map

Org roles apply in the caller's active org. Supplier permissions also require `organizations.is_supplier`; buyer
permissions require `is_buyer`.

| Permission | owner | admin | buyer_member | supplier_member | finance_approver |
|---|:-:|:-:|:-:|:-:|:-:|
| `org:read` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `org:update` | ✓ | ✓ | | | |
| `org:members:read` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `org:members:manage` (invite, revoke, change roles except owner) | ✓ | ✓ | | | |
| `org:ownership:transfer` | ✓ | | | | |
| `org:audit:read` | ✓ | ✓ | | | |
| `supplier:profile:write` | ✓ | ✓ | | ✓ | |
| `verification:submit` | ✓ | ✓ | | | |
| `catalogue:write` (products, media, attributes) | ✓ | ✓ | | ✓ | |
| `files:upload` (purpose checked per policy) | ✓ | ✓ | ✓ | ✓ | |
| `saved:write` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `rfq:create` / `rfq:update` / `rfq:submit` | ✓ | ✓ | ✓ | | |
| `rfq:read` (buyer side) | ✓ | ✓ | ✓ | | ✓ |
| `rfq:evaluate` (shortlist, reject quotations) | ✓ | ✓ | ✓ | | ✓ |
| `rfq:award` / `rfq:cancel` / `rfq:close` | ✓ | ✓ | ✓ | | ✓ (future: required approver) |
| `rfq:inbox:read` (supplier side) | ✓ | ✓ | | ✓ | |
| `rfq:respond` (accept, decline, ask clarification) | ✓ | ✓ | | ✓ | |
| `quotation:write` / `quotation:submit` | ✓ | ✓ | | ✓ | |
| `quotation:withdraw` | ✓ | ✓ | | | |
| `order:record` | ✓ | ✓ | ✓ | | ✓ |
| `order:read` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `conversation:read` / `conversation:write` | ✓ | ✓ | ✓ | ✓ | |
| `conversation:block` | ✓ | ✓ | | | |
| `crm:read` / `crm:write` | ✓ | ✓ | | ✓ | |
| `dashboard:buyer` | ✓ | ✓ | ✓ | | ✓ |
| `dashboard:supplier` | ✓ | ✓ | | ✓ | |

Platform roles (require TOTP MFA, `aal2`):

| Permission | super_admin | ops_admin |
|---|:-:|:-:|
| `admin:orgs:read`, `admin:users:read` | ✓ | ✓ |
| `admin:orgs:suspend`, `admin:users:suspend` | ✓ | ✓ |
| `admin:verification:decide` | ✓ | ✓ |
| `admin:products:moderate` | ✓ | ✓ |
| `admin:rfqs:review` (first-RFQ review, abuse) | ✓ | ✓ |
| `admin:reports:handle` (includes reading reported conversations) | ✓ | ✓ |
| `admin:taxonomy:write` | ✓ | |
| `admin:flags:write`, `admin:platform-admins:manage` | ✓ | |
| `admin:jobs:read` / `admin:jobs:requeue` | ✓ | ✓ / ✓ |
| `admin:audit:read` | ✓ | ✓ |

## Endpoints

### Health and docs

| Method | Path | Permission | Notes |
|---|---|---|---|
| GET | `/health/live` | public | process up |
| GET | `/health/ready` | public | database, Auth, Storage reachable; no details in body |
| GET | `/docs` | `admin:audit:read` in production; public in preview | OpenAPI UI |

### Auth hooks and internal jobs

| Method | Path | Permission | Notes |
|---|---|---|---|
| POST | `/internal/auth/send-sms` | internal (Supabase hook signature) | sends OTP via DLT provider; never logs the OTP |
| POST | `/internal/jobs/:queue/run` | internal (shared secret from Vault, constant-time compare) | processes a batch (ADR 005); idempotent |
| POST | `/internal/storage/scan-result` | internal (worker secret) | only if the Railway worker does scanning |

Sign-in itself (OTP request and verify, refresh, sign-out) is Supabase Auth, called by the web app, so it is not in
this API. The custom access token hook is a Postgres function.

### Me (Identity)

| Method | Path | Permission | Policy / notes |
|---|---|---|---|
| GET | `/me` | signed-in | profile, memberships, active org, platform role |
| PATCH | `/me` | signed-in | name, designation, locale, timezone |
| POST | `/me/active-org` | signed-in | must be an active member; audit; client refreshes session |
| GET | `/me/consents` | signed-in | current state per purpose |
| POST | `/me/consents` | signed-in | append grant or withdrawal; audit |
| POST | `/me/push-devices` | signed-in | register FCM token |
| DELETE | `/me/push-devices/:id` | signed-in | own device |
| GET | `/me/notification-preferences` | signed-in | |
| PUT | `/me/notification-preferences` | signed-in | |
| POST | `/me/export` | signed-in | DPDP export request; RL; produces a download link by email |
| POST | `/me/deletion-request` | signed-in | 30-day workflow; audit |
| POST | `/me/sessions/revoke-all` | signed-in | signs out everywhere |

### Organizations

| Method | Path | Permission | Policy / notes |
|---|---|---|---|
| POST | `/organizations` | signed-in | creates org (buyer, supplier or both) and owner membership; RL; audit |
| GET | `/organizations/current` | `org:read` | |
| PATCH | `/organizations/current` | `org:update` | legal and public details; GSTIN checksum; audit |
| GET | `/organizations/current/members` | `org:members:read` | |
| PATCH | `/organizations/current/members/:memberId` | `org:members:manage` | cannot grant or remove `owner`; cannot change own roles; audit |
| DELETE | `/organizations/current/members/:memberId` | `org:members:manage` | cannot remove last owner; audit |
| POST | `/organizations/current/ownership-transfer` | `org:ownership:transfer` | target must be a member; audit |
| GET | `/organizations/current/invitations` | `org:members:manage` | |
| POST | `/organizations/current/invitations` | `org:members:manage` | by email or phone; roles cannot include owner; RL; audit |
| DELETE | `/organizations/current/invitations/:id` | `org:members:manage` | revoke; audit |
| POST | `/invitations/accept` | signed-in | token + matching verified email/phone; creates membership; audit |
| GET/POST | `/organizations/current/branches` | `org:read` / `org:update` | |
| PATCH/DELETE | `/organizations/current/branches/:id` | `org:update` | |
| GET | `/organizations/current/audit-events` | `org:audit:read` | own org only, paginated |

### Supplier profile and verification

| Method | Path | Permission | Policy / notes |
|---|---|---|---|
| GET | `/supplier/profile` | `supplier:profile:write` | own profile incl. draft fields |
| PUT | `/supplier/profile/steps/:step` | `supplier:profile:write` | onboarding wizard, save per step |
| POST | `/supplier/profile/submit` | `supplier:profile:write` | draft to submitted; audit |
| PUT | `/supplier/categories` | `supplier:profile:write` | leaf categories only |
| PUT | `/supplier/service-areas` | `supplier:profile:write` | |
| PUT | `/supplier/capabilities` | `supplier:profile:write` | |
| GET | `/verifications` | `org:read` | own cases with status, source, date, expiry |
| POST | `/verifications` | `verification:submit` | open a case of a type; one active case per type |
| POST | `/verifications/:id/documents` | `verification:submit` | attach clean files; case pending or in review |
| GET | `/suppliers/:slug` | public | approved, active suppliers only; public fields and verification explanations; contact per consent settings |
| GET | `/suppliers/:slug/products` | public | published only |

### Files

| Method | Path | Permission | Policy / notes |
|---|---|---|---|
| POST | `/files` | `files:upload` | purpose-specific permission (for example `rfq_attachment` needs `rfq:create`); MIME and size allowlist; returns signed upload URL; RL |
| POST | `/files/:id/complete` | `files:upload` | owner org; verifies object; enqueues scan |
| GET | `/files/:id` | signed-in | status (for "checking file" UI); owner org or parent policy |
| GET | `/files/:id/download` | signed-in | parent-object policy (RFQ recipient, quotation buyer/owner, conversation participant); 5-minute signed URL; admin access audited |
| DELETE | `/files/:id` | `files:upload` | owner org; only if not attached to a submitted RFQ or quotation |

### Catalogue

| Method | Path | Permission | Policy / notes |
|---|---|---|---|
| GET | `/categories` | public | tree; cached |
| GET | `/categories/:slug` | public | with attribute definitions |
| GET | `/units` | public | cached |
| GET | `/supplier/products` | `catalogue:write` | own products, all statuses |
| POST | `/supplier/products` | `catalogue:write` | draft; attributes validated against definitions; units normalized |
| GET | `/supplier/products/:id` | `catalogue:write` | own product |
| PATCH | `/supplier/products/:id` | `catalogue:write` | own; editing a published product re-enters moderation only for moderated fields (rule set in Sprint 3) |
| PUT | `/supplier/products/:id/attributes` | `catalogue:write` | |
| PUT | `/supplier/products/:id/media` | `catalogue:write` | order, alt text; clean files only |
| POST | `/supplier/products/:id/submit` | `catalogue:write` | draft to submitted; first 5 products of a new supplier always to moderation |
| POST | `/supplier/products/:id/archive` | `catalogue:write` | |
| POST | `/supplier/products/:id/confirm-price` | `catalogue:write` | sets `price_confirmed_at` |
| GET | `/products/:slug` | public | published product of a visible supplier; spec table; last-updated and price-confirmed dates |

### Search and discovery

| Method | Path | Permission | Policy / notes |
|---|---|---|---|
| GET | `/search/products` | public | q, category, attributes, location + radius, supplier type, verification, price, MOQ, availability, lead time, brand; allowlisted facets; RL; logs a search event |
| GET | `/search/suppliers` | public | directory search, same facets where relevant |
| GET | `/search/suggest` | public | autocomplete on names, SKUs, categories; RL |
| GET | `/me/recent-searches` | signed-in | own events |
| GET/POST/DELETE | `/saved-products[/:productId]` | `saved:write` | active org |
| GET/POST/DELETE | `/saved-suppliers[/:supplierOrgId]` | `saved:write` | active org |

### RFQ (buyer side)

| Method | Path | Permission | Policy / notes |
|---|---|---|---|
| GET | `/rfqs` | `rfq:read` | buyer org's RFQs; filter by status |
| POST | `/rfqs` | `rfq:create` | draft, optionally from a product; RL |
| GET | `/rfqs/:id` | `rfq:read` | buyer org only |
| PATCH | `/rfqs/:id` | `rfq:update` | draft only |
| PUT | `/rfqs/:id/items` | `rfq:update` | draft only; specs validated against category attributes |
| PUT | `/rfqs/:id/attachments` | `rfq:update` | draft only; clean files owned by buyer org |
| GET | `/rfqs/:id/supplier-suggestions` | `rfq:update` | deterministic matching (category, attributes, service area, type, verification, active listing); excludes blocked orgs |
| PUT | `/rfqs/:id/recipients` | `rfq:update` | draft only; 1 to 15; suppliers must be visible and not blocked |
| POST | `/rfqs/:id/submit` | `rfq:submit` | draft to open; RL; audit |
| POST | `/rfqs/:id/extend-deadline` | `rfq:update` | allowed states only; audit; notifies recipients |
| POST | `/rfqs/:id/start-evaluation` | `rfq:evaluate` | |
| POST | `/rfqs/:id/award` | `rfq:award` | body: quotationId, rejectOthers; audit |
| POST | `/rfqs/:id/cancel` | `rfq:cancel` | reason; audit |
| POST | `/rfqs/:id/close` | `rfq:close` | reason when no award; audit |
| POST | `/rfqs/:id/duplicate` | `rfq:create` | new draft from any RFQ of the buyer org |
| GET | `/rfqs/:id/quotations` | `rfq:read` | submitted quotations only, current revision; marks `viewed` |
| GET | `/rfqs/:id/comparison` | `rfq:read` | side-by-side with landed cost, compliance, validity, verification; highlights cheapest fully compliant |
| GET | `/rfqs/:id/clarifications` | `rfq:read` | all |
| POST | `/rfqs/:id/clarifications/:cid/answer` | `rfq:update` | answer and choose visibility |
| GET | `/rfqs/:id/history` | `rfq:read` | status events |

### RFQ (supplier side)

| Method | Path | Permission | Policy / notes |
|---|---|---|---|
| GET | `/supplier/rfqs` | `rfq:inbox:read` | RFQs where active org is a recipient; non-draft |
| GET | `/supplier/rfqs/:id` | `rfq:inbox:read` | recipient only, else 404; buyer contact only if shared; includes `recipientCount` and `quotedCount` (counts only, no names or prices); marks recipient `viewed` |
| POST | `/supplier/rfqs/:id/accept` | `rfq:respond` | |
| POST | `/supplier/rfqs/:id/decline` | `rfq:respond` | reason |
| GET | `/supplier/rfqs/:id/clarifications` | `rfq:inbox:read` | own questions plus public answered ones |
| POST | `/supplier/rfqs/:id/clarifications` | `rfq:respond` | RL |

### Quotations (supplier side)

| Method | Path | Permission | Policy / notes |
|---|---|---|---|
| POST | `/supplier/rfqs/:id/quotation` | `quotation:write` | creates draft (one per RFQ per supplier); recipient; RFQ accepting quotes |
| GET | `/supplier/quotations` | `quotation:write` | own quotations |
| GET | `/supplier/quotations/:id` | `quotation:write` | own; includes revision history |
| PUT | `/supplier/quotations/:id/draft` | `quotation:write` | edit current draft revision: lines, terms, validity, attachments; totals computed server-side |
| POST | `/supplier/quotations/:id/submit` | `quotation:submit` | freezes revision; audit |
| POST | `/supplier/quotations/:id/revise` | `quotation:write` | opens revision n+1 as draft (copy of current) |
| POST | `/supplier/quotations/:id/withdraw` | `quotation:withdraw` | audit |

### Quotations (buyer side)

| Method | Path | Permission | Policy / notes |
|---|---|---|---|
| GET | `/quotations/:id` | `rfq:read` | buyer org of the RFQ; submitted only |
| GET | `/quotations/:id/revisions` | `rfq:read` | all submitted revisions |
| POST | `/quotations/:id/shortlist` | `rfq:evaluate` | |
| POST | `/quotations/:id/reject` | `rfq:evaluate` | reason; audit |

### Orders (record-only)

| Method | Path | Permission | Policy / notes |
|---|---|---|---|
| POST | `/orders` | `order:record` | from an awarded quotation; copies awarded revision total; audit |
| GET | `/orders` | `order:read` | buyer or supplier side of active org |
| GET | `/orders/:id` | `order:read` | either party |
| PATCH | `/orders/:id` | `order:record` | status and notes; audit |

### Communication

| Method | Path | Permission | Policy / notes |
|---|---|---|---|
| GET | `/conversations` | `conversation:read` | active org is a participant |
| POST | `/conversations` | `conversation:write` | context: RFQ (buyer and a recipient), product or supplier (buyer to supplier); not if blocked; RL |
| GET | `/conversations/:id/messages` | `conversation:read` | participant; cursor pagination |
| POST | `/conversations/:id/messages` | `conversation:write` | participant, not blocked; attachments clean; RL |
| PATCH | `/conversations/:id/messages/:mid` | `conversation:write` | own message within 15 minutes |
| POST | `/conversations/:id/read` | `conversation:read` | updates own read marker |
| POST | `/conversations/:id/block` | `conversation:block` | blocks the other org; audit |
| POST | `/reports` | signed-in | target type and id; RL |

### Notifications

| Method | Path | Permission | Policy / notes |
|---|---|---|---|
| GET | `/notifications` | signed-in | own; unread count |
| POST | `/notifications/:id/read` | signed-in | own |
| POST | `/notifications/read-all` | signed-in | own |

### Dashboards and CRM

| Method | Path | Permission | Policy / notes |
|---|---|---|---|
| GET | `/dashboard/buyer` | `dashboard:buyer` | open RFQs, new quotations, awaiting action, shortlisted, recent conversations and searches |
| GET | `/dashboard/supplier` | `dashboard:supplier` | views, enquiries, new RFQs, pending quotations, follow-ups due, response rate (only with 5+ RFQs), stale prices |
| GET/POST | `/crm/contacts` | `crm:read` / `crm:write` | supplier org |
| PATCH/DELETE | `/crm/contacts/:id` | `crm:write` | |
| GET/POST | `/crm/tasks` | `crm:read` / `crm:write` | reminders through the `reminders` queue |
| PATCH/DELETE | `/crm/tasks/:id` | `crm:write` | |

### Admin (platform)

Every admin endpoint requires a platform role with `aal2`, runs through `AdminDb` (`service_role`) and writes an audit
event with actor, target, action and reason (business plan 5.11).

| Method | Path | Permission | Notes |
|---|---|---|---|
| GET | `/admin/organizations` | `admin:orgs:read` | search |
| GET | `/admin/organizations/:id` | `admin:orgs:read` | |
| POST | `/admin/organizations/:id/suspend` / `unsuspend` | `admin:orgs:suspend` | reason; hides products and supplier profile; search refresh |
| GET | `/admin/users` | `admin:users:read` | search |
| POST | `/admin/users/:id/suspend` / `unsuspend` | `admin:users:suspend` | reason; revokes sessions |
| GET | `/admin/verifications` | `admin:verification:decide` | queue |
| GET | `/admin/verifications/:id` | `admin:verification:decide` | documents via audited signed URLs |
| POST | `/admin/verifications/:id/decision` | `admin:verification:decide` | verified or rejected, source, expiry, reason |
| GET | `/admin/supplier-profiles` | `admin:verification:decide` | submitted profiles queue |
| POST | `/admin/supplier-profiles/:orgId/decision` | `admin:verification:decide` | approve or reject; sets `pilot_started_at` on first approval |
| GET | `/admin/products` | `admin:products:moderate` | moderation and duplicate queues |
| POST | `/admin/products/:id/decision` | `admin:products:moderate` | publish, reject, suspend; reason |
| GET | `/admin/rfqs` | `admin:rfqs:review` | first-RFQ review queue, zero-response RFQs |
| POST | `/admin/rfqs/:id/release` / `reject` | `admin:rfqs:review` | open to sent, or cancel as spam |
| GET | `/admin/reports` | `admin:reports:handle` | |
| GET | `/admin/reports/:id` | `admin:reports:handle` | includes reported conversation; view audited |
| POST | `/admin/reports/:id/resolve` | `admin:reports:handle` | action taken |
| GET/POST/PATCH | `/admin/categories`, `/admin/categories/:id/attributes` | `admin:taxonomy:write` | versioned; search refresh for affected products |
| GET/PUT | `/admin/feature-flags/:key` | `admin:flags:write` | |
| GET/POST/DELETE | `/admin/platform-admins` | `admin:platform-admins:manage` | |
| GET | `/admin/jobs` | `admin:jobs:read` | queue depth, oldest age, DLQ |
| POST | `/admin/jobs/:queue/dlq/:msgId/requeue` | `admin:jobs:requeue` | |
| GET | `/admin/audit-events` | `admin:audit:read` | |
| GET | `/admin/metrics` | `admin:orgs:read` | signups, pending queues, zero-response RFQs, failed jobs |

## Coverage check against acceptance scenarios

| Scenario (business plan 17) | Endpoints |
|---|---|
| A. Supplier onboarding | `POST /organizations`, `/supplier/profile/*`, `/verifications/*`, `/files/*`, `/supplier/products/*`, `/admin/products/:id/decision`, `/search/products` |
| B. Buyer discovery | `POST /organizations`, `/search/*`, `/products/:slug`, `/suppliers/:slug`, `/saved-*` |
| C. RFQ creation | `/rfqs`, `/rfqs/:id/items`, `/attachments`, `/supplier-suggestions`, `/recipients`, `/submit`; `rfq_distribution` job |
| D. Supplier quotation | `/supplier/rfqs/:id`, `/clarifications`, `/supplier/rfqs/:id/quotation`, `/supplier/quotations/:id/draft`, `/submit`, `/revise` |
| E. Buyer comparison | `/rfqs/:id/comparison`, `/quotations/:id/shortlist`, `/reject`, `/rfqs/:id/award` |
| F. Security and permissions | guard + policies on every route above; RLS; permission tests per endpoint |
| G. Operational quality | `/health/*`, `/admin/jobs`, idempotent `/internal/jobs/:queue/run` |
