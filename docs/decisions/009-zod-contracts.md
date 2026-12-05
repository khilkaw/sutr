# ADR 009: Zod contracts shared by API and web; OpenAPI generated

- Status: Accepted (founder, 2026-12-05, PR 1)
- Date: 2026-12-05
- Deciders: Akhil Kawle (founder), engineering lead (to be named)
- Plan reference: delivery plan 1.3 (ADR 009); business plan 7.2, 7.6

## Context

The same shape (an RFQ draft, a quotation line) is validated in the browser form, in the API and documented in OpenAPI.
Writing it three times guarantees drift.

## Decision

- `packages/contracts` holds Zod 4 schemas per endpoint: request params, query, body and response, plus shared
  primitives (`Paise`, `UnitCode`, `Gstin` with checksum, `PinCode`, `E164Phone`, `UuidV7`, pagination).
- The API uses `nestjs-zod` (v5, Zod 4 compatible) to validate inputs and serialise outputs, and to generate the
  OpenAPI 3.1 document served at `/api/v1/docs` (disabled in production unless authenticated as admin).
- The web app uses the same schemas with React Hook Form's Zod resolver, and a typed fetch client generated from the
  OpenAPI document (`openapi-typescript` + `openapi-fetch`).
- **Response envelope:** success returns the resource or `{ data, page: { nextCursor } }` for lists; errors return
  `{ error: { code, message, details?, requestId } }` with stable `code` strings (`RFQ_INVALID_TRANSITION`).
- **Lists** use cursor pagination on `(created_at, id)` and allowlisted `sort` and `filter` fields.
- Object schemas are `.strict()`: unknown keys (such as an injected `orgId`) fail validation.
- CI fails if the generated OpenAPI file changes without being committed, so contract changes show in PR diffs.

**Implementation note (Phase 2, 2026-12-05):** `nestjs-zod` does not yet declare support for NestJS 12, so the API
uses a small `ZodValidationPipe` of its own (`apps/api/src/common/zod-validation.pipe.ts`). OpenAPI generation will use
Zod 4's built-in JSON Schema output when the first business endpoints land in Sprint 1. The decision itself (Zod
contracts shared by API and web) is unchanged.

## Consequences

- A contract change is one edit, and type errors show every affected caller.
- Server-computed fields (totals, statuses, numbers) exist only in response schemas, never in request schemas.

## Alternatives considered

- class-validator DTOs (NestJS default): duplicates the web schemas.
- tRPC: couples web to API runtime and does not produce a public REST/OpenAPI surface for later mobile and partners.

## Revisit when

A native mobile app or third-party API consumers need versioned SDKs beyond the generated client.
