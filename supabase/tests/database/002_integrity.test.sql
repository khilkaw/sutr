begin;
select plan(7);

-- UUIDv7 ids are version 7 and time-ordered.
select is(substr(app.uuidv7()::text, 15, 1), '7', 'uuidv7 has version 7');
create temp table _ids as select app.uuidv7() as first;
select pg_sleep(0.005);
select ok((select first from _ids) < app.uuidv7(), 'uuidv7 values from different milliseconds sort by creation time');

select matches(app.next_document_number('QT'), '^QT-\d{4}-\d{6}$', 'document numbers have the display format');

-- Submitted quotation revisions are frozen.
insert into app.rfqs (id, number, buyer_org_id, created_by, title, delivery_city, delivery_state, delivery_pin_code,
                      quote_deadline, status)
values ('01938000-0000-7000-8000-0000000000c1', 'RFQ-TEST-1', '01938000-0000-7000-8000-0000000000b4',
        '01938000-0000-7000-8000-0000000000a4', 'Test RFQ', 'Pune', 'Maharashtra', '411026', now() + interval '3 days', 'sent');
insert into app.rfq_items (id, rfq_id, buyer_org_id, line_no, description, quantity, unit_code)
values ('01938000-0000-7000-8000-0000000000c2', '01938000-0000-7000-8000-0000000000c1',
        '01938000-0000-7000-8000-0000000000b4', 1, 'Gear pump', 2, 'pcs');
insert into app.rfq_recipients (rfq_id, buyer_org_id, supplier_org_id, source)
values ('01938000-0000-7000-8000-0000000000c1', '01938000-0000-7000-8000-0000000000b4',
        '01938000-0000-7000-8000-0000000000b1', 'buyer_selected'),
       ('01938000-0000-7000-8000-0000000000c1', '01938000-0000-7000-8000-0000000000b4',
        '01938000-0000-7000-8000-0000000000b2', 'buyer_selected');
insert into app.quotations (id, number, rfq_id, buyer_org_id, supplier_org_id, status, current_revision_no)
values ('01938000-0000-7000-8000-0000000000c3', 'QT-TEST-1', '01938000-0000-7000-8000-0000000000c1',
        '01938000-0000-7000-8000-0000000000b4', '01938000-0000-7000-8000-0000000000b1', 'submitted', 1);
insert into app.quotation_revisions (id, quotation_id, buyer_org_id, supplier_org_id, revision_no, is_draft, created_by)
values ('01938000-0000-7000-8000-0000000000c4', '01938000-0000-7000-8000-0000000000c3',
        '01938000-0000-7000-8000-0000000000b4', '01938000-0000-7000-8000-0000000000b1', 1, false,
        '01938000-0000-7000-8000-0000000000a1');

select throws_ok(
  $$update app.quotation_revisions set total_paise = 1 where id = '01938000-0000-7000-8000-0000000000c4'$$,
  'P0001', 'submitted quotation revisions cannot be changed', 'submitted revisions cannot be edited');

select throws_ok(
  $$insert into app.quotation_items (revision_id, buyer_org_id, supplier_org_id, rfq_item_id, quantity, unit_code,
                                     unit_price_paise, tax_rate_bps, line_total_paise)
    values ('01938000-0000-7000-8000-0000000000c4', '01938000-0000-7000-8000-0000000000b4',
            '01938000-0000-7000-8000-0000000000b1', '01938000-0000-7000-8000-0000000000c2', 1, 'pcs', 100, 1800, 118)$$,
  'P0001', 'items of a submitted quotation revision cannot be changed', 'cannot add items to a submitted revision');

-- Competition counts (founder decision): recipients see counts; non-recipients get nothing.
set local role authenticated;
select set_config('request.jwt.claims', json_build_object(
  'sub', '01938000-0000-7000-8000-0000000000a2', 'role', 'authenticated',
  'active_org_id', '01938000-0000-7000-8000-0000000000b2')::text, true);
select results_eq(
  $$select recipient_count, quoted_count from app.rfq_competition_counts('01938000-0000-7000-8000-0000000000c1')$$,
  $$values (2, 1)$$, 'a recipient sees how many suppliers got the RFQ and how many quoted');

select set_config('request.jwt.claims', json_build_object(
  'sub', '01938000-0000-7000-8000-0000000000a3', 'role', 'authenticated',
  'active_org_id', '01938000-0000-7000-8000-0000000000b3')::text, true);
select throws_ok(
  $$select * from app.rfq_competition_counts('01938000-0000-7000-8000-0000000000c1')$$,
  'P0002', null, 'a non-recipient cannot read competition counts');
reset role;

select * from finish();
rollback;
