import { timingSafeEqual } from 'node:crypto';
import {
  type CanActivate,
  type ExecutionContext,
  Inject,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { ENV, type Env } from '../config/env';
import type { SutrRequest } from './request-context';

/**
 * Checks the shared secret with a constant-time compare (ADR 005). pg_cron sends `x-jobs-secret`;
 * Vercel Cron sends `Authorization: Bearer <CRON_SECRET>`, so set CRON_SECRET to the same value.
 */
@Injectable()
export class InternalSecretGuard implements CanActivate {
  private readonly secret: Buffer;
  constructor(@Inject(ENV) env: Env) {
    this.secret = Buffer.from(env.JOBS_SECRET);
  }
  canActivate(context: ExecutionContext): boolean {
    const req = context.switchToHttp().getRequest<SutrRequest>();
    const header = req.headers['x-jobs-secret'];
    const bearer = req.headers.authorization?.startsWith('Bearer ')
      ? req.headers.authorization.slice('Bearer '.length)
      : '';
    const given = Buffer.from(typeof header === 'string' ? header : bearer);
    if (given.length !== this.secret.length || !timingSafeEqual(given, this.secret)) {
      throw new UnauthorizedException();
    }
    return true;
  }
}
