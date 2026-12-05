-- Local and preview seed data. EVERYTHING HERE IS SAMPLE DATA (business plan, agent rule 8).
-- Never run against staging with real users or against production.
--
-- Sign in locally with phone OTP 123456 (see auth.sms.test_otp in config.jsonc):
--   +91 98000 00001  Sample supplier 1 owner (Bhosari Hydraulics, sample)
--   +91 98000 00002  Sample supplier 2 owner (Chakan Pumps & Valves, sample)
--   +91 98000 00003  Sample supplier 3 owner (Talawade Fluid Power, sample)
--   +91 98000 00004  Sample buyer owner (Ranjangaon Auto Components, sample)
-- Taxonomy below is a placeholder until taxonomy v1 is frozen in Phase 0.

set search_path = app, extensions, public;

-- Local-only Send SMS hook: writes OTPs to the database log instead of sending an SMS.
create or replace function public.local_send_sms_hook(event jsonb)
returns jsonb language plpgsql as $$
begin
  raise log 'LOCAL SMS to %: OTP %', event -> 'user' ->> 'phone', event -> 'sms' ->> 'otp';
  return '{}'::jsonb;
end;
$$;
grant execute on function public.local_send_sms_hook(jsonb) to supabase_auth_admin;
revoke execute on function public.local_send_sms_hook(jsonb) from public, anon, authenticated;

-- Units (ADR 011) ------------------------------------------------------------
insert into units (code, label, dimension, to_base_factor, base_offset) values
  ('pcs', 'pieces', 'count', 1, 0),
  ('set', 'sets', 'count', 1, 0),
  ('bar', 'bar', 'pressure', 1, 0),
  ('psi', 'psi', 'pressure', 0.0689475729, 0),
  ('MPa', 'megapascal', 'pressure', 10, 0),
  ('L/min', 'litres per minute', 'flow', 1, 0),
  ('m3/h', 'cubic metres per hour', 'flow', 16.6666666667, 0),
  ('gpm', 'US gallons per minute', 'flow', 3.785411784, 0),
  ('cc/rev', 'cubic centimetres per revolution', 'displacement', 1, 0),
  ('mm', 'millimetres', 'length', 1, 0),
  ('inch', 'inches', 'length', 25.4, 0),
  ('m', 'metres', 'length', 1000, 0),
  ('kg', 'kilograms', 'mass', 1, 0),
  ('kW', 'kilowatts', 'power', 1, 0),
  ('HP', 'horsepower', 'power', 0.7457, 0),
  ('rpm', 'revolutions per minute', 'speed', 1, 0),
  ('degC', 'degrees Celsius', 'temperature', 1, 0)
on conflict (code) do nothing;

-- Sample taxonomy -------------------------------------------------------------
insert into categories (id, parent_id, slug, name, path, depth, is_leaf, taxonomy_version, display_order) values
  ('01938000-0000-7000-8000-000000000001', null, 'hydraulics-pneumatics', 'Hydraulics & Pneumatics', 'hydraulics-pneumatics', 0, false, 'sample', 1),
  ('01938000-0000-7000-8000-000000000002', '01938000-0000-7000-8000-000000000001', 'hydraulic-pumps', 'Hydraulic Pumps', 'hydraulics-pneumatics/hydraulic-pumps', 1, true, 'sample', 1),
  ('01938000-0000-7000-8000-000000000003', '01938000-0000-7000-8000-000000000001', 'hydraulic-cylinders', 'Hydraulic Cylinders', 'hydraulics-pneumatics/hydraulic-cylinders', 1, true, 'sample', 2),
  ('01938000-0000-7000-8000-000000000004', null, 'pumps-valves', 'Pumps & Valves', 'pumps-valves', 0, false, 'sample', 2),
  ('01938000-0000-7000-8000-000000000005', '01938000-0000-7000-8000-000000000004', 'centrifugal-pumps', 'Centrifugal Pumps', 'pumps-valves/centrifugal-pumps', 1, true, 'sample', 1),
  ('01938000-0000-7000-8000-000000000006', '01938000-0000-7000-8000-000000000004', 'ball-valves', 'Ball Valves', 'pumps-valves/ball-valves', 1, true, 'sample', 2)
