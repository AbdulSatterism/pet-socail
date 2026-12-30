# BarkSocial

A social network for pets (cats, dogs, birds, rabbits, others), launching in Bangladesh.
An owner signs up, then acts **as their pet**. Pets post, follow, make friends, chat, join events, and use Pet Hub to adopt, sell, find lost pets, ask for help and arrange playdates.

## Three codebases

| Folder | What | Stack |
|---|---|---|
| `backend/` | API, realtime, background jobs | Node.js LTS, TypeScript, Express 5, Prisma **7**, PostgreSQL, Redis, BullMQ, Socket.IO |
| `mobile/` | Android and iOS app | Flutter stable, Riverpod, go_router, dio |
| `admin/` | Admin dashboard | Next.js App Router, TypeScript, Tailwind, shadcn/ui, TanStack Query |

If these codebases already exist under other names, keep the existing names and structure. Never delete or regenerate existing code to match this document. Work with what is there and note the difference in `docs/PROGRESS.md`.

## Read before working

- `docs/01-PRODUCT.md`: features, business rules, money, legal limits
- `docs/02-DESIGN.md`: screens, tokens, Figma links, screens missing from Figma
- `docs/03-ARCHITECTURE.md`: API rules, realtime, queues, security
- `docs/schema.prisma`: target data model (validated against Prisma 7)
- `docs/04-PHASES.md`: the build plan
- `docs/PROGRESS.md`: what is done; update it at the end of every phase

Read only the sections the current phase needs, not everything every time.

## How to work

1. Build one phase at a time, in order. Finish it across backend, mobile and admin, then stop.
2. Each phase must leave the app running end to end. No fake screens, no buttons that do nothing, no `TODO` for work that belongs to the phase.
3. Work on a branch `phase-N`. Make small commits. Do not push, merge or force anything unless the user asks.
4. Before saying a phase is done, run the checks below and walk through the phase's "Done when" list. Report failures honestly.
5. If something needs the user (an account, a key, a store setup), build everything around it, make it work in dev with a safe fallback, and list it under "Needs the owner" in `docs/PROGRESS.md`.
6. Reply to the user in Bangla. Code, comments and commits are in English.

## Checks

```bash
# backend
npm run typecheck && npm run lint && npm test
# admin
npm run typecheck && npm run lint && npm run build
# mobile
flutter analyze && flutter test
```

## Rules that must not break

- **The profile is the actor.** Social requests carry `X-Profile-Id`. The server checks that the signed-in user owns that profile, every time.
- **Pin Prisma to 7** (`prisma@7 @prisma/client@7 @prisma/adapter-pg@7`). A plain `npm install prisma` now installs version 8, which this project does not use. Prisma 7 needs `prisma.config.ts`, the `prisma-client` generator and a driver adapter.
- **Never reset a database** or accept a `migrate dev` reset prompt without asking the user.
- **Money is an integer in the smallest unit plus a currency code** (USD 2.99 = 299, `USD`). **Selling is free**: never add a paid listing or seller plan. Buyers pay sellers directly outside the app, so never add checkout, orders, escrow or commission for items. Entitlements are granted only after the server verifies the purchase, never because the app says so.
- **Blocks apply everywhere**: feed, search, comments, chat, stories, events, listings, notifications.
- **Strip EXIF and GPS from every upload.** Public pages show area and city, never an exact home address.
- **Chat is Socket.IO + PostgreSQL. BullMQ is for background jobs only** (push, email, media, expiry).
- Prices, limits and ranking weights live in `Plan`, `BoostProduct` and `AppSetting`, not in code.
- No secrets in git. Every variable goes in `.env.example` with a dummy value.
