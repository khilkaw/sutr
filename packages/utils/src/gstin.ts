const GSTIN_RE = /^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$/;
const CHARSET = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

/** Checksum character for the first 14 characters of a GSTIN (mod 36 algorithm). */
export function gstinCheckChar(first14: string): string {
  let sum = 0;
  for (let i = 0; i < 14; i++) {
    const value = CHARSET.indexOf(first14.charAt(i));
    if (value < 0) throw new RangeError('Invalid GSTIN character');
    const product = value * (i % 2 === 0 ? 1 : 2);
    sum += Math.floor(product / 36) + (product % 36);
  }
  return CHARSET.charAt((36 - (sum % 36)) % 36);
}

/**
 * Format and checksum validation only. A valid GSTIN says nothing about whether the business is
 * active, reliable or the person submitting it is entitled to use it (business plan 5.2).
 */
export function isValidGstin(input: string): boolean {
  const gstin = input.trim().toUpperCase();
  if (!GSTIN_RE.test(gstin)) return false;
  const state = Number(gstin.slice(0, 2));
  if (state < 1 || state > 38) return false;
  return gstinCheckChar(gstin.slice(0, 14)) === gstin.charAt(14);
}

/** The state code embedded in a GSTIN, e.g. "27" for Maharashtra. */
export function gstinStateCode(gstin: string): string {
  return gstin.slice(0, 2);
}
