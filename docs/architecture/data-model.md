# Data model

Status: Phase 1 draft for review. The typed draft is
[`packages/database/prisma/schema.prisma`](../../packages/database/prisma/schema.prisma) (55 tables, validated with
Prisma 7). In Phase 2 it becomes the first SQL migration in `supabase/migrations` (ADR 003).

All tables are in the `app` schema, use UUIDv7 keys (ADR 013), money in paise (ADR 011) and have RLS
([rls-policies.md](rls-policies.md)). Child tables repeat the owning org id (`org_id`, `buyer_org_id`,
`supplier_org_id`) so RLS needs no joins; triggers keep these columns equal to the parent's.

## Entity-relationship diagrams

### Identity, organizations, supplier, verification

```mermaid
erDiagram
  AUTH_USERS ||--|| USERS : "same id"
  USERS ||--o{ ORGANIZATION_MEMBERS : has
  ORGANIZATIONS ||--o{ ORGANIZATION_MEMBERS : has
  ORGANIZATIONS ||--o{ INVITATIONS : sends
  ORGANIZATIONS ||--o{ BRANCHES : has
  USERS }o--o| ORGANIZATIONS : "active org"
  USERS ||--o| PLATFORM_ADMINS : "may be"
  USERS ||--o{ CONSENT_RECORDS : gives
  USERS ||--o{ PUSH_DEVICES : registers
  ORGANIZATIONS ||--o| SUPPLIER_PROFILES : "if is_supplier"
  SUPPLIER_PROFILES ||--o{ SUPPLIER_CATEGORIES : lists
  SUPPLIER_PROFILES ||--o{ SUPPLIER_SERVICE_AREAS : serves
  SUPPLIER_PROFILES ||--o{ SUPPLIER_CAPABILITIES : has
  CATEGORIES ||--o{ SUPPLIER_CATEGORIES : in
  ORGANIZATIONS ||--o{ VERIFICATION_CASES : "one per type"
  VERIFICATION_CASES ||--o{ VERIFICATION_DOCUMENTS : has
  VERIFICATION_CASES ||--o{ VERIFICATION_CHECKS : has
  FILES ||--o{ VERIFICATION_DOCUMENTS : is

  ORGANIZATIONS {
    uuid id PK
    text legal_name
    text display_name
    text slug UK
    bool is_buyer
    bool is_supplier
    text gstin UK
    enum status
  }
  ORGANIZATION_MEMBERS {
    uuid id PK
    uuid org_id FK
    uuid user_id FK
    enum_array roles
    enum status
  }
  SUPPLIER_PROFILES {
    uuid org_id PK
    enum supplier_type
    enum status
    int completeness_score
    timestamptz pilot_started_at
  }
  VERIFICATION_CASES {
    uuid id PK
    uuid org_id FK
    enum type
    enum status
    text source
    timestamptz verified_at
    timestamptz expires_at
  }
```

### Catalogue and search

```mermaid
erDiagram
  CATEGORIES ||--o{ CATEGORIES : parent
  CATEGORIES ||--o{ ATTRIBUTE_DEFINITIONS : defines
  CATEGORIES ||--o{ PRODUCTS : classifies
  ORGANIZATIONS ||--o{ PRODUCTS : "supplier lists"
  PRODUCTS ||--o{ PRODUCT_ATTRIBUTE_VALUES : has
  ATTRIBUTE_DEFINITIONS ||--o{ PRODUCT_ATTRIBUTE_VALUES : typed_by
  UNITS ||--o{ PRODUCT_ATTRIBUTE_VALUES : "unit_code"
  PRODUCTS ||--o{ PRODUCT_MEDIA : has
  FILES ||--o{ PRODUCT_MEDIA : is
  PRODUCTS ||--o| PRODUCT_SEARCH_DOCUMENTS : "denormalized into"
  PRODUCT_SEARCH_DOCUMENTS ||--o{ PRODUCT_SEARCH_NUMBERS : "numeric facets"
  CATEGORIES ||--o{ SEARCH_SYNONYMS : scopes
  ORGANIZATIONS ||--o{ SAVED_PRODUCTS : saves
  ORGANIZATIONS ||--o{ SAVED_SUPPLIERS : saves

  PRODUCTS {
    uuid id PK
    uuid supplier_org_id FK
    uuid category_id FK
    text slug UK
    text sku_normalized
    enum price_type
    bigint price_min_paise
    bigint price_max_paise
    timestamptz price_confirmed_at
    enum status
  }
  ATTRIBUTE_DEFINITIONS {
    uuid id PK
    uuid category_id FK
    text key
    enum data_type
    text unit_dimension
    bool is_filterable
    bool is_comparable
  }
  PRODUCT_ATTRIBUTE_VALUES {
    uuid product_id PK
    uuid attribute_id PK
    numeric value_number
    text value_enum
    text unit_code
    numeric normalized_number
  }
  PRODUCT_SEARCH_DOCUMENTS {
    uuid product_id PK
    tsvector tsv
    geography location
    text_array verification_flags
    jsonb attrs
    bool is_visible
  }
```

