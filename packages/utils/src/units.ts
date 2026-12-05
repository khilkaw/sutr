import { formatScaled, parseDecimal, rescale } from './decimal.js';

/** Normalized attribute values are stored as numeric(24,6). */
export const NORMALIZED_SCALE = 6;

export interface UnitDefinition {
  code: string;
  dimension: string;
  /** Decimal string: multiply a value in this unit by this factor to get the base unit. */
  toBaseFactor: string;
  /** Decimal string added after the factor (for temperature-like units). Default "0". */
  baseOffset?: string;
}

/** Convert a value to the base unit of its dimension, exactly, rounded to 6 decimals. */
export function toBaseUnit(value: string, unit: UnitDefinition): string {
  const v = parseDecimal(value);
  const f = parseDecimal(unit.toBaseFactor);
  const product = { units: v.units * f.units, scale: v.scale + f.scale };
  const productUnits = rescale(product, NORMALIZED_SCALE);
  const offsetUnits = rescale(parseDecimal(unit.baseOffset ?? '0'), NORMALIZED_SCALE);
  return formatScaled(productUnits + offsetUnits, NORMALIZED_SCALE);
}

export function assertSameDimension(a: UnitDefinition, b: UnitDefinition): void {
  if (a.dimension !== b.dimension) {
    throw new RangeError(
      `Cannot compare ${a.code} (${a.dimension}) with ${b.code} (${b.dimension})`,
    );
  }
}
