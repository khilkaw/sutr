import { divRoundHalfUp, parseDecimal, rescale } from './decimal.js';

/** Quantities are stored as numeric(18,4). */
export const QUANTITY_SCALE = 4;

export interface QuoteLineInput {
  /** Decimal string, at most 4 fraction digits, e.g. "12.5". */
  quantity: string;
  unitPricePaise: bigint;
  /** Basis points: 1800 = 18% GST. */
  taxRateBps: number;
}

export interface QuoteLineTotals {
  lineAmountPaise: bigint;
  taxPaise: bigint;
  lineTotalPaise: bigint;
}

export interface QuoteTotalsInput {
  lines: QuoteLineInput[];
  discountPaise?: bigint;
  freightPaise?: bigint;
  otherChargesPaise?: bigint;
}

export interface QuoteTotals {
  lines: QuoteLineTotals[];
  subtotalPaise: bigint;
  discountPaise: bigint;
  taxPaise: bigint;
  freightPaise: bigint;
  otherChargesPaise: bigint;
  totalPaise: bigint;
}

function assertNonNegative(name: string, value: bigint): void {
  if (value < 0n) throw new RangeError(`${name} must not be negative`);
}

export function computeLine(line: QuoteLineInput): QuoteLineTotals {
  assertNonNegative('unitPricePaise', line.unitPricePaise);
  if (!Number.isInteger(line.taxRateBps) || line.taxRateBps < 0 || line.taxRateBps > 10_000) {
    throw new RangeError('taxRateBps must be an integer between 0 and 10000');
  }
  const qty = parseDecimal(line.quantity);
  if (qty.scale > QUANTITY_SCALE) {
    throw new RangeError(`quantity supports at most ${QUANTITY_SCALE} decimal places`);
  }
  const qtyUnits = rescale(qty, QUANTITY_SCALE);
  if (qtyUnits <= 0n) throw new RangeError('quantity must be positive');

  const lineAmountPaise = divRoundHalfUp(
    line.unitPricePaise * qtyUnits,
    10n ** BigInt(QUANTITY_SCALE),
  );
  const taxPaise = divRoundHalfUp(lineAmountPaise * BigInt(line.taxRateBps), 10_000n);
  return { lineAmountPaise, taxPaise, lineTotalPaise: lineAmountPaise + taxPaise };
}

/**
 * Server-side quotation totals (ADR 011). Tax is computed per line on the line amount and summed.
 * The header discount is subtracted from the total; how GST treats header discounts is to be
 * confirmed with the CA in Sprint 5 before quotations go live.
 */
export function computeQuoteTotals(input: QuoteTotalsInput): QuoteTotals {
  const discountPaise = input.discountPaise ?? 0n;
  const freightPaise = input.freightPaise ?? 0n;
  const otherChargesPaise = input.otherChargesPaise ?? 0n;
  assertNonNegative('discountPaise', discountPaise);
  assertNonNegative('freightPaise', freightPaise);
  assertNonNegative('otherChargesPaise', otherChargesPaise);

  const lines = input.lines.map(computeLine);
  const subtotalPaise = lines.reduce((sum, l) => sum + l.lineAmountPaise, 0n);
  const taxPaise = lines.reduce((sum, l) => sum + l.taxPaise, 0n);
  if (discountPaise > subtotalPaise) throw new RangeError('discount exceeds subtotal');

  return {
    lines,
    subtotalPaise,
    discountPaise,
    taxPaise,
    freightPaise,
    otherChargesPaise,
    totalPaise: subtotalPaise - discountPaise + taxPaise + freightPaise + otherChargesPaise,
  };
}

const inrFormatter = new Intl.NumberFormat('en-IN', {
  style: 'currency',
  currency: 'INR',
  minimumFractionDigits: 2,
});

/** Display only. Uses Number, which is exact for amounts below about 90 trillion rupees. */
export function formatInr(paise: bigint): string {
  return inrFormatter.format(Number(paise) / 100);
}
