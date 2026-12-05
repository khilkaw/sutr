# ADR 013: UUIDv7 primary keys; human document numbers for display

- Status: Accepted (founder, 2026-12-05, PR 1)
- Date: 2026-12-05
- Deciders: Akhil Kawle (founder), engineering lead (to be named)
- Plan reference: delivery plan 1.3 (ADR 013); business plan 7.5

## Decision

- Every table's primary key is a UUIDv7 generated in the database by `app.uuidv7()`. Supabase Postgres 17 has no
  built-in `uuidv7()` (it arrives in Postgres 18), so the first migration defines it in SQL (timestamp in the first 48
  bits, random bits from `gen_random_bytes`). When the project moves to Postgres 18 the function becomes a wrapper
  around the native one. Ids are time-sortable (good btree locality) and not guessable enough to enumerate
  (74 random bits), and permission checks never rely on secrecy of ids anyway.
- `app.users.id` equals `auth.users.id` (UUIDv4 from Supabase Auth); that is the one exception.
- Human numbers for display and phone conversations: `RFQ-2027-000123`, `QT-2027-000456`, `PO-2027-000012`,
  allocated from `app.document_counters(kind, year)` with `update ... set last_value = last_value + 1 returning` in the
  same transaction. Numbers are unique, gap-tolerant (a rolled-back transaction may skip one), and never used for access.
- URLs use UUIDs for private resources (`/buyer/rfqs/{uuid}`) and slugs for public ones (`/p/{slug}`, `/s/{slug}`).

## Consequences

- Counter rows serialise number allocation per kind per year: fine at pilot volume (thousands of RFQs a year).

## Revisit when

RFQ creation rate makes the counter row a hot spot (unlikely below hundreds per second).
