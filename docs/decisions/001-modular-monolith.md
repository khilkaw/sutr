# ADR 001: Modular monolith; no microservices

- Status: Accepted (founder, 2026-12-05, PR 1)
- Date: 2026-12-05
- Deciders: Akhil Kawle (founder), engineering lead (to be named)
- Plan reference: delivery plan 1.1 and 1.2; business plan 7.1, section 19 items 12 and 22

## Context

A team of 3 to 4 engineers working with coding agents has to reach a Pune pilot in about 20 weeks. The domain
(identity, organizations, suppliers, verification, catalogue, search, RFQ, quotations, communication) is tightly
connected: one RFQ award touches RFQ, quotation, notification, audit and later orders. Distributed transactions and
service-to-service auth would cost more than they return at pilot scale (tens of suppliers, hundreds of RFQs).

## Decision

- One NestJS application (`apps/api`) holds all business logic, split into NestJS modules that match the module list
  in `docs/architecture/overview.md`.
- Each module owns its tables, exposes a service interface (an exported provider), and never reads or writes another
  module's tables directly. Cross-module calls go through the owning module's service, or through the outbox
  (ADR 005) when the work is asynchronous.
- Module boundaries are enforced in CI with an import rule (eslint `no-restricted-imports` / dependency-cruiser):
  `modules/<a>/**` may import only `modules/<b>/index.ts` of another module.
- One Next.js application (`apps/web`) holds the public site, the buyer and supplier workspaces and the admin console
  under `/admin`. It never holds business rules; it calls the API.
- An optional `apps/worker` (ADR 014) reuses the same NestJS modules for long jobs. It is the same codebase, not a service.

## Consequences

- One deploy, one database, one set of migrations; local development is one command.
- Discipline is needed to keep module boundaries; the lint rule and code review carry it.
- A module can later be extracted if the data says so, because it already has a service interface and owns its tables.

## Alternatives considered

- Microservices per domain: rejected by the business plan; too much infrastructure for the team size.
- Next.js server actions only: fast to start but couples rules to React and gives no clean place for jobs and the
  admin API (business plan 7.2, "Backend choice").

## Revisit when

A single module needs an independent scaling profile or release cadence that the monolith cannot give, measured in
production (for example search traffic that dominates function invocations), or the team grows past about 10 engineers.
