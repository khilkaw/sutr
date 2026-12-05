-- Helper functions used by RLS policies and the API, plus integrity triggers (ADR 004, 005, 007, 013).
-- Security definer functions run as the migration owner (postgres, which bypasses RLS) with an
-- empty search_path, so they can read membership tables without recursive policy checks.

set search_path = '';

-- ---------------------------------------------------------------------------
-- Caller identity (reads request.jwt.claims set by the API per request, ADR 004)
-- ---------------------------------------------------------------------------

create or replace function app.current_user_id()
returns uuid language sql stable set search_path = ''
as $$ select auth.uid() $$;

create or replace function app.active_org_id()
returns uuid language sql stable set search_path = ''
as $$
  select case
    when (auth.jwt() ->> 'active_org_id') ~ '^[0-9a-fA-F-]{36}$' then (auth.jwt() ->> 'active_org_id')::uuid
  end
$$;

create or replace function app.is_member(p_org uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1
    from app.organization_members m
    join app.organizations o on o.id = m.org_id
    where m.org_id = p_org and m.user_id = auth.uid() and m.status = 'active' and o.status = 'active'
  )
$$;

create or replace function app.in_active_org(p_org uuid)
returns boolean language sql stable security definer set search_path = ''
as $$ select p_org is not null and p_org = app.active_org_id() and app.is_member(p_org) $$;

create or replace function app.has_org_role(p_org uuid, p_roles app.org_role[])
returns boolean language sql stable security definer set search_path = ''
as $$
  select app.in_active_org(p_org) and exists (
    select 1 from app.organization_members m
    where m.org_id = p_org and m.user_id = auth.uid() and m.status = 'active' and m.roles && p_roles
  )
$$;

create or replace function app.is_platform_admin()
returns boolean language sql stable security definer set search_path = ''
as $$
  select coalesce(auth.jwt() ->> 'aal', '') = 'aal2'
    and exists (select 1 from app.platform_admins a where a.user_id = auth.uid())
$$;

create or replace function app.is_rfq_recipient(p_rfq uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from app.rfq_recipients r
    where r.rfq_id = p_rfq and r.supplier_org_id = app.active_org_id()
  ) and app.is_member(app.active_org_id())
$$;

create or replace function app.is_conversation_participant(p_conversation uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from app.conversation_participants p
    where p.conversation_id = p_conversation and p.org_id = app.active_org_id() and not p.is_blocked
  ) and app.is_member(app.active_org_id())
$$;

-- Founder decision 2026-12-05: recipients see how many suppliers got the RFQ and how many quoted.
-- Counts only; never names, prices or ranks.
create or replace function app.rfq_competition_counts(p_rfq uuid, out recipient_count integer, out quoted_count integer)
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not (app.is_rfq_recipient(p_rfq)
          or exists (select 1 from app.rfqs r where r.id = p_rfq and app.in_active_org(r.buyer_org_id))) then
    raise exception 'not found' using errcode = 'P0002';
  end if;
  select count(*)::int,
         count(*) filter (where exists (
           select 1 from app.quotations q
           where q.rfq_id = p_rfq and q.supplier_org_id = r.supplier_org_id and q.current_revision_no > 0
             and q.status not in ('draft', 'withdrawn')
         ))::int
    into recipient_count, quoted_count
  from app.rfq_recipients r
  where r.rfq_id = p_rfq;
end;
$$;

revoke all on function app.is_member(uuid), app.in_active_org(uuid), app.has_org_role(uuid, app.org_role[]),
  app.is_platform_admin(), app.is_rfq_recipient(uuid), app.is_conversation_participant(uuid),
  app.rfq_competition_counts(uuid) from public, anon;
grant execute on function app.current_user_id(), app.active_org_id(), app.is_member(uuid),
  app.in_active_org(uuid), app.has_org_role(uuid, app.org_role[]), app.is_platform_admin(),
  app.is_rfq_recipient(uuid), app.is_conversation_participant(uuid), app.rfq_competition_counts(uuid)
  to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Auth integration (ADR 007)
-- ---------------------------------------------------------------------------

-- Create the app.users profile row when Supabase Auth creates a user.
create or replace function app.handle_new_auth_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into app.users (id, email, phone_e164)
  values (new.id, new.email, case when new.phone is not null and new.phone <> '' then '+' || ltrim(new.phone, '+') end)
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function app.handle_new_auth_user();

-- Custom access token hook: adds active_org_id (only for an active membership) and platform_role.
-- Org roles are deliberately not in the token so role changes apply immediately (ADR 007).
create or replace function app.custom_access_token_hook(event jsonb)
returns jsonb language plpgsql stable security definer set search_path = ''
as $$
declare
  v_user uuid := (event ->> 'user_id')::uuid;
  v_claims jsonb := coalesce(event -> 'claims', '{}'::jsonb);
  v_org uuid;
  v_platform text;
