// Local stand-in for pg_cron + pg_net (ADR 005): every 10 seconds, ask the local API to process
// each queue. Run with `pnpm jobs:local` next to `pnpm dev`.
const api = process.env.API_ORIGIN ?? 'http://127.0.0.1:4000';
const secret = process.env.JOBS_SECRET ?? 'local-jobs-secret-change-me-0123456789abcdef';
const queues = [
  'notifications',
  'rfq_distribution',
  'search_refresh',
  'file_scan',
  'reminders',
  'maintenance',
];

async function tick() {
  for (const queue of queues) {
    try {
      const res = await fetch(`${api}/api/v1/internal/jobs/${queue}/run`, {
        method: 'POST',
        headers: { 'x-jobs-secret': secret },
      });
      const body = await res.json();
      if (body.read > 0) console.log(new Date().toISOString(), queue, body);
    } catch (error) {
      console.error(new Date().toISOString(), queue, 'API not reachable:', error.message);
      return;
    }
  }
}

console.log(`Draining queues on ${api} every 10s. Ctrl+C to stop.`);
await tick();
setInterval(tick, 10_000);
