import { Controller, Get, Inject, Res } from '@nestjs/common';
import type { HealthReady } from '@sutr/contracts';
import type { PrismaClient } from '@sutr/database';
import type { Response } from 'express';
import { Public } from '../common/decorators';
import { ENV, type Env } from '../config/env';
import { PRISMA } from '../database/database.module';

const CHECK_TIMEOUT_MS = 2_000;

@Controller('health')
export class HealthController {
  constructor(
    @Inject(PRISMA) private readonly prisma: PrismaClient,
    @Inject(ENV) private readonly env: Env,
  ) {}

  /** Process is up. */
  @Get('live')
  @Public()
  live(): { status: 'ok' } {
    return { status: 'ok' };
  }

  /** Database, Supabase Auth and Storage reachable. No error details in the body. */
  @Get('ready')
  @Public()
  async ready(@Res({ passthrough: true }) res: Response): Promise<HealthReady> {
    const [database, auth, storage] = await Promise.all([
      this.check(async () => {
        await this.prisma.$queryRaw`select 1`;
      }),
      this.check(() => this.ping('/auth/v1/health')),
      this.check(() => this.ping('/storage/v1/bucket')),
    ]);
    const checks = { database, auth, storage };
    const ok = Object.values(checks).every((c) => c === 'ok');
    res.status(ok ? 200 : 503);
    return { status: ok ? 'ok' : 'degraded', checks };
  }

  private async ping(path: string): Promise<void> {
    const key = this.env.SUPABASE_SERVICE_ROLE_KEY;
    const response = await fetch(`${this.env.SUPABASE_URL}${path}`, {
      headers: { apikey: key, authorization: `Bearer ${key}` },
      signal: AbortSignal.timeout(CHECK_TIMEOUT_MS),
    });
    if (!response.ok) throw new Error(`${path} returned ${response.status}`);
  }

  private async check(fn: () => Promise<void>): Promise<'ok' | 'fail'> {
    try {
      await fn();
      return 'ok';
    } catch {
      return 'fail';
    }
  }
}
