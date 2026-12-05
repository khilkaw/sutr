import { PrismaPg } from '@prisma/adapter-pg';
import { PrismaClient } from './generated/prisma/client.js';

export * from './generated/prisma/client.js';
export { Prisma } from './generated/prisma/client.js';

export interface CreatePrismaOptions {
  /** Runtime: the Supavisor transaction pooler URL (port 6543). */
  connectionString: string;
  /** Connections per function instance. Keep small on serverless. */
  max?: number;
}

export function createPrismaClient({
  connectionString,
  max = 3,
}: CreatePrismaOptions): PrismaClient {
  const adapter = new PrismaPg({ connectionString, max });
  return new PrismaClient({ adapter });
}

/** Verified JWT claims forwarded to Postgres so RLS policies see the caller (ADR 004). */
export interface RequestClaims {
  sub: string;
  role: 'authenticated';
  active_org_id?: string | null;
  platform_role?: string | null;
  aal?: string;
  [key: string]: unknown;
}

export type TxClient = Parameters<Parameters<PrismaClient['$transaction']>[0]>[0];

/**
 * Run `fn` in one transaction as the Postgres `authenticated` role with the caller's claims,
 * so every query is filtered by RLS. Settings are transaction-local (`set_config(..., true)`),
 * so a pooled connection never carries one user's identity into another request.
 */
export async function runAsUser<T>(
  prisma: PrismaClient,
  claims: RequestClaims,
  requestId: string,
  fn: (tx: TxClient) => Promise<T>,
  options: { timeoutMs?: number } = {},
): Promise<T> {
  return prisma.$transaction(
    async (tx) => {
      await tx.$executeRaw`select set_config('role', 'authenticated', true),
        set_config('request.jwt.claims', ${JSON.stringify(claims)}, true),
        set_config('app.request_id', ${requestId}, true)`;
      return fn(tx);
    },
    { timeout: options.timeoutMs ?? 10_000, maxWait: 5_000 },
  );
}