on conflict (id) do nothing;

insert into attribute_definitions (category_id, key, label, data_type, unit_dimension, default_unit, is_required, is_filterable, is_searchable, is_comparable, enum_options, display_order) values
  ('01938000-0000-7000-8000-000000000002', 'pump_type', 'Pump type', 'enum', null, null, true, true, true, true, '[{"value":"gear","label":"Gear"},{"value":"vane","label":"Vane"},{"value":"piston","label":"Piston"}]', 1),
  ('01938000-0000-7000-8000-000000000002', 'displacement', 'Displacement', 'number', 'displacement', 'cc/rev', true, true, false, true, null, 2),
  ('01938000-0000-7000-8000-000000000002', 'max_pressure', 'Maximum pressure', 'number', 'pressure', 'bar', true, true, false, true, null, 3),
  ('01938000-0000-7000-8000-000000000002', 'flow_rate', 'Flow rate', 'number', 'flow', 'L/min', false, true, false, true, null, 4),
  ('01938000-0000-7000-8000-000000000002', 'mounting', 'Mounting type', 'enum', null, null, false, true, false, true, '[{"value":"flange","label":"Flange"},{"value":"foot","label":"Foot"}]', 5),
  ('01938000-0000-7000-8000-000000000003', 'bore', 'Bore diameter', 'number', 'length', 'mm', true, true, false, true, null, 1),
  ('01938000-0000-7000-8000-000000000003', 'stroke', 'Stroke length', 'number', 'length', 'mm', true, true, false, true, null, 2),
  ('01938000-0000-7000-8000-000000000003', 'max_pressure', 'Maximum pressure', 'number', 'pressure', 'bar', true, true, false, true, null, 3),
  ('01938000-0000-7000-8000-000000000005', 'flow_rate', 'Flow rate', 'number', 'flow', 'm3/h', true, true, false, true, null, 1),
  ('01938000-0000-7000-8000-000000000005', 'head', 'Head', 'number', 'length', 'm', true, true, false, true, null, 2),
  ('01938000-0000-7000-8000-000000000005', 'power', 'Motor power', 'number', 'power', 'kW', false, true, false, true, null, 3),
  ('01938000-0000-7000-8000-000000000006', 'size', 'Nominal size', 'number', 'length', 'mm', true, true, false, true, null, 1),
  ('01938000-0000-7000-8000-000000000006', 'body_material', 'Body material', 'enum', null, null, true, true, true, true, '[{"value":"ss316","label":"SS 316"},{"value":"cast_iron","label":"Cast iron"},{"value":"brass","label":"Brass"}]', 2)
on conflict (category_id, key) do nothing;

-- Sample users (phone sign-in) ------------------------------------------------
insert into auth.users (instance_id, id, aud, role, email, phone, phone_confirmed_at, email_confirmed_at,
                        raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
                        confirmation_token, recovery_token, email_change_token_new, email_change)
select '00000000-0000-0000-0000-000000000000', u.id, 'authenticated', 'authenticated', u.email, u.phone, now(), now(),
       '{"provider":"phone","providers":["phone"]}', jsonb_build_object('sample', true), now(), now(), '', '', '', ''
from (values
  ('01938000-0000-7000-8000-0000000000a1'::uuid, 'sample.supplier1@example.com', '919800000001'),
  ('01938000-0000-7000-8000-0000000000a2'::uuid, 'sample.supplier2@example.com', '919800000002'),
  ('01938000-0000-7000-8000-0000000000a3'::uuid, 'sample.supplier3@example.com', '919800000003'),
  ('01938000-0000-7000-8000-0000000000a4'::uuid, 'sample.buyer@example.com', '919800000004')
) as u(id, email, phone)
on conflict (id) do nothing;

insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
select gen_random_uuid(), u.id, u.id::text, jsonb_build_object('sub', u.id::text, 'phone', u.phone), 'phone', now(), now(), now()
from auth.users u
where u.raw_user_meta_data ->> 'sample' = 'true'
on conflict do nothing;

