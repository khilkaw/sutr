import { z } from 'zod';

/**
 * Environment for apps/web, validated at boot (delivery plan 2.1). NEXT_PUBLIC_* values are
 * inlined into the browser bundle: never put a secret in one. Documented in apps/web/.env.example.
 */
const PublicEnv = z.object({
  NEXT_PUBLIC_APP_ENV: z.enum(['local', 'preview', 'staging', 'production']).default('local'),
  NEXT_PUBLIC_SUPABASE_URL: z.url(),
  /** Supabase publishable (anon) key: safe in the browser, RLS applies. */
  NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY: z.string().min(20),
  NEXT_PUBLIC_SENTRY_DSN: z.url().optional(),
});

const ServerEnv = z.object({
  /** Origin of the API project; the web app proxies /api/v1/* to it (ADR 007). */
  API_ORIGIN: z.url().default('http://127.0.0.1:4000'),
});

export type PublicEnv = z.infer<typeof PublicEnv>;

function format(error: z.ZodError): string {
  return error.issues.map((i) => `  - ${i.path.join('.')}: ${i.message}`).join('\n');
}

// Each NEXT_PUBLIC_ variable must be referenced literally for Next.js to inline it.
const publicResult = PublicEnv.safeParse({
  NEXT_PUBLIC_APP_ENV: process.env.NEXT_PUBLIC_APP_ENV,
  NEXT_PUBLIC_SUPABASE_URL: process.env.NEXT_PUBLIC_SUPABASE_URL,
  NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY: process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY,
  NEXT_PUBLIC_SENTRY_DSN: process.env.NEXT_PUBLIC_SENTRY_DSN || undefined,
});
if (!publicResult.success) {
  throw new Error(`Invalid public environment for apps/web:\n${format(publicResult.error)}`);
}
export const publicEnv: PublicEnv = publicResult.data;

export function serverEnv(): z.infer<typeof ServerEnv> {
  const result = ServerEnv.safeParse({ API_ORIGIN: process.env.API_ORIGIN });
  if (!result.success)
    throw new Error(`Invalid server environment for apps/web:\n${format(result.error)}`);
  return result.data;
}