begin
  select u.active_org_id into v_org
  from app.users u
  join app.organization_members m on m.org_id = u.active_org_id and m.user_id = u.id and m.status = 'active'
  join app.organizations o on o.id = m.org_id and o.status = 'active'
  where u.id = v_user;

  select a.role::text into v_platform from app.platform_admins a where a.user_id = v_user;

  v_claims := v_claims
    || jsonb_build_object('active_org_id', v_org)
    || jsonb_build_object('platform_role', v_platform);
  return jsonb_set(event, '{claims}', v_claims);
end;
$$;

grant usage on schema app to supabase_auth_admin;
grant execute on function app.custom_access_token_hook(jsonb) to supabase_auth_admin;
revoke execute on function app.custom_access_token_hook(jsonb) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Integrity triggers
-- ---------------------------------------------------------------------------

-- Keep updated_at honest for writes that do not come through Prisma.
create or replace function app.touch_updated_at()
returns trigger language plpgsql set search_path = ''
as $$ begin new.updated_at := now(); return new; end; $$;

do $$
declare t record;
begin
  for t in
    select c.table_name from information_schema.columns c
    where c.table_schema = 'app' and c.column_name = 'updated_at'
  loop
    execute format(
      'create trigger touch_updated_at before update on app.%I for each row execute function app.touch_updated_at()',
      t.table_name);
  end loop;
end;
$$;

-- Submitted quotation revisions and their items are immutable (data-model.md).
create or replace function app.freeze_submitted_revision()
returns trigger language plpgsql set search_path = ''
as $$
declare v_draft boolean;
begin
  if tg_table_name = 'quotation_revisions' then
    if old.is_draft = false then
      raise exception 'submitted quotation revisions cannot be changed' using errcode = 'P0001';
    end if;
    return case when tg_op = 'DELETE' then old else new end;
  end if;
  select r.is_draft into v_draft from app.quotation_revisions r
  where r.id = coalesce(old.revision_id, new.revision_id);
  if v_draft = false then
    raise exception 'items of a submitted quotation revision cannot be changed' using errcode = 'P0001';
  end if;
  return case when tg_op = 'DELETE' then old else new end;
end;
$$;

create trigger freeze_submitted_revision before update or delete on app.quotation_revisions
  for each row execute function app.freeze_submitted_revision();
create trigger freeze_submitted_items before insert or update or delete on app.quotation_items
  for each row execute function app.freeze_submitted_revision();
create trigger freeze_submitted_attachments before insert or update or delete on app.quotation_attachments
  for each row execute function app.freeze_submitted_revision();

-- Audit events are append-only. The retention job deletes old rows as service_role.
create or replace function app.audit_events_append_only()
returns trigger language plpgsql set search_path = ''
as $$ begin raise exception 'audit_events is append-only' using errcode = 'P0001'; end; $$;

create trigger audit_events_no_update before update on app.audit_events
  for each row execute function app.audit_events_append_only();

create or replace function app.write_audit(
  p_action text, p_target_type text, p_target_id uuid, p_org_id uuid default null,
  p_before jsonb default null, p_after jsonb default null, p_reason text default null
) returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_id uuid;
begin
  insert into app.audit_events (actor_id, actor_org_id, is_platform_admin, org_id, action, target_type, target_id,
                                before, after, reason, request_id)
  values (auth.uid(), app.active_org_id(), app.is_platform_admin(), p_org_id, p_action, p_target_type, p_target_id,
          p_before, p_after, p_reason, nullif(current_setting('app.request_id', true), ''))
  returning id into v_id;
  return v_id;
end;
$$;
revoke all on function app.write_audit(text, text, uuid, uuid, jsonb, jsonb, text) from public, anon;
grant execute on function app.write_audit(text, text, uuid, uuid, jsonb, jsonb, text) to authenticated, service_role;

-- Human document numbers: RFQ-2027-000123 (ADR 013).
create or replace function app.next_document_number(p_kind text)
returns text language plpgsql security definer set search_path = ''
as $$
declare
  v_year int := extract(year from now() at time zone 'Asia/Kolkata')::int;
  v_value int;
begin
  if p_kind not in ('RFQ', 'QT', 'PO') then
    raise exception 'unknown document kind %', p_kind;
  end if;
  insert into app.document_counters (kind, year, last_value) values (p_kind, v_year, 1)
  on conflict (kind, year) do update set last_value = app.document_counters.last_value + 1
  returning last_value into v_value;
  return format('%s-%s-%s', p_kind, v_year, lpad(v_value::text, 6, '0'));
end;
$$;
revoke all on function app.next_document_number(text) from public, anon;
grant execute on function app.next_document_number(text) to authenticated, service_role;
