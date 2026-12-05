import { describe, expect, it, vi } from 'vitest';
import { JobRunnerService, MAX_READS } from '../src/jobs/job-runner.service';

function fakePrisma(rows: unknown[]) {
  const calls: string[] = [];
  const queryRaw = vi.fn((strings: TemplateStringsArray) => {
    const sql = strings.join('?');
    calls.push(sql);
    return Promise.resolve(sql.includes('pgmq.read') ? rows : []);
  });
  return {
    prisma: { $queryRaw: queryRaw, $transaction: (ops: unknown[]) => Promise.all(ops) },
    calls,
  };
}

describe('JobRunnerService', () => {
  it('skips queues without a handler and leaves messages in place', async () => {
    const { prisma, calls } = fakePrisma([]);
    const runner = new JobRunnerService(prisma as never, {});
    const result = await runner.runBatch('notifications');
    expect(result.skipped).toBe(true);
    expect(calls).toHaveLength(0);
  });

  it('archives processed messages, keeps failed ones, dead-letters poison ones', async () => {
    const rows = [
      { msg_id: 1n, read_ct: 1, enqueued_at: new Date(), message: { ok: true } },
      { msg_id: 2n, read_ct: 2, enqueued_at: new Date(), message: { ok: false } },
      { msg_id: 3n, read_ct: MAX_READS + 1, enqueued_at: new Date(), message: {} },
    ];
    const { prisma, calls } = fakePrisma(rows);
    const handler = vi.fn((m: { payload: { ok?: boolean } }) =>
      m.payload.ok ? Promise.resolve() : Promise.reject(new Error('boom')),
    );
    const runner = new JobRunnerService(prisma as never, { maintenance: handler as never });
    const result = await runner.runBatch('maintenance');
    expect(result).toMatchObject({ read: 3, processed: 1, failed: 1, deadLettered: 1 });
    expect(calls.filter((c) => c.includes('pgmq.archive'))).toHaveLength(2); // msg 1 and the DLQ move of msg 3
    expect(calls.filter((c) => c.includes('pgmq.send'))).toHaveLength(1);
  });
});
