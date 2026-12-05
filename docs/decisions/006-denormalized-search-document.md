# ADR 006: One denormalized search document per product in Postgres

- Status: Accepted (founder, 2026-12-05, PR 1)
- Date: 2026-12-05
- Deciders: Akhil Kawle (founder), engineering lead (to be named)
- Plan reference: delivery plan 1.3 (ADR 006), Sprint 4; business plan 5.5, 7.7

## Context

Buyers search by name, SKU or model, brand, category, supplier, location and technical attributes. Search must stay fast
(p95 under 400 ms at 50,000 products) without OpenSearch at pilot scale, and must never show unpublished products or
suspended suppliers.

## Decision

- Table `app.product_search_documents`, one row per product, rebuilt by the `search_refresh` queue whenever the
  product, its supplier profile, its verification cases or its category change.
- Columns: weighted `tsvector` (name and SKU and brand weight A, category path B, short description and supplier name
  C, long description D, built with the `simple` configuration plus `unaccent`), `sku_normalized`, PostGIS
  `geography(Point)` of the supplier's primary branch, verification flags as `text[]`, price, MOQ, availability,
  lead time, completeness and freshness scores, and an `is_visible` flag.
- Facets:
  - Enum, boolean and text attributes in `attrs jsonb` with a GIN `jsonb_path_ops` index.
  - Numeric and range attributes in `app.product_search_numbers(product_id, attribute_id, value_min, value_max)`
    in base units, with a btree index, because GIN on jsonb cannot serve range filters.
- Indexes: GIN on `tsv`; GIN `gin_trgm_ops` on `name` and `sku_normalized`; GIST on `location`; btree on
  `(category_id, is_visible)`; GIN on `verification_flags`.
- Query order: exact `sku_normalized` match first, then full-text with synonyms expanded from `app.search_synonyms`,
  then trigram similarity as typo fallback when full-text returns fewer than 5 results.
- Ranking v1 is a SQL expression: text relevance + specification match + distance decay + completeness + verification
  + freshness. Subscription tier is never an input (business plan 5.5).
- The table is rebuildable: `pnpm search:rebuild` truncates and repopulates from source tables.

## Consequences

- One indexed table answers search and facets; no joins at query time.
- The document lags the source by seconds (queue latency). The product page reads source tables, so suppliers see
  their own edits immediately.
- The same document shape can be shipped to OpenSearch later without changing producers.

## Alternatives considered

- Querying products with joins at search time: too slow with attribute filters and RLS on every joined table.
- OpenSearch or Typesense now: another service to run and pay for before the catalogue justifies it.
- Supabase `pgvector` semantic search: deferred to the AI phases; similarity must not claim part interchangeability.

## Revisit when

p95 search latency exceeds 400 ms, the catalogue passes about 500,000 products, or relevance tuning needs features
Postgres lacks (learning to rank, per-field boosting at query time).
