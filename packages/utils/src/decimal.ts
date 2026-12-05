/**
 * Minimal exact decimal helpers on bigint, for quantities and unit conversion.
 * Never use JS numbers for money or quantities (ADR 011).
 */
const DECIMAL_RE = /^-?\d+(\.\d+)?$/;

export interface ScaledDecimal {
  /** value * 10^scale */
  readonly units: bigint;
  readonly scale: number;
}

export function parseDecimal(value: string): ScaledDecimal {
  const trimmed = value.trim();
  if (!DECIMAL_RE.test(trimmed)) {
    throw new RangeError(`Not a decimal number: "${value}"`);
  }
  const negative = trimmed.startsWith('-');
  const unsigned = negative ? trimmed.slice(1) : trimmed;
  const [whole = '0', fraction = ''] = unsigned.split('.');
  const units = BigInt(whole + fraction) * (negative ? -1n : 1n);
  return { units, scale: fraction.length };
}

const pow10 = (n: number): bigint => 10n ** BigInt(n);

/** Divide and round half away from zero. */
export function divRoundHalfUp(numerator: bigint, denominator: bigint): bigint {
  if (denominator === 0n) throw new RangeError('Division by zero');
  const negative = numerator < 0n !== denominator < 0n;
  const n = numerator < 0n ? -numerator : numerator;
  const d = denominator < 0n ? -denominator : denominator;
  const q = (n * 2n + d) / (d * 2n);
  return negative ? -q : q;
}

/** Rescale a decimal to `scale` digits, rounding half up. */
export function rescale(value: ScaledDecimal, scale: number): bigint {
  if (scale >= value.scale) return value.units * pow10(scale - value.scale);
  return divRoundHalfUp(value.units, pow10(value.scale - scale));
}

export function formatScaled(units: bigint, scale: number): string {
  const negative = units < 0n;
  const digits = (negative ? -units : units).toString().padStart(scale + 1, '0');
  const whole = digits.slice(0, digits.length - scale);
  const fraction = scale > 0 ? `.${digits.slice(digits.length - scale)}` : '';
  return `${negative ? '-' : ''}${whole}${fraction}`;
}

/** Multiply two decimals and return the product as a string with `scale` digits. */
export function multiplyDecimals(a: string, b: string, scale: number): string {
  const x = parseDecimal(a);
  const y = parseDecimal(b);
  const product: ScaledDecimal = { units: x.units * y.units, scale: x.scale + y.scale };
  return formatScaled(rescale(product, scale), scale);
}
