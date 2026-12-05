# RLS policies and database roles

Status: Phase 1 draft for review. Implements ADR 004. The policies are written as SQL in the first migrations
(Phase 2 and Sprint 1) and each one gets a database-level test that runs as `authenticated` with forged claims.

## Database roles

| Plan name | Postgres role | Used by | RLS |
|---|---|---|---|
| app_user | `authenticated` (Supabase) | Every API request acting for a signed-in user, via `set local role authenticated` + `request.jwt.claims` | Enforced |
| app_admin | `service_role` (Supabase) | Job handlers acting across orgs (RFQ distribution, search refresh, notifications, retention) and audited platform-admin endpoints, only through the `AdminDb` provider | Bypassed |
| migrator | `postgres` via Supabase CLI | `supabase db push` in CI; break-glass access | Owner |
| (public) | `anon` | Nothing in `app`. Public pages go through the API. | No grants |
| (internal) | `app_definer` (nologin) | Owns the `security definer` helper functions, with `search_path = ''` | n/a |

Grants: `authenticated` gets `select, insert, update, delete` on `app` tables only where a policy below allows the
operation; tables with no write policy get `select` only. `usage` on schema `app` for `authenticated` and
`service_role`; none for `anon`. The Data API's exposed schemas do not include `app`.

## Helper functions

All `stable`, `security definer`, owned by `app_definer`, `set search_path = ''`. Policies call them as
`(select app.fn())` so Postgres evaluates them once per statement.

```sql
app.current_user_id()          -- auth.uid()
app.active_org_id()            -- (auth.jwt() ->> 'active_org_id')::uuid
app.is_member(org uuid)        -- exists active membership of current user in org
app.in_active_org(org uuid)    -- org = app.active_org_id() and app.is_member(org)
app.has_org_role(org uuid, roles app.org_role[])  -- in_active_org(org) and membership.roles && roles
app.is_platform_admin()        -- exists platform_admins row for current user (and aal2 claim)
app.is_rfq_recipient(rfq uuid) -- exists rfq_recipients where rfq_id = rfq and supplier_org_id = app.active_org_id()
                               --   and app.is_member(supplier_org_id)
app.is_conversation_participant(conv uuid)  -- active org is a participant, not blocked
app.is_visible_supplier(org uuid)  -- supplier profile approved and org active
```

Platform admins do **not** get a blanket bypass in RLS. Admin endpoints use `service_role` and must write an audit
event with a reason; this keeps every admin read of private data in the audit log.

## Policy notation

- **mine** = `app.in_active_org(<owner column>)`
- **role(r)** = `app.has_org_role(<owner column>, '{r}')`
- **writer roles**: owner, admin, plus the capability member role (buyer_member for buyer tables, supplier_member for
  supplier tables). Finer rules (who may award, who may manage members) are enforced by the API guard (ADR 008).
- "none" means no policy for that operation, so it is denied for `authenticated`.

## Policies by table

### Identity

| Table | select | insert | update | delete |
|---|---|---|---|---|
| users | own row (`id = auth.uid()`); co-members' rows limited to name and designation through view `app.member_profiles` | none (trigger on auth.users) | own row; columns allowlisted by grant (`full_name`, `designation`, `locale`, `timezone`) | none (deletion workflow) |
| platform_admins | own row | none | none | none |
| consent_records | own rows | own rows (`user_id = auth.uid()`) | none (append-only) | none |
| push_devices | own rows | own rows | own rows | own rows |

`active_org_id` is changed only by the API endpoint through `service_role` after a membership check, so a user cannot
point it at an org they do not belong to.

### Organizations

| Table | select | insert | update | delete |
|---|---|---|---|---|
| organizations | `app.is_member(id)` (all my orgs, for the org switcher) | none (API creates org + owner membership in one `service_role` call, audited) | role(owner, admin) on `id`; `status` and `suspended_reason` not granted | none |
| organization_members | mine on `org_id`, or own rows (`user_id = auth.uid()`) | none (via invitation acceptance in API) | none (role changes via API with owner/admin check and audit, using `service_role`) | none |
| invitations | role(owner, admin) on `org_id` | role(owner, admin) | role(owner, admin) (revoke only) | none |
| branches | mine on `org_id`; public fields of supplier primary branch via public view | mine, writer roles | mine, writer roles | mine, role(owner, admin) |

Membership and role writes always go through the API with `service_role`, because a policy that lets an admin change
roles would also let them make themselves owner. Scenario F: "users cannot change roles or membership by manipulating
requests".

### Supplier and verification

