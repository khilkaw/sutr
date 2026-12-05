# ADR 008: RBAC permission strings plus ownership policies

- Status: Accepted (founder, 2026-12-05, PR 1)
- Date: 2026-12-05
- Deciders: Akhil Kawle (founder), engineering lead (to be named)
- Plan reference: delivery plan 1.3 (ADR 008); business plan 5.1 (roles, authorization)

## Context

The business plan defines platform roles and organization roles, and rules such as "a supplier may read an RFQ only if
it is a recipient". These rules must live in one place, be testable, and never trust ids or roles from the browser.

## Decision

1. `packages/permissions` exports:
   - permission strings in `resource:action` form, for example `rfq:create`, `rfq:read`, `rfq:award`,
     `quotation:submit`, `org:members:manage`, `admin:verification:decide`;
   - a role map from each `OrgRole` and `PlatformRole` to its permissions (see
     `docs/api/endpoint-inventory.md`, "Role to permission map");
   - capability gates: supplier permissions require `organizations.is_supplier`; buyer permissions require `is_buyer`.
2. **NestJS guard.** Every controller method declares `@RequirePermission('rfq:award')` or `@Public()`. A global
   guard denies any route with neither (deny by default; a CI test walks all routes). The guard loads the caller's
   membership for `active_org_id` once per request.
3. **Policy functions** for ownership and state, in each module's `policies.ts`, for example
   `canReadRfq(ctx, rfq)`: buyer org member, or the active org is a recipient, or platform admin with an audited
   reason. They run after loading the resource and before returning it.
4. **Ids from the session, never the body.** `orgId`, `userId` and roles come from the verified token and the
   membership row. Request bodies that include them are rejected by the Zod contracts (`strict()`).
5. **Not found vs forbidden.** For resources the caller may not know exist (another org's RFQ), return 404.
6. RLS (ADR 004) repeats the critical rules in the database; the guard and policies are still the primary check.

## Consequences

- Every endpoint has a required permission test: allowed role succeeds, each other role gets 403/404, other-org gets 404.
- The web app imports the same role map to hide actions the user cannot take (UX only, never security).

## Alternatives considered

- CASL or another ABAC library: flexible but harder to read in reviews; our rules are few and explicit.
- Roles in the JWT: stale until expiry after a role change.

## Revisit when

Customers need custom roles or approval workflows (for example the Finance/Approver role with spend limits).
