import { z } from 'zod';

/**
 * Environment for apps/api, validated once at boot. A missing or malformed value stops the
 * process with a readable error instead of failing later on first use (delivery plan 2.1).
 * Every variable is documented in apps/api/.env.example.
 */
const bool = z.enum(['true', 'false']).transform((v) => v === 'true');

export const EnvSchema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  APP_ENV: z.enum(['local', 'preview', 'staging', 'production']).default('local'),
  PORT: z.coerce.number().int().default(4000),
  LOG_LEVEL: z.enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace']).default('info'),

  /** Runtime connection: Supavisor transaction pooler (port 6543) in deployed environments. */
  DATABASE_URL: z.url(),
  DATABASE_POOL_MAX: z.coerce.number().int().min(1).max(20).default(3),

  SUPABASE_URL: z.url(),
  /** Server-side only. Never sent to the browser (ADR 014, plan 2.4). */
  SUPABASE_SERVICE_ROLE_KEY: z.string().min(20),
  /** Expected JWT issuer; defaults to `${SUPABASE_URL}/auth/v1`. */
  SUPABASE_JWT_ISSUER: z.url().optional(),

  /** Shared secret that pg_cron / Vercel Cron send to /internal/jobs (ADR 005). */
  JOBS_SECRET: z.string().min(32),

  SENTRY_DSN: z.url().optional(),
  SENTRY_TRACES_SAMPLE_RATE: z.coerce.number().min(0).max(1).default(0.1),

  /** Log OTPs instead of sending SMS. Allowed only in local and preview. */
  SMS_FAKE: bool.default(false),
});

export type Env = z.infer<typeof EnvSchema>;

export function loadEnv(source: NodeJS.ProcessEnv = process.env): Env {
  // Treat empty values (KEY= in .env files) as unset so optional variables can be left blank.
  const cleaned = Object.fromEntries(
    Object.entries(source).filter(([, v]) => v !== undefined && v !== ''),
  );
  const parsed = EnvSchema.safeParse(cleaned);
  if (!parsed.success) {
    const issues = parsed.error.issues
      .map((i) => `  - ${i.path.join('.')}: ${i.message}`)
      .join('\n');
    throw new Error(`Invalid environment for apps/api:\n${issues}`);
  }
  const env = parsed.data;
  if (env.SMS_FAKE && (env.APP_ENV === 'staging' || env.APP_ENV === 'production')) {
    throw new Error('SMS_FAKE must not be enabled in staging or production');
  }
  return env;
}

export const ENV = Symbol('ENV');
