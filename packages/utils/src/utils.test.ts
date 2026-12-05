import { describe, expect, it } from 'vitest';
import {
  computeQuoteTotals,
  divRoundHalfUp,
  gstinCheckChar,
  isValidGstin,
  multiplyDecimals,
  normalizeSku,
  toBaseUnit,
} from './index.js';

describe('divRoundHalfUp', () => {
  it('rounds half away from zero', () => {
    expect(divRoundHalfUp(5n, 2n)).toBe(3n);
    expect(divRoundHalfUp(-5n, 2n)).toBe(-3n);
    expect(divRoundHalfUp(4n, 3n)).toBe(1n);
  });
});

describe('computeQuoteTotals', () => {
  it('computes per-line tax and totals in paise', () => {
    const totals = computeQuoteTotals({
      lines: [
        { quantity: '10', unitPricePaise: 125_050n, taxRateBps: 1800 }, // 10 x Rs 1,250.50
        { quantity: '2.5', unitPricePaise: 99_999n, taxRateBps: 1200 },
      ],
      discountPaise: 10_000n,
      freightPaise: 50_000n,
    });
    expect(totals.lines[0]).toEqual({
      lineAmountPaise: 1_250_500n,
      taxPaise: 225_090n,
      lineTotalPaise: 1_475_590n,
    });
    // 2.5 x 99,999 = 249,997.5 -> 249,998; tax 12% = 29,999.76 -> 30,000
    expect(totals.lines[1]).toEqual({
      lineAmountPaise: 249_998n,
      taxPaise: 30_000n,
      lineTotalPaise: 279_998n,
    });
    expect(totals.subtotalPaise).toBe(1_500_498n);
    expect(totals.taxPaise).toBe(255_090n);
    expect(totals.totalPaise).toBe(1_500_498n - 10_000n + 255_090n + 50_000n);
  });

  it('rejects invalid input', () => {
    expect(() =>
      computeQuoteTotals({ lines: [{ quantity: '0', unitPricePaise: 1n, taxRateBps: 0 }] }),
    ).toThrow();
    expect(() =>
      computeQuoteTotals({ lines: [{ quantity: '1.00001', unitPricePaise: 1n, taxRateBps: 0 }] }),
    ).toThrow();
    expect(() =>
      computeQuoteTotals({ lines: [{ quantity: '1', unitPricePaise: -1n, taxRateBps: 0 }] }),
    ).toThrow();
    expect(() =>
      computeQuoteTotals({
        lines: [{ quantity: '1', unitPricePaise: 100n, taxRateBps: 0 }],
        discountPaise: 101n,
      }),
    ).toThrow();
  });
});

describe('units', () => {
  it('normalizes psi to bar exactly', () => {
    expect(
      toBaseUnit('3000', { code: 'psi', dimension: 'pressure', toBaseFactor: '0.0689475729' }),
    ).toBe('206.842719');
  });
  it('applies offsets', () => {
    expect(
      toBaseUnit('100', {
        code: 'degF',
        dimension: 'temperature',
        toBaseFactor: '0.5555555556',
        baseOffset: '-17.7777777778',
      }),
    ).toBe('37.777778');
  });
  it('multiplies decimals', () => {
    expect(multiplyDecimals('1.5', '2.25', 4)).toBe('3.3750');
  });
});

describe('gstin', () => {
  it('accepts a GSTIN with a correct check character', () => {
    const first14 = '27AAPFU0939F1Z';
    expect(isValidGstin(first14 + gstinCheckChar(first14))).toBe(true);
    expect(isValidGstin('27AAPFU0939F1ZV')).toBe(true);
  });
  it('rejects bad format, state or checksum', () => {
    expect(isValidGstin('27AAPFU0939F1ZX')).toBe(false);
    expect(isValidGstin('99AAPFU0939F1ZV')).toBe(false);
    expect(isValidGstin('27AAPFU0939F1V')).toBe(false);
  });
});

describe('normalizeSku', () => {
  it('strips separators and upper-cases', () => {
    expect(normalizeSku(' a10vso-28/dfr ')).toBe('A10VSO28DFR');
  });
});
