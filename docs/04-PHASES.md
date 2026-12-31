# Build plan

Eleven phases, 0 to 10. Each one ends with something you can open and use. After Phase 7 the app is complete enough for a closed test; Phases 8 to 10 add money, full admin and release.

---

## Phase 0: Foundation

Read: 03 §1, §2, §3, §10.

**First, audit.** List what already exists in the three codebases: versions, structure, what runs, what is broken. Write it in `PROGRESS.md`. Keep everything that works.

**Tools.** Check Docker, Node, Flutter. If one is missing, detect the operating system, give the official install steps, and stop until it is there. Do not run installers that need an admin password without asking.

- Backend: TypeScript, Express 5, zod env, pino, error handler, Prisma 7 pinned with `prisma.config.ts` and `@prisma/adapter-pg`, first migration from `docs/schema.prisma`, Redis, BullMQ with one test job, Socket.IO with Redis adapter, `/health`, `/ready`, `/docs`, Vitest.
- Mobile: theme from 02 §1, router with the five-tab shell, dio client, l10n (English only), shared widgets (button, input, sheet, avatar, skeleton, empty, error).
- Admin: Next.js, Tailwind, shadcn/ui, layout with sidebar, login page, API client typed from OpenAPI.
- Root: `docker-compose.yml`, `.env.example` for each codebase, `.gitignore`, `Makefile` or npm scripts, GitHub Actions running all checks.

**Done when**
- [x] `docker compose up -d` gives healthy Postgres, Redis and Mailpit
- [x] API, worker, admin and the app start with one documented command each
- [x] A test job goes through BullMQ and a test socket event reaches the app
- [x] All checks pass locally

---

## Phase 1: Sign-up, login, profiles set up

Read: 01 §1, §2; 02 §2, §3; 03 §4, §7. Pictures 01 to 04.

- Backend: email sign-up with OTP, password, login, refresh, logout, forgot password, Google login, sessions; cities and areas; owner profile; pet profile with an automatic unique handle made from the pet's name; media upload with image processing.
- Mobile: splash, onboarding, sign-up choice, email, OTP, create password, login, reset, owner setup, pet setup. Resume at the right step if the app closes halfway.
- Admin: admin login with roles and two-step login; Users list and detail.

**Done when**
- [x] A new user goes from splash to the Home tab with a pet profile, using the code from Mailpit
- [x] Closing the app halfway resumes at the same step; staying logged in survives a restart
- [x] Wrong, expired and repeated codes behave as 03 §4 says (tests)
- [x] The new user shows up in admin; a suspended user is signed out and cannot log in

---

## Phase 2: Social graph and settings

Read: 01 §3, §8; 02 §3, §4. Pictures 10 to 12.

- Backend: follow (with approval for private profiles), friend request / accept / decline / cancel / unfriend, mute, block, report, search for profiles, suggested profiles, `visibilityFilter`, account deletion with the 14-day wait.
- Mobile: own profile, other profile with every state in the pictures, Add friend, friend requests, followers / following / friends lists, edit pet, add pet, switch profile, create page, search, blocked list, report sheet, settings, delete account.
- Admin: Profiles & pages, first version of the Reports queue, warn / suspend / ban with reason.

**Done when**
- [x] Two test accounts can follow, become friends, unfriend, mute, block and report each other
- [x] After a block, neither side finds the other in search, lists or by direct link, with any of their pets
- [x] Switching from pet A to pet B changes who acts; using a profile you do not own returns 403
- [x] A report appears in admin and can be resolved

---

## Phase 3: Feed, posts, stories

Read: 01 §4; 03 §6, §7. Pictures 05 to 07, 09, 10.

- Backend: create / edit / delete post, multiple photos, hashtags, feed ranking, paws, comments with replies, saves, stories with 24-hour expiry and viewers, share link.
- Mobile: home feed, stories row, composer with progress and retry, "more / less" caption, reactions sheet, comments sheet, story viewer and composer, saved posts, post detail, profile grid.
- Admin: Content page with hide and restore.

**Done when**
- [x] A 10-photo post uploads, survives a dropped connection, and appears in a follower's feed
- [x] Paw, comment, reply and save work at once and are correct after a refresh
- [x] Uploaded photos contain no GPS data (test)
- [x] A story disappears after it expires; hidden posts vanish from every list

---

## Phase 4: Chat and notifications

Read: 01 §3; 03 §5, §6. Pictures 08, 09, 11.

- Backend: conversations, message requests, text and image messages, shared post card, typing, read state, online state, unread counts, delete for me; notification centre, grouping, preferences; FCM push through BullMQ.
- Mobile: messages list, chat, requests, notification screen, badges, push opening the right screen, notification settings.
- Admin: Announcements.

