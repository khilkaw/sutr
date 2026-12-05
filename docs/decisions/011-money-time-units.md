# ADR 011: Money in integer paise; UTC timestamps; explicit, normalized units

- Status: Accepted (founder, 2026-12-05, PR 1)
- Date: 2026-12-05
- Deciders: Akhil Kawle (founder), engineering lead (to be named)
- Plan reference: delivery plan 1.3 (ADR 011); business plan 7.5 (data modelling guidance), 5.7

## Decision

- **Money:** `bigint` minor units (paise) plus `char(3)` currency (default `INR`) on every amount. Never floats.
  Column names end in `_paise`. In TypeScript, amounts are `bigint`, serialised in JSON as strings and parsed by a
  `Paise` Zod schema. Formatting uses `Intl.NumberFormat('en-IN', { style: 'currency', currency })`.
- **Tax:** rates stored as basis points (`tax_rate_bps`, 1800 = 18%). Line tax = round-half-up(line amount * bps /
  10000) computed per line, then summed. All quotation totals are computed on the server in one function in
  `packages/utils/money`, with property-based tests. Client-sent totals are ignored.
- **Quantities:** `numeric(18,4)`; never floats.
- **Time:** `timestamptz` everywhere, stored in UTC; dates without time (required-by date) as `date`. Rendered in the
  user's timezone (default `Asia/Kolkata`). Deadlines are compared in UTC on the server.
- **Units:** every quantity and every numeric attribute carries a unit code from `app.units`, which records its
  dimension (pressure, length, flow, mass, count...) and a factor to the dimension's base unit. Comparable attributes
  also store `normalized_number` in the base unit, so "max pressure at least 200 bar" matches a product listed in psi
  or MPa. Conversion happens on write, on the server.

## Consequences

- No rounding drift in comparisons or totals; BigInt handling must be set up once in the JSON layer.
- Seed data must include the units table for every dimension in taxonomy v1.

## Revisit when

Multi-currency pricing (exports) becomes a requirement; the columns already allow it.
