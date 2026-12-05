-- Database tests (pgTAP), run by `supabase test db` locally and in CI.
begin;
select plan(13);

-- Every table in app has RLS enabled and forced (ADR 004).
select is(
  (select count(*)::int from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'app' and c.relkind = 'r' and not (c.relrowsecurity and c.relforcerowsecurity)),
  0, 'every app table has RLS enabled and forced');

select is(
  (select count(*)::int from pg_namespace n where n.nspname = 'app'
     and has_schema_privilege('anon', n.oid, 'USAGE')),
  0, 'anon has no access to the app schema');

-- Act as the sample supplier 1 owner with active org b1.
set local role authenticated;
select set_config('request.jwt.claims', json_build_object(
  'sub', '01938000-0000-7000-8000-0000000000a1', 'role', 'authenticated',
  'active_org_id', '01938000-0000-7000-8000-0000000000b1')::text, true);

select results_eq(
  'select slug from app.organizations order by slug',
  $$values ('sample-bhosari-hydraulics')$$,
  'a member sees only their own organization');

select is_empty(
  $$select 1 from app.organization_members where org_id = '01938000-0000-7000-8000-0000000000b2'$$,
  'cannot read another org''s members');

select throws_ok(
  $$insert into app.organization_members (org_id, user_id, roles)
    values ('01938000-0000-7000-8000-0000000000b2', '01938000-0000-7000-8000-0000000000a1', '{owner}')$$,
  '42501', null, 'cannot add yourself to another organization');

select throws_ok(
  $$update app.users set active_org_id = '01938000-0000-7000-8000-0000000000b2'
    where id = '01938000-0000-7000-8000-0000000000a1'$$,
  '42501', null, 'cannot point active_org_id at another org directly');

select is(
  (select count(*)::int from app.users), 1, 'users see only their own profile row');

select is_empty('select 1 from app.products', 'products stay closed until the catalogue sprint adds policies');

select is(
  (select count(*)::int from app.categories) > 0, true, 'reference data is readable');

-- Forged claims for an org the user does not belong to give nothing.
select set_config('request.jwt.claims', json_build_object(
  'sub', '01938000-0000-7000-8000-0000000000a1', 'role', 'authenticated',
  'active_org_id', '01938000-0000-7000-8000-0000000000b2')::text, true);

select is(app.in_active_org('01938000-0000-7000-8000-0000000000b2'), false,
  'a forged active_org_id does not grant membership');
select is_empty(
  $$select 1 from app.branches where org_id = '01938000-0000-7000-8000-0000000000b2'$$,
  'forged claims cannot read another org''s branches');

reset role;

-- Removing a membership takes effect immediately, even with an unexpired token.
update app.organization_members set status = 'removed'
where org_id = '01938000-0000-7000-8000-0000000000b1' and user_id = '01938000-0000-7000-8000-0000000000a1';
set local role authenticated;
select set_config('request.jwt.claims', json_build_object(
  'sub', '01938000-0000-7000-8000-0000000000a1', 'role', 'authenticated',
  'active_org_id', '01938000-0000-7000-8000-0000000000b1')::text, true);
select is_empty('select 1 from app.organizations', 'a removed member loses access at once');
reset role;

select throws_ok(
  $$select app.enqueue('maintenance', '{"task":"x"}')$$,
  'P0001', 'job payload needs an event_key for idempotency', 'jobs must carry an event_key');

select * from finish();
rollback;
