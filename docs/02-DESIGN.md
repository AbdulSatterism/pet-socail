# Design

Figma file: https://www.figma.com/design/mX4D5tolzGkibw52yP4r54/Pet-Social-media

The pictures in `docs/design/` show every mobile screen. Use them first. If a Figma MCP server is connected, use it for exact spacing, but sparingly: a free Figma plan has a small monthly limit on MCP calls. Call it on one section at a time with the links below.

Ignore the "Trash" page in Figma (old ideas). The "Admin Dashboard" page is **empty**, so the admin design is described in section 5.

## 1. Tokens

Colours are the Tailwind palette, sampled from the file.

| Token | Hex | Use |
|---|---|---|
| primary | `#EA580C` | buttons, active tab, links, logo |
| primary-200 | `#FED7AA` | selected "Interested / Going" button |
| primary-100 | `#FFEDD5` | unread notification, icon circle |
| primary-50 | `#FFF7ED` | light highlight |
| surface | `#FFFFFF` | cards, sheets, app bar |
| background | `#F8FAFC` to `#F1F5F9` | screen, soft vertical gradient |
| field / placeholder | `#E2E8F0` | search box, image placeholder, incoming message |
| button-secondary | `#CBD5E1` | Message, Following, Google button |
| text | `#020617` / `#1E293B` | headings / body |
| text-muted | `#64748B` | owner line, time, hints |
| danger | `#DC2626` | Block, delete |

- Font: **Plus Jakarta Sans** (matched by eye; confirm in Figma). Bundle it. Weights 400, 500, 600, 700. Add **Noto Sans Bengali** as the fallback so Bangla text looks right.
- Type sizes: xs 12/18, sm 14/20, md 16/24, lg 18/28, xl 20/30, display-xs 24/32. Only xs was read from the file; confirm the rest.
- Frame: 402 × 874. Side padding 16. Buttons are full pills. Inputs radius about 12, cards about 20, bottom sheets about 32 on top corners.
- Icons: Iconsax (named "vuesax" in Figma), linear for normal, bold for active. The paw replaces the heart.
- White on `#EA580C` has a contrast of about 3.6:1, which passes WCAG AA only for large text. Keep it as the brand button, always semibold, and never use orange for small body text.

## 2. Screens in Figma

| Section | Screens | Link | Pictures |
|---|---|---|---|
| Login & Authentication | Splash, Onboarding, Sign-up choice, Login, Verify (reset), New password, Sign-up, Verify (sign-up), Create password | `?node-id=6175-5176` | 01, 02, 03 |
| Profile Setup | Owner profile, Primary pet profile | `?node-id=6175-5177` | 04 |
| Home | Feed, Feed expanded, Reactions, Comments, Messages, Chat, Story viewer, Search, Create post, Notifications, Pet profile (4 states) | `?node-id=6175-5178` | 05 to 12 |
| Events | List, responded state, Response sheet, Details (3 states), Host an event | `?node-id=6185-1923` | 13, 14, 15 |
| Pet Hub | Grid with filters, Details (Lost & Found), Details (Sell), Create listing, Category menu | `?node-id=6330-3419` | 16, 17, 18 |
| Reels | Player, Comments | `?node-id=6334-2137` | 19 |
| Design System | Colours, Typography, Components | `?node-id=4-2` | none |

Bottom bar, in order: Home, Events, Pet Hub, Reels, Profile. Use this one, not the older bar with the raised paw button on the Design System page. The top bar on every main tab has the BarkSocial name, Messages, Search and Notifications.

## 3. Changes to make while building

| Where | In Figma | Build |
|---|---|---|
| Login, both Sign-up screens, Verify | Phone number with +880 | Email. Main button "Continue with email". |
| Sign-up choice | "Don't have account? Sign Up" | "Already have an account? Log in" |
| Onboarding | "Lets Go" | "Let's go" |
| Create post | "What your pet been up to?" | "What has your pet been up to?" |
| Create listing | "Upload Event Cover Photo" | "Upload photos" |
| Create listing | Price always visible, greyed out | Show Price only for Sell |
| Create listing | No payment field | For Sell, add "How buyers pay you": pick a saved method or add one |
| Listing details (Sell) | Chat with Owner only | Add a "Payment details" button that opens a sheet with copy buttons and the safety text |
| Host an event | Date and one time | Add end time and optional capacity |
| Pet profile | Follow and Message only | Add "Add friend", in the ••• sheet and as a small button beside Message |

## 4. Screens to add (same style, not in Figma)

- **Profile tab:** own profile, edit pet, add pet, switch profile, create page, followers / following / friends lists
- **Friends:** request list with Accept and Decline
- **Create:** story composer, reel upload with cover, media picker, upload progress
- **Search:** results in tabs (Pets, Pages, Posts, Listings, Events)
- **Messages:** Message requests, listing card inside chat, payment details card, "Send payment proof" (photo and transaction id), "Payment received" label
- **Saved** posts and listings, **My listings**, **My events**, **Edit listing / event**
- **Money:** Premium page, Business page plan, Boost flow, web checkout (Stripe, PayPal), My subscription, Restore purchases
- **Settings:** account, my payment methods (for sellers), privacy, notifications, blocked list, language (Bangla / English), help, terms, delete account
- **Report** sheet with reasons, **Verification** request
- **States for every screen:** loading skeleton, empty, error with retry, offline

## 5. Admin dashboard (no Figma, build to this)

Left sidebar, white surface on `#F8FAFC`, the same orange for primary actions only. Dense tables with server-side search, filter, sort and pages. Each row opens a detail page. Every destructive action asks for a reason and is written to the audit log.

| Page | Content |
|---|---|
| Overview | New users, daily active users, posts, active listings, revenue this month, open reports, items waiting for review; 30-day charts |
| Users | Search, detail (profiles, sessions, payments, reports), warn, suspend, ban, restore |
| Profiles & pages | Filter by kind, species, premium, verified |
| Content | Posts, reels, stories, comments; hide and restore |
| Reports | Queue sorted by severity, content preview, one-click actions |
| Review queue | Listings, events, verification documents; approve or reject with a reason |
| Pet Hub | All listings with filters by category, status, city; search by a seller's payment number, block a number |
| Events | All events, attendees |
| Revenue | Revenue by source, active subscribers, cancellations, transactions, CSV export |
| Payments | Stripe and PayPal side by side: connected or not, test or live, on/off switch, last webhook received. All transactions with filters by provider, status, date and user; detail with the provider reference; full or partial refund; failed payments; failed webhooks with retry; CSV export |
| Plans & boosts | Edit price labels, limits, store product ids |
| Ad banners | Create, schedule, target by city and species, results |
| Announcements | Push and in-app message to a segment |
| Settings | Limits, ranking weights, blocked words, cities and areas |
| Admins & audit | Roles, two-step login, full audit log |

## 6. Assets the owner exports from Figma

Put these in `docs/design/assets/`: logo (SVG and 1024 px PNG), onboarding dog-and-cat image, login background photo, paw icon (SVG). If they are missing, use a simple placeholder and note it in `PROGRESS.md`. Do not cut them out of the screenshots.
