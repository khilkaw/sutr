## What and why

<!-- One or two sentences. Link the PRD story or issue. -->

## How

<!-- Short implementation plan or summary of the approach. -->

## Checklist

- [ ] Migration notes (new SQL migration, expand-only, RLS policies and pgTAP tests for new tables), or "no schema change"
- [ ] Every new endpoint declares its access (`@RequirePermission` / `@SignedIn` / `@Public` / `@Internal`) and has a permission test
- [ ] Screenshots for UI changes (mobile and desktop), with loading, empty and error states
- [ ] Analytics events added or "none"
- [ ] Docs or ADRs updated if behaviour differs from them

### Security (tick if the PR touches auth, permissions, files or payments)

- [ ] Ids and org come from the session, not the body
- [ ] No secrets, tokens, OTPs, phone numbers or emails in logs
- [ ] Private files only through policy-checked signed URLs

## Test evidence

<!-- Commands run and their results. -->
