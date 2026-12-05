-- Sutr foundation: extensions, the app schema and shared helpers (ADR 003, ADR 013).
-- Business tables live in `app`, which the Supabase Data API does not expose (ADR 004).

create extension if not exists citext with schema extensions;
create extension if not exists pg_trgm with schema extensions;
create extension if not exists postgis with schema extensions;
create extension if not exists unaccent with schema extensions;
create extension if not exists pgcrypto with schema extensions;
create extension if not exists pg_net with schema extensions;
create extension if not exists pgmq;
create extension if not exists pg_cron;

create schema if not exists app;
comment on schema app is 'Sutr business tables. Not exposed through the Data API; accessed by the NestJS API (ADR 004).';

revoke all on schema app from public;
revoke all on schema app from anon;
grant usage on schema app to authenticated, service_role;

-- UUIDv7 (ADR 013): 48-bit Unix millisecond timestamp, version 7, variant 10, 74 random bits.
-- Postgres 18 has a native uuidv7(); switch the body to it when the project upgrades.
create or replace function app.uuidv7()
returns uuid
language plpgsql
volatile
set search_path = ''
as $$
declare
  ts bigint := floor(extract(epoch from clock_timestamp()) * 1000)::bigint;
  b bytea := extensions.gen_random_bytes(16);
begin
  b := set_byte(b, 0, ((ts >> 40) & 255)::int);
  b := set_byte(b, 1, ((ts >> 32) & 255)::int);
  b := set_byte(b, 2, ((ts >> 24) & 255)::int);
  b := set_byte(b, 3, ((ts >> 16) & 255)::int);
  b := set_byte(b, 4, ((ts >> 8) & 255)::int);
  b := set_byte(b, 5, (ts & 255)::int);
  b := set_byte(b, 6, (get_byte(b, 6) & 15) | 112);
  b := set_byte(b, 8, (get_byte(b, 8) & 63) | 128);
  return encode(b, 'hex')::uuid;
end;
$$;

grant execute on function app.uuidv7() to authenticated, service_role;
