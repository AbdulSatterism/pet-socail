# Product rules

## 1. Who acts

- A **User** is a human account: email, password, money, bans.
- A **Profile** is what everyone sees. Two kinds:
  - `PET`: "Milo", with "Owner: Tanvir Ahmed" underneath. One user can have many pets. The first is the primary pet.
  - `PAGE`: a pet shop, food seller, vet clinic, shelter or groomer. Added to the plan because a food seller may not own a pet. Not in Figma.
- The user switches the active profile from the Profile tab. Posts, comments, likes and messages are made as the active profile ("Reply as Milo…").
- Pages can post, sell, host events, be followed and be messaged. Pages cannot send friend requests.

## 2. Sign-up

1. Email → 6-digit code → password. Or "Continue with Google".
2. Owner profile: photo, full name, city, area, bio.
3. Primary pet profile: photo, pet name, species, breed, bio. Gender, birth date and traits are optional here and shown on the profile as chips.

Figma shows a phone number. Use **email** everywhere for now. Keep the `phone` column empty and put the login method behind an interface so phone OTP can be added later.

Users confirm they are 13 or older and accept the terms.

## 3. Follow, friend, message

| Action | Rule |
|---|---|
| Follow | One way, instant. Private profiles approve follows first. |
| Friend | Two way, needs acceptance. Accepting also makes both follow each other. |
| Message | Friends chat directly. Anyone else lands in **Message requests** until the receiver accepts or replies. A profile can limit messages to friends or nobody. |
| Mute | Hides posts and stories. The other side is not told. |
| Block | Between owners, not pets. Removes follows and friendships both ways and hides everything both ways. |
| Report | Available on profile, post, comment, story, message, listing, event. |

## 4. Feed, stories, reels

- Post: text, up to 10 photos or 1 video, hashtags, visibility (public, followers, friends).
- One reaction type: the paw. Comments have one reply level and can be pawed too.
- Stories last 24 hours. Viewers can reply (goes to chat) or paw.
- Reels: vertical video, up to 60 seconds, 100 MB.
- Ranking: `score = (1 + ln(1 + paws + 2*comments)) * affinity * premiumWeight / (ageHours + 2)^1.3`. Affinity: friend 1.5, following 1.2, same city 1.0, other 0.7. No more than 2 posts in a row by one author.

## 5. Pet Hub

| Category | Price | Expires | Notes |
|---|---|---|---|
| Lost & Found | no | 30 days | `LOST` or `FOUND`, last-seen time. Notifies owners in the same area. Always free. |
| Adopt | no | 60 days | No price field. Text that asks for payment is flagged for review. Always free. |
| Sell | required | 30 days | Sub-type: pet, food, accessory, other. Free for everyone. |
| Help | no | 14 days | Blood donor, vet advice, transport. Always free. |
| Playdate | no | 14 days | Species and temperament shown. Always free. |

- The app takes no payment for items. See "How a buyer pays a seller" below.
- New sellers' first 3 Sell listings, and every Sell listing for a live animal, need admin approval. Other categories go live at once and can be reported.
- Prescription medicine cannot be listed.

### How a buyer pays a seller (outside the app)

Owner's decision, 30 Dec 2026: there is **no payment system, order, wallet, escrow or commission** for items. The seller and buyer settle it themselves.

1. While creating a Sell listing, the seller adds one or more payment methods: a name ("bKash", "Nagad", "PayPal", "Cash on delivery"…), the number or address, the account name and an optional note. Methods are saved on the profile and can be reused. Suggestions for names come from `AppSetting`, per country.
2. The buyer opens the listing, taps **Chat with seller**, and agrees on price and delivery.
3. **Payment details** shows the seller's methods with a copy button. The seller can also send them into the chat as a card.
4. The buyer pays in their own payment app, then taps **Send payment proof** in the chat: a screenshot and an optional transaction id.
5. The seller checks their own account and taps **Payment received**. That only labels the message; it moves no money. The seller then marks the listing Sold.

Rules:

- Payment methods exist only on **Sell** listings. Adopt, Lost & Found, Help and Playdate cannot carry them.
- Only signed-in users with a verified email can see a number. It is never in lists, search, share links or public pages. Limit: 20 different sellers' numbers a day per account.
- Refuse anything that looks like a card number, PIN or one-time code.
- Changing a number on a live listing shows "Payment details changed" in every open chat about it.
- Tell buyers, next to the number: "You are paying the seller directly. BarkSocial cannot refund you. See the item first or pay on delivery when you can."
- Tell sellers, next to a proof: "Screenshots can be faked. Check that the money is in your account before you hand over the item."
- **Report a scam** is one tap from the listing, the number and the chat. Admin can search by payment number and block it for every account.