update users set full_name = v.name, designation = v.designation
from (values
  ('01938000-0000-7000-8000-0000000000a1'::uuid, 'Sample Supplier One', 'Owner'),
  ('01938000-0000-7000-8000-0000000000a2'::uuid, 'Sample Supplier Two', 'Owner'),
  ('01938000-0000-7000-8000-0000000000a3'::uuid, 'Sample Supplier Three', 'Owner'),
  ('01938000-0000-7000-8000-0000000000a4'::uuid, 'Sample Buyer', 'Purchase Manager')
) as v(id, name, designation)
where users.id = v.id;

-- Sample organizations ---------------------------------------------------------
insert into organizations (id, legal_name, display_name, slug, is_buyer, is_supplier, created_by) values
  ('01938000-0000-7000-8000-0000000000b1', 'Bhosari Hydraulics (Sample data)', 'Bhosari Hydraulics (sample)', 'sample-bhosari-hydraulics', false, true, '01938000-0000-7000-8000-0000000000a1'),
  ('01938000-0000-7000-8000-0000000000b2', 'Chakan Pumps & Valves (Sample data)', 'Chakan Pumps & Valves (sample)', 'sample-chakan-pumps-valves', false, true, '01938000-0000-7000-8000-0000000000a2'),
  ('01938000-0000-7000-8000-0000000000b3', 'Talawade Fluid Power (Sample data)', 'Talawade Fluid Power (sample)', 'sample-talawade-fluid-power', true, true, '01938000-0000-7000-8000-0000000000a3'),
  ('01938000-0000-7000-8000-0000000000b4', 'Ranjangaon Auto Components (Sample data)', 'Ranjangaon Auto Components (sample)', 'sample-ranjangaon-auto', true, false, '01938000-0000-7000-8000-0000000000a4')
on conflict (id) do nothing;

insert into organization_members (org_id, user_id, roles)
select o.id, o.created_by, '{owner}'::org_role[] from organizations o where o.slug like 'sample-%'
on conflict (org_id, user_id) do nothing;

update users u set active_org_id = o.id from organizations o where o.created_by = u.id and o.slug like 'sample-%';

insert into branches (org_id, label, kind, line1, city, district, state, pin_code, location, is_primary)
select v.org_id, 'Works (sample)', 'operating', v.line1, 'Pune', 'Pune', 'Maharashtra', v.pin,
       st_setsrid(st_makepoint(v.lng, v.lat), 4326)::geography, true
from (values
  ('01938000-0000-7000-8000-0000000000b1'::uuid, 'Plot J-100, MIDC Bhosari (sample)', '411026', 73.8478, 18.6298),
  ('01938000-0000-7000-8000-0000000000b2'::uuid, 'Plot A-20, Chakan MIDC (sample)', '410501', 73.8300, 18.7600),
  ('01938000-0000-7000-8000-0000000000b3'::uuid, 'Plot T-5, Talawade (sample)', '412114', 73.7700, 18.6800),
  ('01938000-0000-7000-8000-0000000000b4'::uuid, 'Plot R-1, Ranjangaon MIDC (sample)', '412220', 74.2400, 18.7600)
) as v(org_id, line1, pin, lng, lat)
where not exists (select 1 from branches b where b.org_id = v.org_id);

insert into supplier_profiles (org_id, supplier_type, description, contact_name, status, completeness_score, approved_at)
values
  ('01938000-0000-7000-8000-0000000000b1', 'manufacturer', 'Sample data: gear and vane pump manufacturer.', 'Sample Supplier One', 'approved', 70, now()),
  ('01938000-0000-7000-8000-0000000000b2', 'authorized_distributor', 'Sample data: distributor of centrifugal pumps and valves.', 'Sample Supplier Two', 'approved', 60, now()),
  ('01938000-0000-7000-8000-0000000000b3', 'fabricator', 'Sample data: hydraulic cylinder fabrication.', 'Sample Supplier Three', 'submitted', 40, null)
on conflict (org_id) do nothing;

insert into supplier_categories (org_id, category_id, is_primary) values
  ('01938000-0000-7000-8000-0000000000b1', '01938000-0000-7000-8000-000000000002', true),
  ('01938000-0000-7000-8000-0000000000b2', '01938000-0000-7000-8000-000000000005', true),
  ('01938000-0000-7000-8000-0000000000b2', '01938000-0000-7000-8000-000000000006', false),
  ('01938000-0000-7000-8000-0000000000b3', '01938000-0000-7000-8000-000000000003', true)
