import { withSentryConfig } from '@sentry/nextjs/config';
import type { NextConfig } from 'next';

const apiOrigin = process.env.API_ORIGIN ?? 'http://127.0.0.1:4000';

// Baseline security headers (delivery plan 5.1). The nonce-based CSP is added in Sprint 1 with the
// sign-in screens; until then frame-ancestors and the other headers below apply to every route.
const securityHeaders = [
  { key: 'X-Content-Type-Options', value: 'nosniff' },
  { key: 'Referrer-Policy', value: 'strict-origin-when-cross-origin' },
  { key: 'X-Frame-Options', value: 'DENY' },
  {
    key: 'Content-Security-Policy',
    value: "frame-ancestors 'none'; base-uri 'self'; object-src 'none'",
  },
  { key: 'Permissions-Policy', value: 'camera=(), microphone=(), geolocation=(self), payment=()' },
  { key: 'Strict-Transport-Security', value: 'max-age=31536000; includeSubDomains' },
];

const nextConfig: NextConfig = {
  reactStrictMode: true,
  poweredByHeader: false,
  transpilePackages: ['@sutr/ui'],
  async rewrites() {
    // Same-origin API: the browser and server components call /api/v1/*, Vercel forwards to the API project.
    return [{ source: '/api/v1/:path*', destination: `${apiOrigin}/api/v1/:path*` }];
  },
  async headers() {
    return [{ source: '/:path*', headers: securityHeaders }];
  },
};

export default withSentryConfig(nextConfig, {
  silent: true,
  telemetry: false,
  // Source maps upload only when SENTRY_AUTH_TOKEN is set (CI on staging and production).
  sourcemaps: { disable: !process.env.SENTRY_AUTH_TOKEN },
});
