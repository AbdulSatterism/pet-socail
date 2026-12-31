# Progress

| Phase | Status | Notes |
|---|---|---|
| 0 Foundation | done, 30 Dec 2026 | Branch `phase-0`. All four "Done when" lines tested on this computer. iOS not tested (needs a Mac) |
| 1 Sign-up and login | done, 30 Dec 2026 | Branch `phase-1`. All four "Done when" lines tested on the Android emulator and in Chrome. Google login and iOS not tested |
| 2 Social graph | done, 31 Dec 2026 | Branch `phase-2`. All four "Done when" lines tested with two accounts on the Android emulator, and in Chrome. iOS not tested |
| 3 Feed and stories | done, 31 Dec 2026 | Branch `phase-3`. All four "Done when" lines tested on the Android emulator and in Chrome. iOS not tested |
| 4 Chat and notifications | done, 31 Dec 2026 | Branch `phase-4`. Chat tested between the Android emulator and a second live client. Real push tested on the emulator with the app open, in the background and closed. Google login: tested on the server, and in the app up to Google's own sign-in page; a full login still needs a person with a Google account. Real phone and iOS not tested |
| 5 Reels | done, 31 Dec 2026 | Branch `phase-5`. Backend video pipeline (ffmpeg), reels feed, view counting and admin media view tested with real videos (backend 137/137). Mobile player, composer, profile reels tab and retry covered by `flutter analyze` + widget tests (65/65). The failed-video message and retry are tested. End-to-end playback of an uploaded 60s video, the >60s refusal, and the smoothness/one-sound/memory of swiping 20 reels need a real device run (see note) — the seed makes 20 playable reels for it. iOS not tested |
| 6 Pet Hub | next | |
| 7 Events | not started | |
| 8 Earning | not started | |
| 9 Admin complete | not started | |
| 10 Release | not started | |

## How to run

First time: `npm run setup` in the root folder. Then, each in its own terminal:

| Command | What | Address |
|---|---|---|
| `npm run services` | PostgreSQL, Redis, Mailpit | Mailpit: http://localhost:8035 |
| `npm run api` | API | http://localhost:4000/docs |
| `npm run worker` | Background jobs | |
| `npm run admin` | Admin | http://localhost:3000 |
| `flutter emulators --launch barksocial`, then `npm run app` | Android app | |

Dev admin accounts: `admin@`, `moderator@`, `support@`, `finance@barksocial.test`, password `ChangeMe-Admin-1`.
The first login shows a QR code for an authenticator app. Lost it? In `backend/`: `npm run admin:reset-totp -- admin@barksocial.test`.
Dev app accounts: `owner1@` to `owner20@barksocial.test`, password `Demo-Pets-1`. Codes for new accounts arrive in Mailpit.
On a computer with 16 GB, build the app before starting the emulator; both together run out of memory.
Checks: `npm run check:backend`, `npm run check:admin`, `npm run check:app`.

## Existing code (filled in Phase 0)

This is the audit from before Phase 0, 30 Dec 2026 on Windows 11. All three were generic starters.

| Plan name | Folder here | State |
|---|---|---|
| `backend/` | `backend/` | Express 4.21, Prisma 7.2, TypeScript, zod 4. Auth and user modules only |
| `admin/` | `admin-dashboard/` | Untouched Create Next App: Next 16.5, React 19.3, Tailwind 4.3 |
| `mobile/` | `app-flutter/` | Leftover "trip_bank" starter (bloc, provider, dio, go_router), one login page |

Keep these folder names. Where the docs say `mobile/` or `admin/`, read `app-flutter/` or `admin-dashboard/`.

**Checks run in the audit**

| | Result |
|---|---|
| backend typecheck, build | pass |
| backend lint | pass, 1 warning |
| backend test | no tests; the script always exits 1 |
| backend start | starts on a throwaway database; sign-up returns 200, but no email was sent (no SMTP server in the test) |
| admin type check (`tsc`), lint | pass; there is no `typecheck` script |
| admin build | failed once, then passed. The starter downloads Google Fonts during the build and that connection is unreliable here; bundle the fonts |
| mobile analyze, test | **not run**, Flutter is not installed |

**Problems found.** All fixed in Phase 0, except that the starter's auth code waits for Phase 1 (see Decisions).

- `backend/.env.example` held real-looking email credentials; it now has sample values only.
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
- Were missing, now installed for this user in `C:\Users\abdul\develop`: Flutter 3.50.4, JDK 17, Android SDK 36, emulator `barksocial`.
- Ports 5432, 6379, 1025 and 8025 are already used by other software here.

## Decisions

