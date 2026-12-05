import { defineConfig } from 'prisma/config';

// The Prisma CLI is used only for `generate`, `validate` and `db pull` (ADR 003).
// Migrations are SQL files in supabase/migrations, applied by the Supabase CLI.
// Local default: the Supabase CLI stack on port 54322.
export default defineConfig({
  schema: 'prisma/schema.prisma',
  datasource: {
    url: process.env.DIRECT_URL ?? 'postgresql://postgres:postgres@127.0.0.1:54322/postgres',
  },
});