### RFQ, quotation, orders

```mermaid
erDiagram
  ORGANIZATIONS ||--o{ RFQS : "buyer raises"
  RFQS ||--|{ RFQ_ITEMS : has
  RFQS ||--o{ RFQ_ATTACHMENTS : has
  FILES ||--o{ RFQ_ATTACHMENTS : is
  RFQS ||--o{ RFQ_RECIPIENTS : "sent to"
  ORGANIZATIONS ||--o{ RFQ_RECIPIENTS : "supplier receives"
  RFQS ||--o{ RFQ_CLARIFICATIONS : has
  RFQS ||--o{ RFQ_STATUS_EVENTS : history
  RFQS ||--o{ QUOTATIONS : receives
  ORGANIZATIONS ||--o{ QUOTATIONS : "supplier sends"
  QUOTATIONS ||--|{ QUOTATION_REVISIONS : "versions"
  QUOTATION_REVISIONS ||--|{ QUOTATION_ITEMS : prices
  RFQ_ITEMS ||--o{ QUOTATION_ITEMS : "answered by"
  QUOTATION_REVISIONS ||--o{ QUOTATION_ATTACHMENTS : has
  RFQS |o--o| QUOTATIONS : awarded
  QUOTATIONS ||--o| ORDERS : "recorded as"

  RFQS {
    uuid id PK
    text number UK
    uuid buyer_org_id FK
    enum status
    timestamptz quote_deadline
    bool share_buyer_phone
    uuid awarded_quotation_id FK
  }
  RFQ_RECIPIENTS {
    uuid id PK
    uuid rfq_id FK
    uuid supplier_org_id FK
    enum source
    enum status
    int match_score
  }
  QUOTATIONS {
    uuid id PK
    text number UK
    uuid rfq_id FK
    uuid supplier_org_id FK
    enum status
    int current_revision_no
    bigint total_paise
  }
  QUOTATION_REVISIONS {
    uuid id PK
    uuid quotation_id FK
    int revision_no
    bool is_draft
    bigint total_paise
    timestamptz valid_until
  }
  QUOTATION_ITEMS {
    uuid id PK
    uuid revision_id FK
    uuid rfq_item_id FK
    bigint unit_price_paise
    int tax_rate_bps
    bigint line_total_paise
    bool is_compliant
  }
```

### Communication, CRM and platform

```mermaid
erDiagram
  CONVERSATIONS ||--|{ CONVERSATION_PARTICIPANTS : "orgs in"
  CONVERSATIONS ||--o{ MESSAGES : has
  CONVERSATIONS ||--o{ CONVERSATION_READS : "read state per user"
  MESSAGES ||--o{ MESSAGE_ATTACHMENTS : has
  FILES ||--o{ MESSAGE_ATTACHMENTS : is
  RFQS |o--o{ CONVERSATIONS : context
  ORGANIZATIONS ||--o{ ORG_BLOCKS : blocks
  ORGANIZATIONS ||--o{ CRM_CONTACTS : "supplier keeps"
  CRM_CONTACTS ||--o{ CRM_TASKS : "follow-ups"
  USERS ||--o{ NOTIFICATIONS : receives
  NOTIFICATIONS ||--o{ NOTIFICATION_DELIVERIES : "one per channel"
  USERS ||--o{ NOTIFICATION_PREFERENCES : sets
  USERS ||--o{ REPORTS : files
  AUDIT_EVENTS {
    uuid id PK
    uuid actor_id
    uuid org_id
    text action
    text target_type
    uuid target_id
    jsonb before
    jsonb after
    text reason
    text request_id
  }
  FEATURE_FLAGS {
    text key PK
    bool enabled
    jsonb rules
  }
  DOCUMENT_COUNTERS {
    text kind PK
    int year PK
    int last_value
  }
```

## Key modelling decisions

- **Organization capabilities, not user types.** `organizations.is_buyer` / `is_supplier` decide which workspaces and
  permissions apply. One user can be a buyer member in one org and a supplier member in another (business plan 5.1).
- **Verification is layered.** One `verification_cases` row per (org, type), each with its own status, source, date and
  expiry (business plan 5.2). There is no single "verified" boolean.
- **Typed attributes.** `attribute_definitions` per leaf category plus one typed value row per product and attribute.
  Comparable numeric values also store `normalized_number` in the dimension's base unit (ADR 011).
- **Quotation history is immutable.** Commercial terms live in `quotation_revisions`; once `is_draft = false`, a trigger
  rejects any update to the revision and its items. A revise action creates revision n+1. `quotations` holds only
  status and a copy of the current total for lists.
- **Recipient row is the access grant.** A supplier can see an RFQ, its items and attachments only if a
  `rfq_recipients` row exists for its org.
- **Buyer contact privacy.** `rfqs.share_buyer_phone` and `share_buyer_email` default to false; the RFQ API omits
  buyer contact fields unless set (business plan 5.8).
- **Search document** is derived and rebuildable (ADR 006).
- **Audit events** are append-only and written in the same transaction as the change.

