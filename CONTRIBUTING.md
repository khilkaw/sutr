# Contributing

## Branches and pull requests

- Trunk-based: short-lived branches off `main`, named `feat/...`, `fix/...`, `chore/...`, `docs/...`.
- Squash merge only. `main` is protected: one approving review, all checks green, linear history.
- Commit messages follow Conventional Commits (`feat(rfq): add recipient cap`); commitlint enforces it on commit.
- Fill in the PR template: what and why, migration notes, screenshots for UI, test evidence.
- Unfinished features merge behind a feature flag (`app.feature_flags`), not on long-lived branches.

## Before you push

```bash
pnpm lint && pnpm typecheck && pnpm test && pnpm build
pnpm test:db && pnpm db:lint && pnpm db:drift   # when you touched supabase/ or the Prisma schema
```

Husky runs Prettier on staged files and commitlint on the commit message.

## Database changes

1. `pnpm exec supabase migration new <short_name>` and write SQL (tables, RLS policies, functions).
2. `pnpm db:reset` to rebuild locally from zero with seed data.
3. Update `packages/database/prisma/schema.prisma` to match and run `pnpm db:drift` and `pnpm db:types`.
4. Add pgTAP tests in `supabase/tests/database` for new policies.
5. Migrations are **expand-only** within a release: add columns and tables first, backfill, switch code, then drop
   the old shape in a later release. CI blocks `DROP`, type changes and renames unless the PR carries the
   `allow-destructive-migration` label. Never edit a migration after it has been merged.

## Releases

Merging to `main` deploys staging automatically. Production is released from the **Release to production** workflow
(manual, needs approval) and tagged `vYYYY.MM.DD-N`. See `docs/operations/environments.md`.