| Table | select | insert | update | delete |
|---|---|---|---|---|
| supplier_profiles | mine on `org_id` | mine, role(owner, admin, supplier_member), org `is_supplier` | mine, same roles; `status`, `approved_at`, `completeness_score`, `pilot_started_at` not granted | none |
| supplier_categories, supplier_service_areas, supplier_capabilities | mine on `org_id` | mine, supplier writer roles | mine, supplier writer roles | mine, supplier writer roles |
| verification_cases | mine on `org_id` | mine, role(owner, admin) (submits a case with status `pending`, enforced by check) | none (only admins via `service_role`) | none |
| verification_documents | mine on `org_id` | mine, role(owner, admin), case is `pending` or `in_review` | none | mine while case `pending` |
| verification_checks | mine on `org_id` | none | none | none |

Public visitors see verification types and dates only through `product_search_documents.verification_flags` and the
public supplier view, never documents or check results.

### Files

| Table | select | insert | update | delete |
|---|---|---|---|---|
| files | mine on `owner_org_id` | none (API creates the row via `service_role` after the purpose permission check) | none | none (soft delete via API) |

Read access to a file owned by another org (a buyer's RFQ drawing seen by a recipient supplier) is never via this table:
the API runs the parent object's policy and issues a 5-minute signed URL (ADR 012).

**Storage policies** (`storage.objects`): no `select`/`insert`/`update`/`delete` for `authenticated` or `anon` on
buckets `quarantine` and `private-docs`. Bucket `public-media` is public-read; no writes except `service_role`.

### Catalogue

| Table | select | insert | update | delete |
|---|---|---|---|---|
| categories, units, attribute_definitions, search_synonyms | everyone signed in (`true`); public pages via API | none (admin via `service_role`) | none | none |
| products | mine on `supplier_org_id` (all statuses) | mine, supplier writer roles, org `is_supplier`; check `status = 'draft'` | mine, supplier writer roles; `status` may move only `draft -> submitted` or to `archived` (check + trigger); `published_at`, `moderation_note` not granted | none (archive instead) |
| product_attribute_values, product_media | mine on `supplier_org_id` | mine, supplier writer roles | mine, supplier writer roles | mine, supplier writer roles |

Buyers read published products through `product_search_documents` and the public product view, not `products`.

### Search and discovery

| Table | select | insert | update | delete |
|---|---|---|---|---|
| product_search_documents, product_search_numbers | `is_visible = true` (any signed-in user); rows of my own products regardless | none (search_refresh job via `service_role`) | none | none |
| search_events | own rows (`user_id = auth.uid()`) | own rows | none | none |
| saved_products, saved_suppliers | mine on `org_id` | mine, any active member | none | mine |

### RFQ

| Table | select | insert | update | delete |
|---|---|---|---|---|
| rfqs | mine on `buyer_org_id`; or `app.is_rfq_recipient(id)` and `status <> 'draft'` | mine, role(owner, admin, buyer_member), org `is_buyer`, `status = 'draft'` | mine, buyer writer roles, only while `status = 'draft'` (later transitions only through `app.rfq_transition()`, see note) | mine while `draft` |
| rfq_items | mine on `buyer_org_id`; or recipient of `rfq_id` (non-draft) | mine while parent draft | mine while parent draft | mine while parent draft |
| rfq_attachments | mine on `buyer_org_id`; or recipient of `rfq_id` (non-draft) | mine while parent draft | none | mine while parent draft |
| rfq_recipients | mine on `buyer_org_id`; or own row (`supplier_org_id` mine) | mine while parent draft (buyer picks suppliers) | own row as supplier: only `status` to `viewed`/`accepted`/`declined` and `decline_reason` (column grants + check) | mine while parent draft |
| rfq_clarifications | mine on `buyer_org_id`; asker org (`supplier_org_id` mine); other recipients only if `visibility = 'all_recipients'` and answered | recipient org, `supplier_org_id` = active org | buyer: `answer`, `answered_by`, `visibility` only; asker: none | none |
| rfq_status_events | mine on `buyer_org_id`; recipient sees events only for statuses that concern them via API | none (written by transition service) | none | none |

Note on state transitions: after submission the RFQ's state changes (`sent`, `awarded`, `cancelled`, `expired`, ...)
are made only by the RFQ transition service. It runs inside the user's `authenticated` transaction and calls a
`security definer` function `app.rfq_transition(rfq_id, to_status, reason)` that checks the allowed-transition table
and the caller's role, writes the status event and audit event, and enqueues side effects. The table itself has no
update policy for non-draft rows, so a direct `update rfqs set status = ...` is refused.

Buyer contact privacy: recipients read buyer org name and delivery city/state; the buyer's phone and email are returned
by the API only when `share_buyer_phone` / `share_buyer_email` are set. They are not columns of `rfqs`.

### Quotation

| Table | select | insert | update | delete |
|---|---|---|---|---|
| quotations | supplier: mine on `supplier_org_id`; buyer: mine on `buyer_org_id` and `status <> 'draft'` | supplier: mine, role(owner, admin, supplier_member), `app.is_rfq_recipient(rfq_id)`, RFQ accepting quotes | none directly; via `app.quotation_transition()` (same pattern as RFQ) | none |
| quotation_revisions | supplier: mine; buyer: mine on `buyer_org_id` and `is_draft = false` | supplier: mine, parent quotation mine | supplier: mine and `is_draft = true` (trigger blocks changes once submitted) | supplier: mine and `is_draft = true` |
| quotation_items, quotation_attachments | same as quotation_revisions via `supplier_org_id` / `buyer_org_id` and parent `is_draft` | supplier: mine, parent revision draft | supplier: mine, parent revision draft | supplier: mine, parent revision draft |

Recipients read the competition counts (invited, quoted) only through `app.rfq_competition_counts(rfq_id)`, a `security definer` function that checks `app.is_rfq_recipient` and returns two integers.

This is the core of Scenario F: a supplier never matches a competitor's `supplier_org_id`, and a buyer never sees drafts.

### Orders (record-only)

| Table | select | insert | update | delete |
|---|---|---|---|---|
| orders | mine on `buyer_org_id` or mine on `supplier_org_id` | buyer writer roles, mine on `buyer_org_id` | buyer or supplier writer roles: `status`, `notes` only | none |

### Communication

| Table | select | insert | update | delete |
|---|---|---|---|---|
| conversations | `app.is_conversation_participant(id)` | none (API creates conversation + participants after context check) | none | none |
| conversation_participants | participant of `conversation_id` | none | own org row: `is_blocked` | none |
| conversation_reads | own rows | own rows | own rows | none |
| messages | participant of `conversation_id`, `deleted_at is null` | participant, `sender_user_id = auth.uid()`, `sender_org_id = active org`, not blocked by the other org | own message within 15 minutes: `body`, `edited_at`, `deleted_at` | none |
| message_attachments | participant of the message's conversation | sender of the message | none | none |
| org_blocks | mine on `blocker_org_id` | mine, role(owner, admin) | none | mine, role(owner, admin) |

Admins reading a reported conversation go through `service_role` with the report id; each view writes an audit event.

### CRM

| Table | select | insert | update | delete |
|---|---|---|---|---|
| crm_contacts, crm_tasks | mine on `supplier_org_id` | mine, supplier writer roles | mine, supplier writer roles | mine, supplier writer roles |

### Platform

| Table | select | insert | update | delete |
|---|---|---|---|---|
| audit_events | mine on `org_id`, role(owner, admin) | none (written through `app.write_audit()` `security definer`) | none for any role | none (retention job as `service_role`) |
| notifications | own rows | none (notifications job) | own rows: `read_at` only | none |
| notification_deliveries | none | none | none | none |
| notification_preferences | own rows | own rows | own rows | own rows |
| reports | own rows (`reporter_id = auth.uid()`) | signed-in user, `reporter_org_id` = active org | none | none |
| feature_flags | everyone signed in | none | none | none |
| document_counters, rate_limit_buckets | none (used through `security definer` functions) | none | none | none |

## Realtime authorization

Policies on `realtime.messages` (select only, `extension = 'broadcast'`), matching ADR 010:

| Topic pattern | Allowed when |
|---|---|
| `user:{uuid}` | `uuid = auth.uid()` |
| `org:{uuid}` | `app.in_active_org(uuid)` |
| `rfq:{uuid}:buyer` | the RFQ's `buyer_org_id` is in the active org |
| `conversation:{uuid}` | `app.is_conversation_participant(uuid)` |

No insert policy: clients cannot broadcast. Server triggers use `realtime.send()`.

## Tests required (Sprint 1 onward)

1. Every table in `app` has RLS enabled and forced (catalog query in CI).
2. For each table: a user in org A with forged claims for org B gets zero rows and cannot insert or update rows of B.
3. A user whose membership is removed loses access on the next query even with an unexpired token.
4. A recipient supplier cannot read another supplier's quotation or a draft RFQ; a non-recipient cannot read the RFQ,
   its items, attachments or clarifications.
5. A buyer cannot read draft quotations or draft revisions.
6. A submitted quotation revision cannot be updated by anyone except through a new revision.
7. Realtime: a user cannot subscribe to another org's `org:`, `rfq:` or conversation topics.
