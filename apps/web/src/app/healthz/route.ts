export const dynamic = 'force-dynamic';

/** Web liveness for uptime checks. API readiness is /api/v1/health/ready. */
export function GET() {
  return Response.json({ status: 'ok' });
}
