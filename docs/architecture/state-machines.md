# RFQ and quotation state machines

Status: Phase 1 draft. Delivery plan 0.3 asks for these on paper in Phase 0; this draft is offered as the starting point
so the schema and endpoint inventory can be reviewed against it. Each machine is implemented in Sprint 5 as one
transition service with an allowed-transition table, actor checks, an audit event and outbox side effects. Any
transition not listed here is rejected with `RFQ_INVALID_TRANSITION` / `QUOTATION_INVALID_TRANSITION`.

## RFQ

Meaning of the business plan's statuses (confirmed by the founder, 2026-12-05): **open** means submitted by the buyer but not yet distributed (waiting
for first-RFQ manual review, delivery plan 0.4); **sent** means distributed to recipients.

```mermaid
stateDiagram-v2
  [*] --> draft
  draft --> open: buyer submits
  open --> sent: distribution job (auto, or after ops review)
  open --> cancelled: ops rejects (spam) / buyer cancels
  sent --> partially_quoted: first quotation submitted
  partially_quoted --> fully_quoted: every non-declined recipient has quoted
  sent --> expired: deadline passed, zero quotations
  partially_quoted --> under_evaluation: deadline passed / buyer starts evaluation
  fully_quoted --> under_evaluation: buyer starts evaluation / deadline passed
  under_evaluation --> shortlisted: buyer shortlists at least one quotation
  partially_quoted --> shortlisted: buyer shortlists
  fully_quoted --> shortlisted: buyer shortlists
  under_evaluation --> awarded: buyer awards
  shortlisted --> awarded: buyer awards
  partially_quoted --> awarded: buyer awards early
  fully_quoted --> awarded: buyer awards
  awarded --> closed: order recorded / buyer closes
  under_evaluation --> closed: buyer closes without award (reason)
  shortlisted --> closed: buyer closes without award (reason)
  draft --> cancelled: buyer deletes/cancels
  sent --> cancelled: buyer cancels (reason)
  partially_quoted --> cancelled: buyer cancels (reason)
  fully_quoted --> cancelled: buyer cancels (reason)
  under_evaluation --> cancelled: buyer cancels (reason)
  shortlisted --> cancelled: buyer cancels (reason)
  closed --> [*]
  cancelled --> [*]
  expired --> [*]
```

| From | To | Actor | Guard | Side effects |
|---|---|---|---|---|
| draft | open | buyer (owner, admin, buyer_member) | 1+ items with quantity and unit; 1 to 15 recipients; quote deadline in the future (at least 24 h, configurable); attachments clean; rate limit | number allocated (`RFQ-YYYY-NNNNNN`); `needs_review` set for a buyer org's first RFQ; audit; enqueue `rfq_distribution` unless `needs_review` |
| open | sent | system (distribution job) or ops admin | not `needs_review`, or ops approved | recipients `notified_at`; notifications to each recipient org's supplier members (in-app, email, SMS if consented); Realtime `org:{supplier}` |
| open | cancelled | ops admin (spam) or buyer | reason required | audit; notify buyer if ops |
| sent | partially_quoted | system | first quotation submitted | Realtime `rfq:{id}:buyer` |
| partially_quoted | fully_quoted | system | all recipients not `declined` have a submitted quotation | notify buyer |
| sent | expired | system (expiry job, idempotent) | `quote_deadline < now()` and zero submitted quotations | notify buyer with "extend and resend" suggestion |
| partially_quoted / fully_quoted | under_evaluation | buyer, or system at deadline | at least one submitted quotation | suppliers can no longer submit or revise |
| partially_quoted / fully_quoted / under_evaluation | shortlisted | buyer | at least one quotation shortlisted | notify shortlisted supplier (optional, buyer setting) |
| partially_quoted / fully_quoted / under_evaluation / shortlisted | awarded | buyer (owner, admin, buyer_member; finance_approver later) | target quotation submitted and not expired or withdrawn | `awarded_quotation_id` set; quotation `awarded`; others stay as they are unless buyer chooses "reject others"; audit `rfq.awarded`; notify winner (and others if chosen) |
| awarded | closed | buyer, or system when an order is recorded | none | audit |
| under_evaluation / shortlisted | closed | buyer | `closure_reason` required | notify recipients that the RFQ closed without award |
| any of draft, sent, partially_quoted, fully_quoted, under_evaluation, shortlisted | cancelled | buyer | `closure_reason` required (except draft) | notify recipients (not for draft); open quotations become `expired` |

