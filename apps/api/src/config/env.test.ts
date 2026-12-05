import { describe, expect, it } from 'vitest';
import { loadEnv } from './env';

const base = {
  DATABASE_URL: 'postgresql://postgres:postgres@127.0.0.1:54322/postgres',
  SUPABASE_URL: 'http://127.0.0.1:54321',
  SUPABASE_SERVICE_ROLE_KEY: 'x'.repeat(40),
  JOBS_SECRET: 'y'.repeat(40),
};

describe('loadEnv', () => {
  it('applies defaults', () => {
    const env = loadEnv(base);
    expect(env.PORT).toBe(4000);
    expect(env.APP_ENV).toBe('local');
  });
  it('fails fast with a readable message', () => {
    expect(() => loadEnv({ ...base, DATABASE_URL: 'nope' })).toThrow(/DATABASE_URL/);
  });
  it('refuses fake SMS in production', () => {
    expect(() => loadEnv({ ...base, APP_ENV: 'production', SMS_FAKE: 'true' })).toThrow(/SMS_FAKE/);
  });
});
