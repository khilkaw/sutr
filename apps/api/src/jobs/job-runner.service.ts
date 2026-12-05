import { Inject, Injectable, Logger } from '@nestjs/common';
import type { PrismaClient } from '@sutr/database';
import { PRISMA } from '../database/database.module';
import { defaultHandlers, type JobHandler, type JobMessage, type QueueName } from './job-registry';

export const JOB_HANDLERS = Symbol('JOB_HANDLERS');

/** Messages read more than this many times go to the dead-letter queue. */
export const MAX_READS = 5;
const VISIBILITY_TIMEOUT_S = 60;

interface PgmqRow {
  msg_id: bigint;
  read_ct: number;
  enqueued_at: Date;
  message: unknown;
}

export interface RunResult {
  queue: QueueName;
  read: number;
  processed: number;
  failed: number;
  deadLettered: number;
  skipped: boolean;
}

@Injectable()
export class JobRunnerService {
  private readonly logger = new Logger(JobRunnerService.name);

  constructor(
    @Inject(PRISMA) private readonly prisma: PrismaClient,
    @Inject(JOB_HANDLERS)
    private readonly handlers: Partial<Record<QueueName, JobHandler>> = defaultHandlers,
  ) {}

  /** Process one batch. Stops early when `deadline` passes so the function never times out mid-batch. */
  async runBatch(
    queue: QueueName,
    batchSize = 20,
    deadline = Date.now() + 45_000,
  ): Promise<RunResult> {
    const result: RunResult = {
      queue,
      read: 0,
      processed: 0,
      failed: 0,
      deadLettered: 0,
      skipped: false,
    };
    const handler = this.handlers[queue];
    if (!handler) return { ...result, skipped: true };

    const rows = await this.prisma.$queryRaw<PgmqRow[]>`
      select msg_id, read_ct, enqueued_at, message
      from pgmq.read(${queue}::text, ${VISIBILITY_TIMEOUT_S}::integer, ${batchSize}::integer)`;
    result.read = rows.length;

    for (const row of rows) {
      if (Date.now() > deadline) break;
      if (row.read_ct > MAX_READS) {
        await this.deadLetter(queue, row);
        result.deadLettered++;
        continue;
      }
      const message: JobMessage = {
        msgId: row.msg_id,
        readCt: row.read_ct,
        enqueuedAt: row.enqueued_at,
        payload: row.message ?? {},
      };
      try {
        await handler(message);
        await this.prisma.$queryRaw`select pgmq.archive(${queue}::text, ${row.msg_id}::bigint)`;
        result.processed++;
      } catch (error) {
        // Leave the message: it becomes visible again after the visibility timeout and is retried.
        result.failed++;
        this.logger.error({ queue, msgId: String(row.msg_id), err: error }, 'job failed');
      }
    }
    return result;
  }

  private async deadLetter(queue: QueueName, row: PgmqRow): Promise<void> {
    await this.prisma.$transaction([
      this.prisma.$queryRaw`select pgmq.send(${`${queue}_dlq`}::text, ${JSON.stringify({
        queue,
        msg_id: String(row.msg_id),
        read_ct: row.read_ct,
        message: row.message,
      })}::jsonb)`,
      this.prisma.$queryRaw`select pgmq.archive(${queue}::text, ${row.msg_id}::bigint)`,
    ]);
    this.logger.warn({ queue, msgId: String(row.msg_id) }, 'message moved to dead-letter queue');
  }
}
