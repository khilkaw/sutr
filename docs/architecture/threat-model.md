# Threat model (STRIDE), Phase 1 baseline

Status: Phase 1 draft (delivery plan 5.3 asks for a STRIDE model per module in Phase 1). Update it whenever a module
changes materially; the PR template's security checklist links here.

## Assets

1. Buyer RFQs, specifications and drawings (commercially confidential).
2. Supplier quotations and prices (confidential from competitors).
3. Personal data: names, phone numbers, emails, addresses (DPDP).
4. Verification documents (GST certificates, registrations).
5. Trust signals: verification statuses, moderation decisions, response metrics.
6. Platform credentials: Supabase service-role key, hook secrets, provider API keys.

## Trust boundaries

Browser to Next.js; Next.js to API; API to Postgres (role switch to `authenticated`); Supabase Auth hooks to API and
Postgres; pg_cron to API job endpoints; API to third parties (SMS, email, FCM); browser to Storage via signed URLs;
browser to Realtime.

## Threats and mitigations by module

| Module | STRIDE | Threat | Mitigation (where specified) |
|---|---|---|---|
| Identity | S | OTP brute force or SIM-swap account takeover | OTP limits and CAPTCHA (ADR 007); session revoke-all; notify on new device sign-in (Sprint 1) |
| Identity | S | Forged or replayed JWT | asymmetric keys verified with JWKS; `aud`, `iss`, `exp` checked; 15-minute access tokens (ADR 007) |
| Identity | I | Access token stolen via XSS (token readable by JS for Realtime) | strict CSP with nonces, no `dangerouslySetInnerHTML`, short token life, refresh rotation (ADR 007, plan 5.1) |
| Identity | R | User denies changing consent | append-only `consent_records` with notice version and IP |
| Organizations | E | Member promotes self to owner or joins another org by editing ids | membership writes only through API with checks; no RLS write policy on members; ids from token (ADR 004, 008) |
| Organizations | S | Invitation token reused or guessed | 32-byte random token, stored hashed, expires in 7 days, bound to email/phone |
| Supplier / Verification | T | Supplier sets own verification to "verified" | no update policy on `verification_cases` for users; admin-only via audited endpoint |
| Supplier / Verification | I | Verification documents leak | private bucket, 5-minute signed URLs, admin views audited (ADR 012) |
| Supplier / Verification | S | Fake supplier impersonates a real company | layered verification statuses with source and date; GSTIN checksum and optional lookup; manual approval of profiles in pilot |
| Catalogue | T | Supplier publishes without moderation | `status` transitions restricted by trigger; first 5 products always moderated |
| Catalogue | I | Unpublished product or suspended supplier shown publicly | search document `is_visible` computed from product, profile and org status; tests in Sprint 4 |
| Search | D | Expensive queries (huge radius, many facets) | allowlisted facets, bounded radius and page size, statement timeout 3 s for search role, rate limits |
| Search | I | Scraping supplier contacts | contacts not in search results; shown only per consent and to signed-in users; rate limits and bot rules |
| RFQ | I | Non-recipient supplier reads an RFQ or drawing | recipient row is the grant (RLS + policy); attachments via policy-checked signed URLs; 404 for non-recipients |
| RFQ | I | Buyer phone exposed to all recipients | `share_buyer_phone` false by default; contact fields returned only when shared |
| RFQ | S / D | Fake or spam RFQs to harvest quotes or flood suppliers | first RFQ manual review; 15-recipient cap; per-org rate limits; abuse rules (plan 5.1) |
| RFQ | T | Illegal state change (award after cancel) | single transition function with allowed-transition table; no direct update policy |
| Quotation | I | Supplier sees competitor prices or identities | RLS on `supplier_org_id`; recipients get only the invited and quoted counts (founder decision), computed by a `security definer` function that returns two integers; never names, prices or ranks; tests (Scenario F) |
| Quotation | T | Terms changed after submission | frozen revisions enforced by trigger; revisions kept |
| Quotation | T | Client sends manipulated totals | totals computed on server only (ADR 011) |
| Quotation | R | Supplier denies quoting a price | immutable revision with `created_by`, timestamps, audit event |
| Communication | I | Admin or other org reads private chat | participants-only RLS; admin access only via report, audited |
| Communication | D | Message spam, harassment | rate limits, block, report queue |
| Files | T / E | Malware or polyglot files uploaded | quarantine, magic-byte check, malware scan, image re-encode, `attachment` disposition (ADR 012) |
| Files | I | Bucket path guessing | private buckets with no user policies; signed URLs only |
| Notifications | I | Notification content leaks private data via SMS or push previews | templates contain no prices or specs; link to app instead |
| Jobs / hooks | S | Attacker calls `/internal/*` | secrets from Vault, constant-time compare, hook signature verification; not reachable without the secret |
| Jobs | D | Poison message blocks a queue | DLQ after 5 reads; per-queue isolation (ADR 005) |
| Admin | E | Stolen admin account | TOTP MFA (`aal2`) required; admin actions audited with reason; separate role guard |
| Platform | I | Service-role key leaked | only in Vercel server env and CI secrets; rotated every 90 days; gitleaks in CI |
| Platform | R | Missing evidence after incident | append-only audit log written in the same transaction; request ids across web, API and jobs |
| Realtime | I | Subscribing to another org's channel | Realtime Authorization policies; thin payloads, refetch through API (ADR 010) |

## Out of scope for the pilot (tracked)

Payments and settlement threats (Phase 8), native app threats, SSO.