## Index plan

Indexes come from the expected queries below. Indexes marked SQL are not expressible in Prisma and are created in the
migration. Every foreign key used in a join or RLS check has an index.

| Query | Table | Index |
|---|---|---|
| RLS membership check on every request | organization_members | `(user_id, status)`, unique `(org_id, user_id)` |
| Keyword search | product_search_documents | SQL: GIN `(tsv)` |
| Typo-tolerant name and SKU search | product_search_documents | SQL: GIN `(name gin_trgm_ops)`, GIN `(sku_normalized gin_trgm_ops)` |
| Exact SKU / model match | product_search_documents | SQL: btree `(sku_normalized)` where `is_visible` |
| Category browse with visibility | product_search_documents | `(category_id, is_visible)` |
| Location radius filter | product_search_documents | SQL: GIST `(location)` |
| Verification facet | product_search_documents | SQL: GIN `(verification_flags)` |
| Enum / bool attribute facets | product_search_documents | SQL: GIN `(attrs jsonb_path_ops)` |
| Numeric attribute range filters | product_search_numbers | `(attribute_id, value_min, value_max)` |
| Supplier's own catalogue | products | `(supplier_org_id, status)` |
| Duplicate detection (same supplier + SKU) | products | `(supplier_org_id, sku_normalized)`; SQL: GIN trigram on `name` for similar-name check |
| Moderation queue | products | `(status, created_at)` |
| Buyer RFQ list | rfqs | `(buyer_org_id, status, created_at desc)` |
| RFQ expiry job | rfqs | `(status, quote_deadline)`; SQL: partial where status in open-like states |
| Supplier RFQ inbox | rfq_recipients | `(supplier_org_id, status, created_at desc)`, unique `(rfq_id, supplier_org_id)` |
| RFQ matching by category | supplier_categories | `(category_id)` |
| RFQ matching by service area | supplier_service_areas | `(state, district)`; SQL: GIST on branch location for radius |
| Quotation comparison by RFQ | quotations | `(rfq_id, status)`, unique `(rfq_id, supplier_org_id)` |
| Supplier's quotations | quotations | `(supplier_org_id, status, updated_at desc)` |
| Revision lookup | quotation_revisions | unique `(quotation_id, revision_no)` |
| Conversation messages | messages | `(conversation_id, created_at)` |
| Conversations for an org | conversation_participants | `(org_id, conversation_id)` |
| Notification inbox and badge | notifications | `(user_id, read_at, created_at desc)`, unique `(user_id, event_key)` |
| Delivery retries | notification_deliveries | `(status, created_at)` |
| Verification queue | verification_cases | `(status, created_at)` |
| Audit by org / target / actor | audit_events | `(org_id, created_at desc)`, `(target_type, target_id)`, `(actor_id, created_at desc)` |
| Recent searches | search_events | `(user_id, created_at desc)` |
| Retention sweeps | search_events, files | `(created_at)`, `(status, created_at)` |

Validation: Sprint 4 loads a 50,000-product synthetic catalogue and checks `EXPLAIN ANALYZE` for the top 10 search
queries against the 400 ms p95 target. Unused indexes are reviewed with `pg_stat_user_indexes` before pilot.

## Retention policy

Periods marked "confirm" must be confirmed by the tech/privacy lawyer in Phase 5 (DPDP Rules, delivery plan 5.4).
Deletion and anonymisation run as `maintenance` queue jobs scheduled by pg_cron, each logging counts to the audit log.

| Data | Table(s) | Retention | Action at end |
|---|---|---|---|
| OTP send logs | Supabase Auth audit, SMS provider logs | 30 days (confirm) | Delete |
| Unverified, inactive accounts | auth.users, users | 12 months of inactivity (confirm) | Delete user and memberships |
| Account deletion requests | users and personal data | Processed within 30 days of request | Delete personal fields; keep business records with the person anonymised |
| Search events | search_events | 13 months (confirm) | Anonymise (null `user_id`, `org_id`, `anonymous_id`) |
| Notifications | notifications, notification_deliveries | 12 months | Delete |
| Messages and attachments | messages, message_attachments, files | While either org is active, plus 3 years (confirm) | Delete; reported conversations kept until the report closes plus 1 year |
| RFQs, quotations, revisions, orders | rfq_*, quotation_*, orders | 8 years from closure (commercial records; confirm with CA) | Archive, then delete |
| Verification documents | verification_documents, files | While the supplier is active plus 3 years, or sooner if superseded and expired (confirm) | Delete file, keep the check result row |
| Audit events | audit_events | 3 years (confirm) | Delete |
| Consent records | consent_records | Life of the account plus 3 years (confirm) | Delete |
| Quarantined or infected files | files (quarantine) | 7 days | Delete object and row |
| Rate-limit buckets | rate_limit_buckets | 2 days | Delete |
| pgmq archives | `pgmq.a_<queue>` | 30 days | Delete |
| Backups | Supabase | Pro daily backups 7 days; PITR window from public launch | Managed by Supabase |