Deadline changes: the buyer may extend `quote_deadline` while the RFQ is `sent`, `partially_quoted` or `fully_quoted`
(not a status change; audited; recipients notified). An `expired` RFQ can be duplicated into a new draft.

Recipient status (per supplier, `rfq_recipients.status`): `invited -> viewed -> accepted | declined`; `accepted -> quoted`
when a quotation is submitted; `quoted -> withdrawn` if the quotation is withdrawn. A supplier can quote without an
explicit accept (submit implies accept).

## Quotation

```mermaid
stateDiagram-v2
  [*] --> draft: supplier starts quote
  draft --> submitted: supplier submits revision 1
  submitted --> viewed: buyer opens
  submitted --> revised: supplier submits revision n+1
  viewed --> revised: supplier submits revision n+1
  revised --> viewed: buyer opens new revision
  submitted --> shortlisted: buyer
  viewed --> shortlisted: buyer
  revised --> shortlisted: buyer
  submitted --> rejected: buyer (reason)
  viewed --> rejected: buyer (reason)
  revised --> rejected: buyer (reason)
  shortlisted --> rejected: buyer (reason)
  shortlisted --> awarded: buyer awards RFQ
  viewed --> awarded: buyer awards RFQ
  submitted --> awarded: buyer awards RFQ
  revised --> awarded: buyer awards RFQ
  submitted --> withdrawn: supplier
  viewed --> withdrawn: supplier
  revised --> withdrawn: supplier
  shortlisted --> withdrawn: supplier
  submitted --> expired: valid_until passed / RFQ cancelled
  viewed --> expired: valid_until passed / RFQ cancelled
  revised --> expired: valid_until passed / RFQ cancelled
  shortlisted --> expired: valid_until passed / RFQ cancelled
  awarded --> [*]
  rejected --> [*]
  withdrawn --> [*]
  expired --> [*]
```

| From | To | Actor | Guard | Side effects |
|---|---|---|---|---|
| (none) | draft | supplier (owner, admin, supplier_member) | org is a recipient; RFQ in `sent`, `partially_quoted` or `fully_quoted` | quotation row + revision 0 (`is_draft = true`) |
| draft | submitted | supplier | every RFQ line answered (price or "not quoted" with exception); validity in the future; deadline not passed; attachments clean | revision frozen; totals recomputed on server; number `QT-YYYY-NNNNNN`; recipient `quoted`; RFQ maybe `partially_quoted` / `fully_quoted`; notify buyer; Realtime |
| submitted / viewed / revised | revised | supplier | RFQ not yet `under_evaluation` (or buyer requested a revision); new draft revision completed | new frozen revision n+1; previous kept; notify buyer "quotation revised" |
| submitted / revised | viewed | system | buyer member opens the quotation | `buyer_viewed_at`; visible to supplier |
| submitted / viewed / revised | shortlisted | buyer | RFQ not closed | optional notify |
| submitted / viewed / revised / shortlisted | rejected | buyer | reason required | notify supplier with reason category (free text optional) |
| submitted / viewed / revised / shortlisted | awarded | system, as part of the RFQ award | only one quotation per RFQ | see RFQ award |
| submitted / viewed / revised / shortlisted | withdrawn | supplier (owner, admin) | not awarded | recipient `withdrawn`; notify buyer |
| non-final | expired | system | `valid_until < now()` or RFQ cancelled | notify supplier |

Rules that hold in every state:

- Submitted revisions are never modified (trigger). Comparison always shows the current revision and a link to history.
- Totals are computed only by the server from line items (ADR 011).
- A supplier never sees other suppliers' identities, quotations, prices or terms.
- **Competition counts (founder decision, 2026-12-05):** once an RFQ is distributed, each recipient supplier sees two
  numbers: how many suppliers received the RFQ, and how many have submitted a quotation so far. The aim is to
  encourage competitive quotes. Counts only, never names, prices, ranks or "lowest quote" hints. The counts update
  live (Realtime event `rfq.counts_updated` on `org:{supplierOrgId}`) and stop changing once the RFQ leaves the
  quoting states.
