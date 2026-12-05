-- Row-Level Security baseline (ADR 004, docs/architecture/rls-policies.md).
--
-- Every table in `app` has RLS enabled and forced, so a table without a policy is closed to the
-- `authenticated` role. This migration adds the policies the foundation needs (identity,
-- organizations, reference data, own notifications and preferences). Each module adds its own
-- policies, with tests, in the sprint that builds it.

set search_path = '';

do $$
declare t record;
begin
  for t in select tablename from pg_tables where schemaname = 'app' loop
    execute format('alter table app.%I enable row level security', t.tablename);
    execute format('alter table app.%I force row level security', t.tablename);
  end loop;
end;
$$;

-- Privileges. RLS decides which rows; grants decide which operations are possible at all.
grant select, insert, update, delete on all tables in schema app to authenticated;
grant all on all tables in schema app to service_role;
alter default privileges in schema app grant select, insert, update, delete on tables to authenticated;
alter default privileges in schema app grant all on tables to service_role;
grant usage, select on all sequences in schema app to authenticated, service_role;

-- Columns users must never set directly.
revoke update on app.users from authenticated;
grant update (full_name, designation, locale, timezone) on app.users to authenticated;
revoke insert, update, delete on app.audit_events, app.document_counters, app.rate_limit_buckets,
  app.platform_admins, app.notification_deliveries, app.organization_members from authenticated;
revoke update, delete on app.consent_records from authenticated;
revoke update on app.notifications from authenticated;
grant update (read_at) on app.notifications to authenticated;
revoke update on app.organizations from authenticated;
grant update (legal_name, display_name, website, cin_or_llpin, udyam_number, gstin) on app.organizations to authenticated;

-- Identity -------------------------------------------------------------------

create policy users_select_own on app.users for select to authenticated
  using (id = (select auth.uid()));
create policy users_update_own on app.users for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy platform_admins_select_own on app.platform_admins for select to authenticated
  using (user_id = (select auth.uid()));

create policy consent_records_select_own on app.consent_records for select to authenticated
  using (user_id = (select auth.uid()));
create policy consent_records_insert_own on app.consent_records for insert to authenticated
  with check (user_id = (select auth.uid()));

create policy push_devices_own on app.push_devices for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- Organizations --------------------------------------------------------------

create policy organizations_select_member on app.organizations for select to authenticated
  using ((select app.is_member(id)));
create policy organizations_update_admin on app.organizations for update to authenticated
  using ((select app.has_org_role(id, '{owner,admin}'))) with check ((select app.has_org_role(id, '{owner,admin}')));

create policy organization_members_select on app.organization_members for select to authenticated
  using (user_id = (select auth.uid()) or (select app.in_active_org(org_id)));

create policy invitations_admin on app.invitations for select to authenticated
  using ((select app.has_org_role(org_id, '{owner,admin}')));
create policy invitations_insert_admin on app.invitations for insert to authenticated
  with check ((select app.has_org_role(org_id, '{owner,admin}')));
create policy invitations_update_admin on app.invitations for update to authenticated
  using ((select app.has_org_role(org_id, '{owner,admin}'))) with check ((select app.has_org_role(org_id, '{owner,admin}')));

create policy branches_select on app.branches for select to authenticated
  using ((select app.in_active_org(org_id)));
create policy branches_write on app.branches for insert to authenticated
  with check ((select app.has_org_role(org_id, '{owner,admin,buyer_member,supplier_member}')));
create policy branches_update on app.branches for update to authenticated
  using ((select app.has_org_role(org_id, '{owner,admin,buyer_member,supplier_member}')))
  with check ((select app.has_org_role(org_id, '{owner,admin,buyer_member,supplier_member}')));
create policy branches_delete on app.branches for delete to authenticated
  using ((select app.has_org_role(org_id, '{owner,admin}')));

-- Reference data: readable by any signed-in user; written by admins through service_role.

create policy categories_read on app.categories for select to authenticated using (true);
create policy units_read on app.units for select to authenticated using (true);
create policy attribute_definitions_read on app.attribute_definitions for select to authenticated using (true);
create policy search_synonyms_read on app.search_synonyms for select to authenticated using (true);
create policy feature_flags_read on app.feature_flags for select to authenticated using (true);

-- Search: visible documents for everyone signed in, plus a supplier's own rows.
create policy product_search_documents_read on app.product_search_documents for select to authenticated
  using (is_visible or (select app.in_active_org(supplier_org_id)));
create policy product_search_numbers_read on app.product_search_numbers for select to authenticated
  using (exists (
    select 1 from app.product_search_documents d
    where d.product_id = product_search_numbers.product_id
      and (d.is_visible or (select app.in_active_org(d.supplier_org_id)))
  ));

-- Notifications and preferences: own rows only.
create policy notifications_select_own on app.notifications for select to authenticated
  using (user_id = (select auth.uid()));
create policy notifications_update_own on app.notifications for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy notification_preferences_own on app.notification_preferences for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- Audit: owners and admins read their org's events.
create policy audit_events_select_admin on app.audit_events for select to authenticated
  using (org_id is not null and (select app.has_org_role(org_id, '{owner,admin}')));
