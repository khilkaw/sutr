-- Background jobs: pgmq queues as the transactional outbox, triggered by pg_cron (ADR 005).

set search_path = '';

do $$
declare q text;
begin
  foreach q in array array['notifications', 'rfq_distribution', 'search_refresh', 'file_scan', 'reminders', 'maintenance'] loop
    perform pgmq.create(q);
    perform pgmq.create(q || '_dlq');
  end loop;
end;
$$;

-- Enqueue inside the caller's transaction: if the business write rolls back, so does the message.
create or replace function app.enqueue(p_queue text, p_payload jsonb, p_delay_seconds integer default 0)
returns bigint language plpgsql security definer set search_path = ''
as $$
declare v_id bigint;
begin
  if p_queue not in ('notifications', 'rfq_distribution', 'search_refresh', 'file_scan', 'reminders', 'maintenance') then
    raise exception 'unknown queue %', p_queue;
  end if;
  if not (p_payload ? 'event_key') then
    raise exception 'job payload needs an event_key for idempotency';
  end if;
  select pgmq.send(p_queue, p_payload, p_delay_seconds) into v_id;
  return v_id;
end;
$$;
revoke all on function app.enqueue(text, jsonb, integer) from public, anon;
grant execute on function app.enqueue(text, jsonb, integer) to authenticated, service_role;

-- Calls the API's job endpoint for each queue that has visible messages. Reads the API URL and the
-- shared secret from Supabase Vault (secrets `jobs_api_url` and `jobs_secret`). If they are not
-- set (local development, preview branches) it does nothing: run `pnpm jobs:local` instead.
create or replace function app.trigger_job_runs()
returns integer language plpgsql security definer set search_path = ''
as $$
declare
  v_url text;
  v_secret text;
  v_queue text;
  v_count integer := 0;
begin
  select decrypted_secret into v_url from vault.decrypted_secrets where name = 'jobs_api_url';
  select decrypted_secret into v_secret from vault.decrypted_secrets where name = 'jobs_secret';
  if v_url is null or v_secret is null then
    return 0;
  end if;
  for v_queue in
    select m.queue_name from pgmq.metrics_all() m
    where m.queue_name not like '%\_dlq' and m.queue_length > 0
  loop
    perform net.http_post(
      url := rtrim(v_url, '/') || '/api/v1/internal/jobs/' || v_queue || '/run',
      headers := jsonb_build_object('content-type', 'application/json', 'x-jobs-secret', v_secret),
      body := '{}'::jsonb,
      timeout_milliseconds := 55000
    );
    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;
revoke all on function app.trigger_job_runs() from public, anon, authenticated;

select cron.schedule('sutr-trigger-job-runs', '* * * * *', 'select app.trigger_job_runs()');

-- Daily maintenance at 02:30 IST (21:00 UTC): retention and cleanup handlers (data-model.md).
select cron.schedule(
  'sutr-daily-maintenance',
  '0 21 * * *',
  $$select app.enqueue('maintenance', jsonb_build_object('task', 'daily', 'event_key', 'maintenance:' || current_date))$$
);

-- Rate-limit buckets older than 2 days.
select cron.schedule(
  'sutr-rate-limit-cleanup',
  '15 * * * *',
  $$delete from app.rate_limit_buckets where window_start < now() - interval '2 days'$$
);