on conflict do nothing;

-- 50 sample products -----------------------------------------------------------
insert into products (supplier_org_id, category_id, name, slug, sku, sku_normalized, brand, short_description,
                      unit_code, price_type, price_min_paise, price_max_paise, price_confirmed_at, moq,
                      availability, lead_time_days_min, lead_time_days_max, status, published_at, created_by)
select
  s.org_id, s.category_id,
  format('%s %s (Sample data)', s.label, n),
  format('sample-%s-%s', s.slug, n),
  format('%s-%s', s.sku_prefix, lpad(n::text, 3, '0')),
  upper(replace(format('%s%s', s.sku_prefix, lpad(n::text, 3, '0')), '-', '')),
  'SampleBrand',
  'Sample data for local development. Not a real product.',
  'pcs',
  case when n % 3 = 0 then 'on_request'::price_type else 'range'::price_type end,
  case when n % 3 = 0 then null else (s.base_price + n * 50000)::bigint end,
  case when n % 3 = 0 then null else (s.base_price + n * 50000 + 200000)::bigint end,
  case when n % 3 = 0 then null else now() - (n || ' days')::interval end,
  1,
  case when n % 4 = 0 then 'in_stock'::availability else 'made_to_order'::availability end,
  7, 21,
  case when n % 10 = 0 then 'draft'::product_status else 'published'::product_status end,
  case when n % 10 = 0 then null else now() end,
  s.owner_id
from (values
  ('01938000-0000-7000-8000-0000000000b1'::uuid, '01938000-0000-7000-8000-000000000002'::uuid, 'Gear Pump', 'gear-pump', 'BH-GP', 1500000, '01938000-0000-7000-8000-0000000000a1'::uuid),
  ('01938000-0000-7000-8000-0000000000b2'::uuid, '01938000-0000-7000-8000-000000000005'::uuid, 'Centrifugal Pump', 'centrifugal-pump', 'CP-CF', 2500000, '01938000-0000-7000-8000-0000000000a2'::uuid),
  ('01938000-0000-7000-8000-0000000000b2'::uuid, '01938000-0000-7000-8000-000000000006'::uuid, 'Ball Valve', 'ball-valve', 'CP-BV', 300000, '01938000-0000-7000-8000-0000000000a2'::uuid),
  ('01938000-0000-7000-8000-0000000000b3'::uuid, '01938000-0000-7000-8000-000000000003'::uuid, 'Hydraulic Cylinder', 'hydraulic-cylinder', 'TF-HC', 1800000, '01938000-0000-7000-8000-0000000000a3'::uuid)
) as s(org_id, category_id, label, slug, sku_prefix, base_price, owner_id)
cross join generate_series(1, 13) as n
where s.slug <> 'hydraulic-cylinder' or n <= 11
on conflict (slug) do nothing;

-- Typed attribute values for the sample gear pumps (base units equal default units here).
insert into product_attribute_values (product_id, attribute_id, supplier_org_id, value_number, unit_code, normalized_number)
select p.id, a.id, p.supplier_org_id, v.val, a.default_unit, v.val
from products p
join attribute_definitions a on a.category_id = p.category_id
cross join lateral (
  select case a.key
    when 'displacement' then (8 + (right(p.sku_normalized, 3))::int * 2)::numeric
    when 'max_pressure' then (160 + (right(p.sku_normalized, 3))::int * 10)::numeric
    when 'flow_rate' then (12 + (right(p.sku_normalized, 3))::int * 3)::numeric
  end as val
) v
where p.slug like 'sample-gear-pump-%' and v.val is not null
on conflict do nothing;

insert into product_attribute_values (product_id, attribute_id, supplier_org_id, value_enum)
select p.id, a.id, p.supplier_org_id, case when (right(p.sku_normalized, 3))::int % 2 = 0 then 'gear' else 'vane' end
from products p join attribute_definitions a on a.category_id = p.category_id and a.key = 'pump_type'
where p.slug like 'sample-gear-pump-%'
on conflict do nothing;