**Done when**
- [x] Two phones or emulators chat in real time; offline messages arrive on reconnect, in order, without duplicates
- [x] A stranger's message lands in requests; a blocked owner cannot send
- [x] Push works for a closed app (needs the owner's Firebase project) and works as a logged message without it

---

## Phase 5: Reels

Read: 01 §4; 03 §7. Picture 19.

- Backend: video upload, ffmpeg job, reels feed, view counting.
- Mobile: vertical player with preload, paw / comment / save, follow button, upload with cover, reels tab on the profile.
- Admin: reels in Content, failed media jobs visible.

**Done when**
- [~] A 60-second phone video plays back within a reasonable time after upload; a longer one is refused before uploading — pipeline verified by backend tests (transcode, >60s rejection) and the app refuses >60s before uploading; on-device playback not yet run (needs a device)
- [~] Swiping through 20 reels stays smooth, with only one sound playing and steady memory use — 20 reels seeded and the one-player/preload logic is in place; smoothness and memory need a device run
- [x] A failed video shows a clear message and can be retried

---

## Phase 6: Pet Hub

Read: all of 01 §5. Pictures 16 to 18.

- Backend: listings in five categories with their own rules, filters (category, city, area, species, price, nearby), save, share, close, renew, expiry, review rules, blocked species, licence document, nearby lost-pet alert, listing card in chat, seller payment methods (01 §5), payment details card and payment proof in chat, blocked numbers.
- Mobile: grid, category chips, location filter, detail with "Chat with owner", create and edit form that changes with the category, my listings, payment methods, payment details sheet, send proof, mark received, safety texts.
- Admin: Review queue for listings with licence viewing, Pet Hub list, search and block by payment number.

**Done when**
- [ ] Each category can be posted, found, chatted about and closed
- [ ] A bird Sell listing cannot go live without a licence and approval; a blocked species goes to review
- [ ] A Lost post alerts other owners in that area and nobody else
- [ ] A seller adds a number to a Sell post, a buyer copies it, sends a proof in chat, and the seller marks it received; no other category accepts a number
- [ ] A number never appears in lists, search, share links, logs or push text, and a blocked number cannot be used by any account (tests)
- [ ] Exact address and coordinates are never sent to other users

---

## Phase 7: Events

Read: 01 §6. Pictures 13 to 15.

- Backend: create, edit, cancel, respond, capacity, reminders, nearby and upcoming lists, approval of a host's first event.
- Mobile: list, response sheet, details with map link and "add to calendar", host form, my events, attendee list for the host.
- Admin: Events, event review.

**Done when**
- [ ] Interested, Going and Not interested update counts correctly, including two people taking the last place at the same moment (test)
- [ ] Reminders go out once; a change or cancellation tells everyone who responded

**Checkpoint:** install a release build on real phones and let 10 to 20 pet owners use it before Phase 8.

---

## Phase 8: Earning

Read: 01 §7; 03 §8.

- Backend: plans, boost products, `getEntitlements`, Stripe and PayPal with webhooks, store billing for store builds, `DEV_MOCK` provider, promoted slots with fair rotation, free monthly boost, profile-view history.
- Mobile: Premium page, Business page plan, web checkout for Stripe and PayPal, boost flow, My subscription, restore purchases, Premium badge, "Promoted" label, boost results, who viewed me.
- Admin: **Payments** (Stripe and PayPal status, on/off, transactions, refunds, failed webhooks; see 02 §5 and 03 §8), Plans & boosts, Revenue by provider, Ad banners, give or remove a plan by hand (audited).

**Done when**
- [ ] With `DEV_MOCK`: buy, renew, cancel, expire and refund each change what the user can do, correctly
- [ ] A fake or reused purchase token gives nothing (tests)
- [ ] Stripe test mode and PayPal sandbox: subscribe, renew, cancel, refund and a failed payment each work; a repeated or forged webhook changes nothing (tests)
- [ ] In admin: a payment from each provider appears within a minute, a refund made there ends the plan, and switching a provider off removes it from checkout
- [ ] Only `FINANCE` and `SUPER_ADMIN` can open Payments; no full key is ever sent to the browser (tests)
- [ ] A free user can post Sell listings without paying; only the daily spam limit applies
- [ ] At most 1 promoted item in 6, always labelled, never to someone who blocked the owner
- [ ] A store build never shows Stripe or PayPal for digital plans where the store forbids it

---

## Phase 9: Complete the admin

Read: 02 §5.

- Every page in the table finished: filters, bulk actions, CSV export, empty and error states.
- Overview charts from `DailyMetric`, verification review, settings editor, roles and permissions on each route and button, audit log with before and after.
- Playwright tests for login, review, ban, plan edit.

**Done when**
- [ ] Each role sees and can do only what it should, checked on the API and not only in the UI (tests)
- [ ] Changing a limit or price in admin takes effect in the app without a deploy
- [ ] Every write action is in the audit log

---

## Phase 10: Harden and release

- Load test feed, chat and search with k6 on 100,000 profiles and 1 million posts; fix slow queries and add indexes.
- Security pass: ownership checks on every route, rate limits, dependency audit, upload abuse, admin exposure.
- Accessibility labels, large text, text overflow, low-end Android, offline mode.
- Production: Dockerfiles, compose or a host's config, HTTPS, daily database backup **and a tested restore**, Sentry, uptime check, a staging copy.
- Store: Sign in with Apple, privacy policy and terms, public account-deletion page, data-safety answers, screenshots, demo account for reviewers.
- `docs/RUNBOOK.md`: deploy, roll back, restore, rotate keys, handle an abuse report.

**Done when**
- [ ] The backup has been restored on a clean machine
- [ ] A signed Android build passes Play's pre-launch report
- [ ] The owner can deploy and roll back using only the runbook
