# ADR 005: Transactional outbox through Supabase Queues (pgmq)

- Status: Accepted (founder, 2026-12-05, PR 1)
- Date: 2026-12-05
- Deciders: Akhil Kawle (founder), engineering lead (to be named)
- Plan reference: delivery plan 1.1, 1.3 (ADR 005); business plan 7.8, Scenario G

## Context

Submitting an RFQ must notify every recipient; publishing a product must refresh search; an expired deadline must
change RFQ status. If the database write succeeds and the notification call fails (or the function times out), the RFQ
silently reaches nobody. The plan replaces Redis and BullMQ with Supabase Queues and pg_cron.

## Decision

1. **Enqueue in the same transaction.** Business code calls `app.enqueue(queue text, payload jsonb, delay_s int default 0)`,
   a `security definer` wrapper around `pgmq.send`, inside the request transaction. If the transaction rolls back,
   the message never exists; if it commits, the message is durable.
2. **Queues** (one per kind of work, so one slow kind cannot block another):

   | Queue | Producer | Handler work |
   |---|---|---|
   | `notifications` | any module | fan out to in-app, email (Resend), push (FCM), SMS (DLT provider) per preferences |
   | `rfq_distribution` | RFQ submit | create recipient notifications, compute suggestions snapshot |
   | `search_refresh` | product, supplier, verification changes | rebuild `product_search_documents` rows |
   | `file_scan` | upload complete | malware scan, move from quarantine, thumbnails |
   | `reminders` | pg_cron daily | quote deadline reminders, stale price reminders (60 days), CRM follow-ups |
   | `maintenance` | pg_cron | retention deletes, anonymisation, rate-limit bucket cleanup |

   Each queue has a dead-letter queue `<name>_dlq`.
3. **Triggering handlers.** pg_cron runs every minute and calls `net.http_post` (pg_net) to
   `POST /api/v1/internal/jobs/{queue}/run` on the API with a shared secret header (stored in Supabase Vault).
   Vercel Cron calls `GET /api/v1/internal/jobs/run-all` every 5 minutes as a backstop if pg_net fails (Vercel Cron sends `Authorization: Bearer <CRON_SECRET>`, set to the same value as the jobs secret). For latency-sensitive queues
   (notifications), the API also fires the run endpoint without awaiting it, right after commit, so typical delivery
   is seconds, not a minute.
4. **Handler contract.** A run reads up to N messages with `pgmq.read(queue, vt => 60, qty => N)`, processes each and
   calls `pgmq.archive`. It stops before 80% of the function's max duration. A message whose `read_ct` exceeds 5 is
   moved to the DLQ and an alert fires (Phase 6). Handlers run as `service_role` (ADR 004).
5. **Idempotency.** Every payload carries an `event_key` (source entity id + event type + version). Effects are
   written with unique constraints on that key (`notifications(user_id, event_key)`,
   `notification_deliveries(notification_id, channel)`), so a redelivered message is a no-op.
6. **Monitoring.** `/admin/jobs` shows queue depth, oldest message age and DLQ contents with a "requeue" action
   (audited). pgmq metrics (`pgmq.metrics_all()`) feed the alert on age over 5 minutes.

## Consequences

- No Redis to run. Jobs survive deploys and function crashes.
- At-least-once delivery: every handler must be idempotent, and tests prove it by running each handler twice.
- Throughput is bounded by function invocations. If a queue's backlog stays above its target, the optional Railway
  worker (ADR 014) consumes the same queue with a long-lived loop instead.

## Alternatives considered

- BullMQ + Redis (business plan default): needs a long-running worker and a Redis host; not atomic with Postgres writes.
- Supabase Database Webhooks on insert: no retry control and no batching.
- Inngest / Trigger.dev: good products, but another vendor and data leaving Mumbai.

## Revisit when

Any queue's oldest message regularly exceeds 5 minutes, or job volume makes per-minute HTTP triggering wasteful.
