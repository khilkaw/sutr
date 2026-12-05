# ADR 010: Supabase Realtime private channels for live updates

- Status: Accepted (founder, 2026-12-05, PR 1)
- Date: 2026-12-05
- Deciders: Akhil Kawle (founder), engineering lead (to be named)
- Plan reference: delivery plan 1.3 (ADR 010), Sprint 6; business plan 5.8

## Context

Buyers want quotations to appear on the comparison view as suppliers submit them; chat needs live messages; the
notification badge should update without reloading. The API runs as serverless functions, which cannot hold websockets.

## Decision

- Use **Supabase Realtime Broadcast on private channels** with Realtime Authorization (RLS policies on
  `realtime.messages`). Postgres Changes is not used, because it would require exposing `app` tables to Realtime
  and evaluating RLS per subscriber per change.
- Channel topics and who may join:

  | Topic | Joinable by | Events |
  |---|---|---|
  | `user:{userId}` | that user | `notification.created`, `badge.updated` |
  | `org:{orgId}` | active members of the org | `rfq.received`, `rfq.counts_updated`, `dashboard.updated` |
  | `rfq:{rfqId}:buyer` | active members of the buyer org | `quotation.submitted`, `quotation.revised`, `recipient.updated` |
  | `conversation:{conversationId}` | members of participant orgs | `message.created`, `message.read` |

- Policies on `realtime.messages` parse `realtime.topic()` and call the same helpers as table RLS
  (`app.is_member`, `app.is_conversation_participant`). Clients may only receive (`select`); only the server sends.
- **Sending:** database triggers call `realtime.send(payload, event, topic, private => true)` after insert on
  `messages`, `notifications` and quotation submission, so a broadcast happens only when the row is committed.
- **Payloads are thin:** ids and a type only. The client refetches the resource through the API, which applies the
  full permission checks. Nothing confidential travels over Realtime.
- If a client is disconnected, it refetches on reconnect; Realtime is a hint, not the source of truth.

## Consequences

- No websocket server; Realtime is included in the Supabase plan within its connection quota (Pro: 500 concurrent,
  enough for the pilot).
- The browser needs the access token (see the trade-off in ADR 007).
- A test suite checks that a user from org B cannot join `org:{A}`, `rfq:{A's rfq}:buyer` or a conversation they are
  not in.

## Alternatives considered

- Polling or SSE from the API (the earlier architecture review's suggestion): simple, but each open tab keeps a
  function busy or polls every few seconds, which costs more on Vercel than Realtime.
- Socket.IO on Railway: another service to secure and scale.

## Revisit when

Concurrent connections approach the plan quota, or message volume makes trigger-based broadcast a write bottleneck.
