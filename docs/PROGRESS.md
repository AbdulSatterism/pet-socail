# Progress

| Phase | Status | Notes |
|---|---|---|
| 0 Foundation | blocked | Audit done 30 Dec 2026. Waiting for Flutter and Android tooling; nothing built yet |
| 1 Sign-up and login | not started | |
| 2 Social graph | not started | |
| 3 Feed and stories | not started | |
| 4 Chat and notifications | not started | |
| 5 Reels | not started | |
| 6 Pet Hub | not started | |
| 7 Events | not started | |
| 8 Earning | not started | |
| 9 Admin complete | not started | |
| 10 Release | not started | |

## Existing code (filled in Phase 0)

Audited 30 Dec 2026 on Windows 11. All three are generic starters with no BarkSocial features yet.

| Plan name | Folder here | State |
|---|---|---|
| `backend/` | `backend/` | Express 4.21, Prisma 7.2, TypeScript, zod 4. Auth and user modules only |
| `admin/` | `admin-dashboard/` | Untouched Create Next App: Next 16.5, React 19.3, Tailwind 4.3 |
| `mobile/` | `app-flutter/` | Leftover "trip_bank" starter (bloc, provider, dio, go_router), one login page |

Keep these folder names. Where the docs say `mobile/` or `admin/`, read `app-flutter/` or `admin-dashboard/`.

**Checks run**

| | Result |
|---|---|
| backend typecheck, build | pass |
| backend lint | pass, 1 warning |
| backend test | no tests; the script always exits 1 |
| backend start | starts on a throwaway database; sign-up returns 200, but no email was sent (no SMTP server in the test) |
| admin type check (`tsc`), lint | pass; there is no `typecheck` script |
| admin build | failed once, then passed. The starter downloads Google Fonts during the build and that connection is unreliable here; bundle the fonts |
| mobile analyze, test | **not run**, Flutter is not installed |

**Problems to fix in Phase 0**

- `backend/.env.example` holds what looks like a real Gmail address and app password. It is in the first commit of the public GitHub repository, so it must be revoked. The file then gets dummy values.
- `backend/.gitignore` ignores all of `prisma/`, so migrations would never be committed. Ignore only `prisma/client`.
- The seeded admin cannot log in: `src/DB/index.ts` stores the password as plain text while login compares a bcrypt hash.
- Error replies include the stack trace (seen with `NODE_ENV=development`); CORS allows every origin.
- Socket.IO connections have no authentication.
- `npm audit --omit=dev` in backend: 36 vulnerabilities (2 critical, 25 high).
- No Redis client, BullMQ, Vitest, env validation, `/health`, `/ready` or `/docs`; Express must go from 4 to 5.
- `backend/docker-compose.yml` uses placeholder names and Postgres 15 and has no Mailpit. The root compose file replaces it.
- Mobile: `test/widget_test.dart` is the counter template and does not match the app; routes repeat the same path; app id is `com.example.trip_bank`; debug logging prints request headers and bodies, including tokens.
- `admin-dashboard/` had its own `.git`, so the first push held only a link to it and not its code. Fixed on branch `phase-0`; it reaches GitHub at the next push.

**Tools on this computer**

- Present: Node 22.15, npm 11.11, Git 2.49, Docker 29.10 with Compose 5.8.
- Missing: Flutter, Dart, Java, Android SDK.
- Ports 5432, 6379, 1025 and 8025 are already used by other software here.

## Decisions

- 30 Dec 2026: Sell listings are free for everyone; no seller plan.
- 30 Dec 2026: payments through Stripe and PayPal, default currency USD, managed from the Payments page in admin.
- 30 Dec 2026: Stripe and PayPal are only for the owner's income (Premium, Business, Boost). Sellers put their own payment number on Sell posts; buyers pay them directly and send proof in chat. No in-app payment for items.
- 30 Dec 2026: the root compose file will take host ports from `.env`, because the default ports are busy on this computer. Other projects' containers are left alone.

## Needs the owner

| What | Needed by | Done |
|---|---|---|
| Install Flutter and Android Studio | Phase 0 (blocking) | |
| Revoke the Gmail app password in `backend/.env.example` | now | |
| Agree to one git repository at the root (removes `admin-dashboard/.git`) | Phase 0 | yes, 30 Dec 2026 |
| Assets exported from Figma into `docs/design/assets/` | Phase 1 | |
| Google OAuth client ids | Phase 1 | |
| Firebase project (push) | Phase 4 | |
| Confirm prices | Phase 8 | |
| Stripe and PayPal accounts (test keys are enough to build) | Phase 8 | |
| Google Play Console, payments profile, product ids | before a Play release | |
| Check the name "BarkSocial" for trademarks | before selling or launching | |
| Apple Developer account | Phase 10 | |
| Lawyer's view on live-animal sales | before public launch | |
| Server, domain, object storage | Phase 10 | |