This is separate from section 7. Premium, Business and Boost are paid to the app's owner through Stripe and PayPal, including when a seller boosts a listing.

### Live animals: legal limits (not legal advice; the owner should confirm with a lawyer)

- **Birds:** Bangladesh's Pet Bird Management Rules 2020 require a licence for bird farms and shops to buy or sell. So a bird Sell listing must include a licence number and document, and an admin must approve it.
- **Dogs, cats and others:** the Animal Welfare Act 2019 requires registration for commercial keeping. Ask "Are you a breeder or shop?". If yes, ask for the registration document.
- **Wild animals:** never allowed in any category except Lost & Found and Help (rescue). Keep a blocked-species word list in `AppSetting` (parakeet/tia, moyna, turtle, slow loris and so on, Bangla and English spellings). A match goes to review.
- Minimum age to sell a puppy or kitten: 8 weeks. Keep the number in `AppSetting`.

## 6. Events

- Any verified-email profile can host. A host's first event needs admin approval.
- Fields: cover, title, location, date, start time, end time (missing in Figma), eligibility, species, capacity (optional), description.
- Responses: Interested, Going, Not interested (removes the response). When capacity is full, Going is disabled.
- Reminders 24 hours and 2 hours before. Everyone who responded is told if the event changes or is cancelled.
- Later: paid tickets. A real-world ticket is a physical service, so it can use Stripe and PayPal in every build.

## 7. How the owner earns

The owner earns from profiles and reach (Premium, Business, Boost) and from brand banners. The owner takes nothing from sales between users.

All prices are starting values in the database, editable from admin.

| Source | Starting price | What the buyer gets |
|---|---|---|
| **Premium profile** | $2.99 / month | Premium badge, ranking weight 1.25, a place in "Featured pets", 1 free 3-day boost a month, who viewed my profile, 3 pinned posts, priority support |
| **Business page** | $6.99 / month | Everything in Premium for a page, listing and page insights, 3 free boosts a month |
| **Boost** | $2.99 / 3 days, $4.99 / 7 days | One post, listing, event or profile shown as "Promoted" |
| **Brand banners** | agreed directly | Pet food brands, clinics and shops. Entered by an admin. |

**Selling is free for everyone** (owner's decision, 30 Dec 2026). There is no seller plan and no paid listing. To stop spam, `sell.maxNewListingsPerDay` starts at 5 for every account.

Default currency is USD, because the product is sold to buyers worldwide. Currency is a setting per installation, so a buyer can switch to their own.

Rules that protect trust:

- Lost & Found, Adopt and Help are never paid and never limited.
- Promoted items always carry a "Promoted" label, at most 1 in every 6 feed items, matched to city and species.
- Premium raises reach; it does not promise that everyone sees the profile. Do not write "everyone will see you" in the app.
- **Verified is not sold.** The Premium badge means "pays". The Verified badge means "an admin checked the documents". They look different.
- Basic security (login alerts, block, report, privacy settings) is free for all.

### Payments: Stripe and PayPal

Stripe and PayPal are the payment providers (owner's decision, 30 Dec 2026). They run on a small hosted checkout page, `pay.<domain>`, for Premium, Business and Boost.

**Store rule.** Premium, Business and Boost are digital features. In builds from Google Play and the App Store, most countries require the store's own billing for them, and a Stripe or PayPal button there can get the app rejected. So:

- `billing.channel` is set per platform and country: `WEB` (Stripe, PayPal) or `STORE` (Google Play Billing, In-App Purchase).
- Website, admin invoices and Android builds shared outside Play use `WEB`.
- Play and App Store builds use `STORE` by default. Turn on `WEB` for a country only after checking that store's current rule for it.
- A plan bought on one channel works everywhere, because entitlements live on the server.
- Real-world items such as paid event tickets may use Stripe and PayPal in every build.

**Account rule.** The Stripe and PayPal accounts belong to whoever owns the app. Keys go in `.env` only, so a buyer can put in their own on day one. Build and test with Stripe test mode and the PayPal sandbox.

## 8. Trust and safety (also required by the stores)

- Filter bad words and blocked species, report button, block button, published contact address.
- Reports reviewed from the admin queue. Target: animal cruelty and illegal wildlife within 24 hours.
- Account deletion inside the app: 14-day wait, then a job removes personal data. Also a public web page for deletion requests.
- iOS: if Google login is offered, add Sign in with Apple (or another login that meets Apple's rule 4.8).

## 9. Not in version 1

In-app payment for items, delivery, event tickets, group chat, voice or video calls, vet booking, AI breed detection, web app for users.