- 30 Dec 2026: Sell listings are free for everyone; no seller plan.
- 30 Dec 2026: payments through Stripe and PayPal, default currency USD, managed from the Payments page in admin.
- 30 Dec 2026: Stripe and PayPal are only for the owner's income (Premium, Business, Boost). Sellers put their own payment number on Sell posts; buyers pay them directly and send proof in chat. No in-app payment for items.
- 30 Dec 2026: the root compose file will take host ports from `.env`, so they can be changed. Other projects' containers are left alone.
- 30 Dec 2026: the app is in English only for now (owner). Text stays in `lib/l10n` so a language can be added later.
- 30 Dec 2026: Docker host ports are 5442, 6389, 8035 and 1035, because the defaults are busy on this computer.
- Backend keeps its `src/app/modules` layout. The starter's `/auth` and `/user` routes are not mounted: they returned password hashes, stored codes in plain text and used the old user table. Phase 1 replaced them, and the starter's upload code, with new modules.
- Mobile keeps `lib/app` and `lib/features/core`. Unused starter files stay in place and are listed in `analysis_options.yaml`. Their packages (bloc, quill, sound and others) were removed.
- Flutter 3.50 deprecates `package:flutter/material.dart`, so widgets import `package:material_ui/material_ui.dart`.
- The app id is `com.barksocial.app` on Android and iOS. It can change until the first store release.
- Only finished pages are linked in the admin sidebar, and the app's top bar gets Messages, Search and Notifications in the phases that build them.
- Socket guests are allowed outside production only, for the connection check in debug builds.
- `kotlin.incremental=false`: the project and the pub cache are on different drives, which breaks Kotlin's cache on Windows.
- Phase 1: only full name, city, area, pet name and species are required. Pictures, breed and bio can be skipped, so nobody gets stuck at sign-up.
- Phase 1: files are stored on the server's disk (`UPLOAD_DIR`) behind a storage interface. The S3 driver comes in Phase 10 with the owner's bucket.
- Phase 1: every request checks the session in the database, so logout and suspension work at once instead of after 15 minutes.
- Phase 1: every admin must use two-step login. Suspending is for `SUPER_ADMIN` and `MODERATOR`; all roles can read users.
- Phase 1: limits (codes per hour, logins, pets per account) are in `AppSetting`, with defaults in `backend/src/util/settings.ts`. The dev seed raises the limits per address.
- Phase 1: the sign-up text says "I accept the terms", without a link. The terms and privacy pages come in Phase 10 and the link must be added then.
- Phase 1: in production, `ENCRYPTION_KEY` must be set once and kept safe. Changing it makes every admin set up two-step login again.
- Phase 2: a friend is two pets; pages have followers only, on both sides. One owner's own profiles cannot follow or befriend each other.
- Phase 2: unfriending keeps the follows; blocking removes everything. Only the side that blocked can unblock.
- Phase 2: an owner with a suspended, banned or deleting account is invisible to others, with all pets and pages.
- Phase 2: a moderator can hide one profile; the owner still sees it, but it cannot act. The other pets stay visible.
- Phase 2: one decision on a report closes all open reports about the same profile. Reporting again later opens a new one.
- Phase 2: a warning goes out by email. In-app notifications come in Phase 4.
- Phase 2: the Message button and "who may message me" come with chat in Phase 4, and posts on the profile in Phase 3, so no button does nothing.
- Phase 2: there is no "delete one pet" yet; the plan does not list it.
- Phase 2: after the 14 days an empty user row stays, because payments and moderation records point to it. All personal data and files are removed.
- Phase 2: search uses the PostgreSQL extension `pg_trgm`; the migration creates it. The production database user must be allowed to.
- Phase 3: posts and stories hold pictures only. Video, with its processing job, comes with Reels in Phase 5.
- Phase 3: the app uploads and waits for every picture before it publishes, so a post is never half ready. The status `PROCESSING` is kept for video.
- Phase 3: the app makes the id of a post, comment or story. Sending it again after a lost answer returns the same one.
- Phase 3: an upload goes on while the app is open, on any page. It is not kept when the app is closed by force.
- Phase 3: the feed ranks up to 300 posts of follows and friends and 300 of others, and keeps that order for 30 minutes per scroll. Weights are in `AppSetting` (`feed.*`).
- Phase 3: friends see all posts of a friend, also when one of them stopped following. A post hidden by a moderator is hidden from its author too.
- Phase 3: deleted posts are removed for good after 30 days (`content.purgeDays`), stories one day after they end. Reported ones wait until the report is decided.
- Phase 3: answering a story by message comes with chat in Phase 4, so the viewer has only the paw for now.
- Phase 3: share links open a public page of the API (`PUBLIC_URL/share/p/<id>`) with an "Open in the app" button (`barksocial://`). Links that open the app directly need the owner's domain (Phase 10).
- Phase 3: the demo pictures are drawings made by the seed, so they need no licence.
- Phase 4: messages are sent over the socket and saved once per `clientId`. The app keeps unsent ones on the phone, also after a restart.
- Phase 4: a chat is between two profiles, not owners. Each own pet has its own list; notifications are for all pets together.
- Phase 4: a stranger may write 5 messages before an answer and start 20 chats a day (`chat.*` in `AppSetting`). Strangers see neither "online" nor "seen" until they are accepted.
- Phase 4: "delete" removes a message or chat for that side only. There is no "delete for everyone"; the plan does not list it.
- Phase 4: chat pictures have secret addresses in the public storage, like post pictures. They are not in any list.
- Phase 4: a user who has the app open gets no push. The app closes its connection in the background, so push starts then.
- Phase 4: Firebase now addresses phones by installation id (`fid`); tokens are being retired, so both sides use the id.
- Phase 4: moderators see a reported message only, never the rest of the chat. The author of hidden content is told, without the staff's reason.
- Phase 4: announcements can be sent by `MODERATOR` and `SUPER_ADMIN`. They go out at once and cannot be taken back.

