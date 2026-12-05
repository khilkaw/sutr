import { z } from 'zod';

/** Money in paise, sent over JSON as a string of digits (ADR 011). */
export const Paise = z
  .union([z.string().regex(/^-?\d+$/), z.bigint()])
  .transform((v) => (typeof v === 'bigint' ? v : BigInt(v)));

/** Quantity as a decimal string with up to 4 fraction digits. */
export const Quantity = z.string().regex(/^\d{1,14}(\.\d{1,4})?$/, 'Invalid quantity');

export const Uuid = z.uuid();
export const PinCode = z.string().regex(/^[1-9]\d{5}$/, 'Invalid PIN code');
export const E164Phone = z
  .string()
  .regex(/^\+[1-9]\d{7,14}$/, 'Phone must be in +91XXXXXXXXXX format');
export const IndianMobile = z.string().regex(/^\+91[6-9]\d{9}$/, 'Invalid Indian mobile number');
export const UnitCode = z.string().min(1).max(16);
export const Slug = z.string().regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/);

/** Format check only; checksum is verified with isValidGstin from @sutr/utils on the server. */
export const GstinFormat = z
  .string()
  .transform((s) => s.trim().toUpperCase())
  .pipe(z.string().regex(/^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$/, 'Invalid GSTIN'));
