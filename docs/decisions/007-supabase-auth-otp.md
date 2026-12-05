# ADR 007: Supabase Auth with phone and email OTP; our own org and role tables

- Status: Accepted (founder, 2026-12-05, PR 1)
- Date: 2026-12-05
- Deciders: Akhil Kawle (founder), engineering lead (to be named)
- Plan reference: delivery plan 1.3 (ADR 007), Sprint 1, 5.1; business plan 5.1, section 20 item 10

## Context

Pune suppliers mostly sign in from Android phones; phone OTP is the expected login. SMS in India must go through a
TRAI DLT-registered sender and template. Users can belong to several organizations and act for one at a time.
Note: delivery plan section 0.4 still lists "Better Auth inside NestJS" as the default. The confirmed stack
(2026-12-05) uses Supabase Auth, and this ADR follows the confirmed stack. Section 0.4 should be updated to match.

## Decision

1. **Identity provider:** Supabase Auth. Sign-in methods: phone OTP and email OTP (magic code, not magic link, so it
   works across devices). No passwords in the MVP.
2. **SMS:** the Supabase **Send SMS hook** calls our endpoint (`POST /api/v1/internal/auth/send-sms`, verified with
   the hook's signing secret), which sends through a DLT-registered Indian SMS provider using the approved OTP
   template. Provider choice is part of Phase 0 (DLT registration).
3. **OTP rules:** 6 digits, 5-minute expiry, resend cooldown 30 s, Supabase Auth rate limits per phone and IP, and
   CAPTCHA (Cloudflare Turnstile, which Supabase supports) on OTP requests.
4. **Tokens:** the project uses Supabase **asymmetric JWT signing keys**. NestJS verifies access tokens locally against
   the project JWKS (`/auth/v1/.well-known/jwks.json`, cached at most 10 minutes) with `jose`; it checks `iss`,
   `aud = authenticated`, `exp`. Access token lifetime: 15 minutes. Refresh tokens rotate and are revocable.
5. **Custom access token hook** (a Postgres function `app.custom_access_token_hook`) adds two claims:
   `active_org_id` (from `app.users.active_org_id`, only if the membership is active) and `platform_role`
   (from `app.platform_admins`). Roles inside an org are **not** put in the token; the API and RLS read them from
   `organization_members` so a role change applies at once.
6. **Switching org:** `POST /api/v1/me/active-org` checks membership, updates `app.users.active_org_id`, writes an
   audit event, and the web app refreshes the session so the new claim is issued.
7. **Sessions in the browser:** `@supabase/ssr` stores the session in cookies set by Next.js (Secure, SameSite=Lax).
   Next.js server components and route handlers forward the access token to the API as a Bearer token through a
   same-origin rewrite (`/api/v1/*` on the web domain to the API project), so there is no cross-origin cookie or CORS.
8. **Org memberships, invitations and roles** live in our tables (`organizations`, `organization_members`,
   `invitations`). Supabase Auth knows only the person.
9. **Admin accounts** must enrol TOTP MFA (Supabase Auth MFA); `/admin` endpoints require `aal2` in the token.
10. **Profile row:** a trigger on `auth.users` insert creates `app.users` with the same id.

## Consequences

- No auth server to run; OTP, refresh rotation and MFA come managed. Costs nothing extra at pilot scale beyond SMS.
- **Trade-off accepted by the founder (2026-12-05):** Sprint 1 says session cookies are HttpOnly. Supabase Realtime (ADR 010) needs the access token
  in browser JavaScript, so the access-token cookie cannot be HttpOnly. Mitigations: 15-minute access tokens, strict CSP
  with nonces (5.1), refresh token rotation with reuse detection, and "sign out all sessions". If this is not
  acceptable, the alternative is to proxy Realtime through the API with SSE, at the cost of running more functions.
- SMS delivery depends on DLT registration finishing in Phase 0.
- Moving off Supabase later means migrating users (phone numbers and emails export cleanly; no passwords to migrate).

## Alternatives considered

- Better Auth inside NestJS (the plan's earlier default): full control and HttpOnly cookies, but we would build OTP
  storage, rate limits, refresh rotation and MFA ourselves, and Realtime authorization would need a bridge.
- Auth.js: oriented to OAuth providers; phone OTP is not first-class.
- Firebase Auth: phone OTP is good but SMS is sent from outside India's DLT setup, and it splits identity from Supabase RLS.

## Revisit when

Enterprise buyers need SSO (SAML/OIDC), SMS costs or deliverability through the hook become a problem, or a security
review rejects the token-in-JavaScript trade-off.
