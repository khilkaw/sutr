# Architecture overview

Status: Phase 1 draft for review. Decisions referenced as ADR NNN live in [`docs/decisions`](../decisions/README.md).

Sutr is a modular monolith (ADR 001): one Next.js web app and one NestJS API, both on Vercel in Mumbai, with Supabase
in Mumbai as the data, auth, file, realtime and background-job platform (ADR 014).

## System context

```mermaid
flowchart LR
  subgraph Users
    B[Buyer<br/>plant engineer, purchase]
    S[Supplier<br/>manufacturer, dealer]
    A[Sutr ops admin]
  end

  subgraph Vercel["Vercel (bom1, Mumbai)"]
    W["apps/web<br/>Next.js: public SEO pages,<br/>buyer + supplier workspaces, /admin"]
    API["apps/api<br/>NestJS modular monolith<br/>REST /api/v1"]
    VC[Vercel Cron<br/>backstop trigger]
  end

  subgraph Supabase["Supabase (ap-south-1, Mumbai)"]
    AUTH[Auth<br/>phone + email OTP, MFA]
    PG[(Postgres<br/>app schema + RLS<br/>pgmq, pg_cron, pg_net, PostGIS)]
    ST[Storage<br/>quarantine / private-docs / public-media]
    RT[Realtime<br/>private broadcast channels]
  end

  RW["apps/worker (optional)<br/>Railway: ClamAV, imports"]
  FCM[Firebase Cloud Messaging]
  SMS[DLT SMS provider]
  EM[Resend email]
  SEN[Sentry]
  PH[PostHog]

  B & S & A --> W
  W -- "/api/v1 rewrite<br/>Bearer access token" --> API
  W -- "OTP sign-in, session refresh" --> AUTH
  W -- "subscribe (receive only)" --> RT
  W -- "signed upload / download URLs" --> ST
  API -- "Prisma, per-request tx as authenticated" --> PG
  API --> ST
  AUTH -- "Send SMS hook" --> API
  AUTH -- "custom access token hook" --> PG
  PG -- "pg_cron + pg_net: run job queues" --> API
  VC --> API
  PG -- "realtime.send() in triggers" --> RT
  API --> FCM & SMS & EM
  RW -. "same queues" .-> PG
  W & API --> SEN
  W & API --> PH
```

## Deployables

| Deployable | Technology | Responsibility |
|---|---|---|
| `apps/web` | Next.js 16 (App Router) on Vercel, functions in `bom1`, Tailwind, shadcn/ui | Public SEO pages (SSR, edge-cached, tag revalidation), buyer and supplier workspaces, admin console under `/admin` with its own role guard. No business rules. |
| `apps/api` | NestJS on Vercel Functions (`bom1`, Fluid compute), REST `/api/v1`, OpenAPI | All business logic, permissions, validation, data access, job-handler endpoints, auth hooks. |
| Background jobs | Supabase Queues (pgmq), pg_cron + pg_net, Vercel Cron backstop | Notifications, RFQ distribution, search refresh, file scans, reminders, RFQ expiry, retention (ADR 005). |
| `apps/worker` (optional) | NestJS standalone on Railway | Only for jobs that outgrow function limits: malware scanning, catalogue imports, heavy image work. |

## Backend modules

Each module owns its tables (listed in [data-model.md](data-model.md)), exposes a service through its `index.ts`, and
never queries another module's tables. Lint enforces the import rule.

| Module | Owns | Depends on (service calls) |
|---|---|---|
| Identity | users, platform_admins, consent_records, push_devices | Audit |
| Organizations | organizations, organization_members, invitations, branches | Identity, Audit, Notifications |
| Supplier | supplier_profiles, supplier_categories, supplier_service_areas, supplier_capabilities | Organizations, Catalogue (categories), Outbox |
| Verification | verification_cases, verification_documents, verification_checks | Supplier, Files, Audit, Outbox |
| Catalogue | categories, units, attribute_definitions, products, product_attribute_values, product_media | Supplier, Files, Audit, Outbox |
| Search | product_search_documents, product_search_numbers, search_synonyms, search_events, saved_products, saved_suppliers | Catalogue, Supplier, Verification (read services) |
| RFQ | rfqs, rfq_items, rfq_attachments, rfq_recipients, rfq_clarifications, rfq_status_events | Catalogue, Supplier, Search (matching), Files, Audit, Outbox |
| Quotation | quotations, quotation_revisions, quotation_items, quotation_attachments | RFQ, Files, Audit, Outbox |
| Communication | conversations, conversation_participants, conversation_reads, messages, message_attachments, org_blocks | Organizations, Files, Notifications |
| CRM | crm_contacts, crm_tasks | Organizations, Outbox |
| Orders (record-only now; full in Phase 8) | orders | Quotation, Audit |
| Shared: Audit | audit_events | none |
| Shared: Notifications | notifications, notification_deliveries, notification_preferences | Identity (prefs, consent), Outbox |
| Shared: Files | files | Outbox |
| Shared: Outbox | pgmq queues, `app.enqueue()` | none |
| Shared: Feature flags | feature_flags | none |
| Shared: Reports/abuse | reports | Audit |
| Shared: Platform | document_counters, rate_limit_buckets | none |

Payments, Billing (plans, subscriptions, invoices) and Reputation are Phase 8+ and intentionally absent from the
Phase 1 schema.

## Request lifecycle (authenticated write)

```mermaid
sequenceDiagram
  participant Br as Browser
  participant W as Next.js (web)
  participant A as NestJS (api)
  participant DB as Postgres
  participant Q as pgmq
  Br->>W: POST /api/v1/rfqs/{id}/submit (cookie session)
  W->>A: rewrite + Authorization: Bearer <access token>, x-request-id
  A->>A: verify JWT via JWKS, load membership for active_org_id
  A->>A: guard: rfq:submit permission, Zod validation
  A->>DB: BEGIN, set role authenticated, set request.jwt.claims
  A->>DB: load RFQ (RLS: buyer org only), policy canSubmit
  A->>DB: transition draft->sent, insert status event, audit event
  A->>Q: app.enqueue('rfq_distribution', {rfqId, event_key})
  A->>DB: COMMIT
  A-->>W: 200 { rfq }
  A--)A: fire-and-forget POST /internal/jobs/rfq_distribution/run
  Note over Q,A: pg_cron also triggers the run endpoint every minute
```

## Environments

| Environment | Web / API | Database | Notes |
|---|---|---|---|
| Local | `pnpm dev` | `supabase start` (Docker) | Seed with labelled sample data only |
| Preview (per PR) | Vercel preview deployments, Deployment Protection on | Supabase branch | Migrations applied automatically |
| Staging | `staging` Vercel environment | Supabase project `sutr-staging` (Mumbai) | Pilot catalogues reviewed here |
| Production | Vercel production | Supabase project `sutr-prod` (Mumbai), PITR from public launch | Break-glass DB access only |

Details and CI/CD are Phase 2.

## Related documents

- [Data model, index plan, retention](data-model.md)
- [RLS policies and database roles](rls-policies.md)
- [RFQ and quotation state machines](state-machines.md)
- [API endpoint inventory and permissions](../api/endpoint-inventory.md)
- [Non-functional targets](non-functional-targets.md)
- [Threat model](threat-model.md)
