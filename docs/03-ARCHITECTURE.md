# Architecture

```
Flutter app ──HTTPS──┐                        ┌── PostgreSQL (data)
             ──WSS───┤── backend: API ────────┤── Redis (cache, rate limit, Socket.IO, BullMQ)
Admin (Next.js) ─────┘        │               └── Object storage (S3-compatible)
                              └── backend: worker (BullMQ: media, push, email, expiry)
```

One backend codebase, two processes: `npm run start:api` and `npm run start:worker`.

## 1. Local setup

`docker-compose.yml` at the root:

| Service | Image | Port |
|---|---|---|
| postgres | `postgres:17-alpine` | 5442 |
| redis | `redis:7-alpine` with `--maxmemory-policy noeviction` (BullMQ needs it) and append-only on | 6389 |
| mailpit | `axllent/mailpit` (catches dev email) | 8035 (web), 1035 (SMTP) |

- These host ports avoid the defaults, which other local projects often use. Change them in a root `.env`.
- Health checks and named volumes on all. Bind ports to `127.0.0.1`.
- `docker compose up -d` starts only these three. API, worker and admin run on the host in dev for fast reload. A `full` profile also runs them in containers.
- API on 4000, admin on 3000. The Android emulator reaches the host at `10.0.2.2`; a real phone needs the computer's LAN IP. Pass it with `--dart-define=API_URL=...`.

## 2. Backend layout

```
backend/src/
  config/      env parsed with zod; the process stops on a missing variable
  lib/         prisma, redis, logger (pino), mailer, storage, push, errors
  middleware/  auth, active-profile, rate-limit, validate, error
  modules/     auth users profiles social feed posts stories reels chat
               notifications listings events billing boosts reports admin
  queues/      queue definitions, workers, schedulers
  realtime/    socket auth, rooms, handlers
  app.ts  api.ts  worker.ts
```

Each module: `routes → controller → service`, with zod schemas beside them. Only services touch Prisma.

## 3. API rules

- Base path `/api/v1`. Admin under `/api/v1/admin` with separate tokens and `AdminUser` accounts.
- Headers: `Authorization: Bearer`, `X-Profile-Id` for social routes.
- Success `{ "data": ..., "meta": { "nextCursor": ... } }`. Error `{ "error": { "code": "LISTING_DAILY_LIMIT", "message": "...", "details": ... } }`. The app switches on `code`, never on text.
- Cursor pagination everywhere in the app. Page numbers only in admin tables.
- OpenAPI generated from the zod schemas and served at `/docs` in dev. Admin types are generated from it.
- Counters change in the same transaction as the row they count. A nightly job corrects drift.
- One shared `visibilityFilter(viewer)` applies blocks, privacy, moderation status and deleted accounts. Every list uses it.

## 4. Auth

- Password: argon2id. Minimum 8 characters.
- OTP: 6 digits, stored hashed, 10 minutes, 5 attempts, resend after 60 seconds, at most 5 an hour per email and per IP. The reply is the same whether or not the email exists.
- Access token 15 minutes. Refresh token 30 days, rotated on each use; reuse of an old one revokes the whole family. Stored in `flutter_secure_storage`.
- Google: the app sends the ID token and the server verifies it. If the email exists, link only when Google says the email is verified.
- Admin: httpOnly cookie, roles, TOTP two-step login, audit log on every write.

## 5. Realtime (Socket.IO)

Redis adapter from day one. Token checked on connect. Rooms: `user:{id}`, `conversation:{id}`.

| Direction | Events |
|---|---|
| Client → server | `message:send`, `message:read`, `typing:start`, `typing:stop` |
| Server → client | `message:new`, `message:ack`, `message:read`, `typing`, `presence`, `notification:new`, `counters` |

Message flow: the app creates `clientId` → server checks blocks and policy → saves to PostgreSQL → emits `message:new` → if the receiver is offline, a push job is queued. After reconnecting, the app fetches everything since its last message. The unique key `(senderId, clientId)` stops duplicates.

## 6. BullMQ queues

| Queue | Jobs |
|---|---|
| `email` | OTP, security alerts, receipts |
| `push` | FCM; removes dead tokens |
| `media` | Image: strip EXIF, resize to 320 / 1080, WebP. Video: ffmpeg to 720p H.264 MP4, thumbnail. |
| `notifications` | Fan-out and grouping ("Ghost and 12 others") |
| `lifecycle` | Every few minutes: expire stories, listings, boosts, plans; event reminders |
| `billing` | Verify and refresh subscriptions, process store notifications |
| `cleanup` | Nightly: orphan uploads, account deletion, counter repair |
| `metrics` | Nightly: fill `DailyMetric` |

