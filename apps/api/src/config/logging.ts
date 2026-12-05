import { randomUUID } from 'node:crypto';
import type { IncomingMessage } from 'node:http';
import type { Params } from 'nestjs-pino';
import type { Env } from './env';

/** Fields that must never reach logs (plan 2.1, 5.1): tokens, OTPs, phone numbers, emails. */
export const REDACT_PATHS = [
  'req.headers.authorization',
  'req.headers.cookie',
  'req.headers["x-jobs-secret"]',
  'req.headers["x-supabase-signature"]',
  'res.headers["set-cookie"]',
  '*.password',
  '*.otp',
  '*.token',
  '*.access_token',
  '*.refresh_token',
  '*.phone',
  '*.phoneE164',
  '*.phone_e164',
  '*.email',
];

const REQUEST_ID_RE = /^[A-Za-z0-9._-]{8,128}$/;

/** Reuse the caller's x-request-id (from the web app) when it is well formed; otherwise mint one. */
export function requestIdFrom(req: IncomingMessage): string {
  const header = req.headers['x-request-id'];
  const value = Array.isArray(header) ? header[0] : header;
  return value && REQUEST_ID_RE.test(value) ? value : randomUUID();
}

export function loggerParams(env: Env): Params {
  return {
    pinoHttp: {
      level: env.LOG_LEVEL,
      genReqId: (req, res) => {
        const id = requestIdFrom(req);
        res.setHeader('x-request-id', id);
        return id;
      },
      customProps: () => ({ env: env.APP_ENV }),
      redact: { paths: REDACT_PATHS, censor: '[redacted]' },
      autoLogging: { ignore: (req) => req.url?.startsWith('/api/v1/health/live') ?? false },
      transport:
        env.APP_ENV === 'local'
          ? { target: 'pino-pretty', options: { singleLine: true } }
          : undefined,
    },
  };
}
