import { describe, expect, it } from 'vitest';
import { GstinFormat, IndianMobile, Paise, PinCode, Quantity } from './index.js';

describe('primitives', () => {
  it('parses paise strings to bigint', () => {
    expect(Paise.parse('125050')).toBe(125050n);
    expect(() => Paise.parse('12.5')).toThrow();
  });
  it('validates PIN codes, mobiles, quantities and GSTIN format', () => {
    expect(PinCode.safeParse('411019').success).toBe(true);
    expect(PinCode.safeParse('011019').success).toBe(false);
    expect(IndianMobile.safeParse('+919876543210').success).toBe(true);
    expect(IndianMobile.safeParse('+915876543210').success).toBe(false);
    expect(Quantity.safeParse('12.5').success).toBe(true);
    expect(Quantity.safeParse('12.55555').success).toBe(false);
    expect(GstinFormat.parse(' 27aapfu0939f1zv ')).toBe('27AAPFU0939F1ZV');
  });
});
