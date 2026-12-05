import { describe, expect, it } from 'vitest';
import { cn } from './cn.js';

describe('cn', () => {
  it('keeps a Sutr type-scale size next to a colour', () => {
    expect(cn('text-label', 'text-on-primary')).toBe('text-label text-on-primary');
  });

  it('lets a later size replace an earlier one', () => {
    expect(cn('text-label', 'text-body-sm')).toBe('text-body-sm');
  });

  it('lets a later colour replace an earlier one', () => {
    expect(cn('text-ink', 'text-on-primary')).toBe('text-on-primary');
  });
});
