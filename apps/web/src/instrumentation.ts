import * as Sentry from '@sentry/nextjs';

export function register(): void {
  const dsn = process.env.NEXT_PUBLIC_SENTRY_DSN;
  if (!dsn) return;
  Sentry.init({
    dsn,
    environment: process.env.NEXT_PUBLIC_APP_ENV ?? 'local',
    tracesSampleRate: 0.1,
  });
}

export const onRequestError = Sentry.captureRequestError;
