-- Indexes and constraints Prisma cannot express (index plan in docs/architecture/data-model.md).
set search_path = app, extensions, public;

-- app.users mirrors auth.users (ADR 007).
alter table app.users
  add constraint users_id_fkey foreign key (id) references auth.users (id) on delete cascade;

-- Search document (ADR 006).
create index product_search_documents_tsv_idx on app.product_search_documents using gin (tsv);
create index product_search_documents_name_trgm_idx on app.product_search_documents using gin (name extensions.gin_trgm_ops);
create index product_search_documents_sku_trgm_idx on app.product_search_documents using gin (sku_normalized extensions.gin_trgm_ops);
create index product_search_documents_sku_exact_idx on app.product_search_documents (sku_normalized) where is_visible;
create index product_search_documents_location_idx on app.product_search_documents using gist (location);
create index product_search_documents_flags_idx on app.product_search_documents using gin (verification_flags);
create index product_search_documents_attrs_idx on app.product_search_documents using gin (attrs jsonb_path_ops);

-- Duplicate detection: similar names within a supplier's catalogue (Sprint 3).
create index products_name_trgm_idx on app.products using gin (name extensions.gin_trgm_ops);

-- RFQ expiry job only scans RFQs that can still expire.
create index rfqs_expiry_idx on app.rfqs (quote_deadline)
  where status in ('sent', 'partially_quoted', 'fully_quoted');

-- Service-area radius matching.
create index branches_location_idx on app.branches using gist (location);

-- Money and quantity sanity checks (ADR 011).
alter table app.products
  add constraint products_price_nonnegative check (coalesce(price_min_paise, 0) >= 0 and coalesce(price_max_paise, 0) >= 0),
  add constraint products_price_range check (price_max_paise is null or price_min_paise is null or price_max_paise >= price_min_paise),
  add constraint products_currency_upper check (currency ~ '^[A-Z]{3}$');
alter table app.rfq_items add constraint rfq_items_quantity_positive check (quantity > 0);
alter table app.quotation_items
  add constraint quotation_items_quantity_positive check (quantity > 0),
  add constraint quotation_items_price_nonnegative check (unit_price_paise >= 0 and line_total_paise >= 0),
  add constraint quotation_items_tax_rate check (tax_rate_bps between 0 and 10000);
alter table app.quotation_revisions
  add constraint quotation_revisions_amounts_nonnegative check (
    subtotal_paise >= 0 and discount_paise >= 0 and tax_paise >= 0 and freight_paise >= 0
    and other_charges_paise >= 0 and total_paise >= 0
  );
alter table app.branches add constraint branches_pin_code check (pin_code ~ '^[1-9][0-9]{5}$');
alter table app.rfqs add constraint rfqs_pin_code check (delivery_pin_code ~ '^[1-9][0-9]{5}$');
alter table app.organizations add constraint organizations_capability check (is_buyer or is_supplier);

-- One active verification case per (org, type).
create unique index verification_cases_one_open_idx on app.verification_cases (org_id, type)
  where status in ('pending', 'in_review');