All jobs are safe to run twice, retry 5 times with exponential backoff, and keep failed jobs. Bull Board is mounted for super admins only.

## 7. Media

- `StorageProvider` with two drivers: `local` (a folder, for dev) and `s3` (Cloudflare R2, AWS S3 or similar in production).
- Flow: `POST /media/presign` → app uploads directly → `POST /media/:id/complete` → the `media` job processes it → status `READY`. A post stays `PROCESSING` until its media is ready.
- Check the real file type from its bytes, not its name. Limits: image 10 MB, video 100 MB and 60 seconds.
- Two buckets: public media, and private documents (licences, identity) that open only for admins through short-lived signed URLs.

## 8. Billing

```ts
interface PaymentProvider {
  verifyPurchase(input): Promise<VerifiedPurchase>
  handleNotification(payload): Promise<void>
}
```

- Providers: `STRIPE` and `PAYPAL` (main), `GOOGLE_PLAY` and `APPLE_IAP` (store builds), `MANUAL`, `DEV_MOCK`. See 01 §7 for which channel applies where.
- Stripe: Checkout Sessions and the customer portal. PayPal: Subscriptions and Orders. Grant a plan only from a webhook whose signature was verified; store each event id and ignore repeats. The return page only shows status.
- Admin controls (`FINANCE` and `SUPER_ADMIN` only): turn each provider on or off, see its status, refund, retry a failed webhook. Every one of these is in the audit log. If one provider is off or down, checkout shows only the other.
- Refunds go through the provider's API, never by editing the database. The plan or boost ends when the refund webhook arrives.
- Secret keys and webhook secrets stay in `.env`. The admin panel shows only "connected" and the last 4 characters, and can never show or return a full key.
- Money goes straight to the owner's own Stripe and PayPal accounts. The app never holds a balance and never stores card numbers.
- **Billing never touches user-to-user sales.** Seller payment methods are plain contact details in the `listings` module. No amounts, balances or order states are stored for them.
- `DEV_MOCK` lets the whole flow be tested before the store accounts exist. The server refuses to start in production if it is enabled.
- Store builds: the app uses the `in_app_purchase` package, sends the purchase token to the server, and the server checks it with the store. Then it acknowledges the purchase. Google refunds a purchase that is not acknowledged within 3 days.
- Real-time developer notifications (Google) and App Store Server Notifications update renewals, grace periods and refunds. A daily job re-checks active plans.
- One function, `getEntitlements(userId)`, is the only place that decides what a user may do. Cache it in Redis for 5 minutes and clear it on change.

## 9. Security and quality

- Helmet, CORS allow-list for admin, zod on every input, request size limits.
- Redis rate limits: login 10 / 15 min per IP, posts 20 / hour, comments 60 / hour, messages 60 / min, new message requests 20 / day, follows 200 / day, opening sellers' payment numbers 20 / day.
- Seller payment numbers: encrypted at rest, plus a keyed hash for admin search and blocking. Every reveal is recorded. Never in logs, search indexes, push text or share pages. Deleted with the account.
- Pino logs with request ids; never log tokens, codes, passwords or message text. Sentry hook in all three codebases, off when no key is set.
- `/health` and `/ready` endpoints.
- Tests: Vitest + Supertest against a separate test database. Must be covered: auth, block rules, message policy, listing daily limit, webhook signatures and repeats, purchase verification, admin roles.
- Seed: 8 Dhaka areas and 4 other cities, 20 owners, 30 pets, 5 pages, 100 posts, 30 listings, 8 events, 1 admin of each role. Use generated names and freely licensed pictures.

## 10. Mobile layout

```
mobile/lib/
  core/      theme, router, api client, storage, socket, widgets, l10n
  features/  auth profile social feed stories reels chat notifications
             pethub events billing settings    (each: data / domain / ui)
```

- Riverpod with code generation, freezed models, dio interceptors for tokens and refresh (one refresh at a time).
- The app is in English only for now. All text still goes through l10n, so a language can be added later.
- Like, follow and save update at once and roll back on error.
- Only one reel player is active; preload the next one.
- Key packages: `go_router`, `cached_network_image`, `video_player`, `image_picker`, `socket_io_client`, `flutter_secure_storage`, `firebase_messaging`, `google_sign_in`, `in_app_purchase`, `geolocator`, an Iconsax icon package.