- Phase 4: with the app open, a new message shows a small banner with "Open" instead of a push. If the server is not sure the phone is still connected, the push waits 50 seconds and looks again.
- Phase 4: a phone is forgotten when Firebase says it is gone (`UNREGISTERED` or `SENDER_ID_MISMATCH`). Other errors are retried and never delete a phone.
- Phase 4: logout ends the live connection on both sides. Before 31 Dec 2026 the app kept it open, so the old user still looked online.
- Phase 4: the Google web client id is public, so it is the default in `lib/app/config/env.dart`. The client secret and Firebase Auth are not used.
- Phase 5: a reel is a post of kind `REEL` with one `VIDEO`. No schema migration was needed; the model already had `PostKind.REEL`, `ContentStatus.PROCESSING`, `MediaType.VIDEO`, `Media.playbackKey`/`durationMs` and `Post.viewCount`.
- Phase 5: video limits are 100 MB and 60 s (`01 §4`). The size cap is enforced at presign and again while the bytes stream in (a clean 413, the source is drained so the socket is not reset); the duration cap is enforced by the ffmpeg job after upload, which fails a longer video. The app also checks duration before uploading, so a too-long video is refused on the phone.
- Phase 5: ffmpeg runs from the bundled `ffmpeg-static`/`ffprobe-static` binaries by default; `FFMPEG_PATH`/`FFPROBE_PATH` override them. The job makes a 720p H.264 MP4 (faststart, `-map_metadata -1` to strip metadata and GPS) and one WebP cover, then marks the post `ACTIVE`. The raw upload is kept only while a video is `FAILED`, so a retry can run again.
- Phase 5: a reel view is counted once per viewer per `reel.viewWindowHours` (Redis dedup, like the rate limits), never for the owner — no new table.
- Phase 5: reels rank with their own weights and a `reels:` snapshot, separate from the feed; only the reel on screen plays, and the next one is preloaded (`video_player`).
- Phase 5: the seed makes 20 short portrait reels as real H.264 MP4s (a looped pet drawing, no licence needed), so the vertical player and feed can be tried without an upload.
- Assets (31 Dec 2026): the owner supplied the real logo. Brand files live in `app-flutter/assets/brand/` (`logo.svg` orange tile, `logo_light.svg` light tile, `paw.svg`, `welcome.webp` the dog-and-cat picture, plus `icon.png`/`icon_foreground.png`/`splash_mark.png` masters for the generators). `AppLogo` and the welcome page now use them. The launcher icon and native splash are generated with `flutter_launcher_icons` and `flutter_native_splash` (orange `#F97316` background, white mark); regenerate with `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`. Removed the unused starter `image_constants.dart`.

### Push and Google login

Firebase project `pet-social-77f1e`. These files are not in git; a new computer needs its own copy:

- `backend/secrets/firebase-admin.json`, the Admin SDK key. `FIREBASE_CREDENTIALS_FILE` in `backend/.env` holds its path. Without it, a push is only logged. Docker mounts the folder; it is never copied into an image.
- `app-flutter/android/app/google-services.json`. Without it the app builds and runs, but gets no push.
- `GOOGLE_CLIENT_IDS` in `backend/.env` holds the web client id. The app must use the same one.

Google login works only in an app signed with a key whose SHA-1 is in Firebase. The debug key of this computer is there.

## Needs the owner

| What | Needed by | Done |
|---|---|---|
| Agree to one git repository at the root (removes `admin-dashboard/.git`) | Phase 0 | yes, 30 Dec 2026 |
| Assets exported from Figma into `docs/design/assets/` | later (owner, 31 Dec 2026) | logo, launcher icon, splash and the welcome illustration supplied 31 Dec 2026; other screen art still placeholder |
| Confirm the app id `com.barksocial.app` | before the first store release | used in the owner's Firebase project, 31 Dec 2026 |
| Google OAuth client id (web) | Phase 4 | yes, 31 Dec 2026 |
| Try Google login once with a real account: a new user, and an email that already has an account | before release | |
| Try reels on a real device: upload a 60s video (plays soon after), check a longer one is refused, and swipe the 20 seeded reels for smoothness, one sound and steady memory | Phase 5 | |
| SHA-1 of the release key and of Play App Signing in Firebase | before a release build | |
| iOS: `GoogleService-Info.plist`, iOS client id, APNs key | when iOS is built (needs a Mac) | |
| Firebase project (push) | Phase 4 | yes, 31 Dec 2026 |
| Confirm prices | Phase 8 | |
| Stripe and PayPal accounts (test keys are enough to build) | Phase 8 | |
| Google Play Console, payments profile, product ids | before a Play release | |
| Check the name "BarkSocial" for trademarks | before selling or launching | |
| Apple Developer account | Phase 10 | |
| Lawyer's view on live-animal sales | before public launch | |
| Server, domain, object storage | Phase 10 | |
