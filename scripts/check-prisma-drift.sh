#!/usr/bin/env bash
# Fails if the Prisma schema and the migrated database disagree on tables, columns, types or
# nullability in the `app` schema (ADR 003: SQL migrations are the source of truth, Prisma must follow).
# Needs a running local Supabase stack (supabase start / supabase db reset).
set -euo pipefail

DB_URL="${DB_URL:-postgresql://postgres:postgres@127.0.0.1:54322/postgres}"
SCRATCH_DB="prisma_drift_check"
SCRATCH_URL="${DB_URL%/*}/${SCRATCH_DB}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

psql "$DB_URL" -qAtc "drop database if exists ${SCRATCH_DB}" -c "create database ${SCRATCH_DB}"
trap 'psql "$DB_URL" -qAtc "drop database if exists ${SCRATCH_DB}" >/dev/null' EXIT

psql "$SCRATCH_URL" -qAt -v ON_ERROR_STOP=1 <<'SQL'
create schema if not exists extensions;
create extension if not exists citext with schema extensions;
create extension if not exists postgis with schema extensions;
create extension if not exists pgcrypto with schema extensions;
create schema app;
create function app.uuidv7() returns uuid language sql as $$ select gen_random_uuid() $$;
SQL

( cd "$ROOT/packages/database" && pnpm exec prisma migrate diff --from-empty --to-schema prisma/schema.prisma --script ) \
  | sed '/^CREATE SCHEMA/d' \
  | { echo 'set search_path = app, extensions, public;'; cat; } \
  | psql "$SCRATCH_URL" -qAt -v ON_ERROR_STOP=1 >/dev/null

QUERY="select table_name || '.' || column_name || ' ' || udt_name || ' ' || is_nullable
       from information_schema.columns where table_schema = 'app' order by 1"

diff <(psql "$DB_URL" -qAtc "$QUERY") <(psql "$SCRATCH_URL" -qAtc "$QUERY") \
  --label "migrated database (supabase/migrations)" --label "prisma schema" \
  && echo "Prisma schema matches the migrated database."
