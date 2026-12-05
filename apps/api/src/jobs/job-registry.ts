import { Logger } from '@nestjs/common';

/** Queues created in supabase/migrations (ADR 005). Each has a `<name>_dlq` dead-letter queue. */
export const QUEUES = [
  'notifications',
  'rfq_distribution',
  'search_refresh',
  'file_scan',
  'reminders',
  'maintenance',
] as const;
export type QueueName = (typeof QUEUES)[number];

export interface JobMessage<T = unknown> {
  msgId: bigint;
  readCt: number;
  enqueuedAt: Date;
  payload: T & { event_key?: string };
}

/** Handlers must be idempotent: a message can be delivered more than once. */
export type JobHandler = (message: JobMessage) => Promise<void>;

const logger = new Logger('jobs');

/**
 * Modules register their handlers here in later sprints. Until a queue has a handler, its messages
 * stay in the queue (they are not archived), so nothing is lost while features are being built.
 */
export const defaultHandlers: Partial<Record<QueueName, JobHandler>> = {
  maintenance: (message) => {
    logger.log({ msgId: String(message.msgId), payload: message.payload }, 'maintenance job');
    return Promise.resolve();
  },
};
