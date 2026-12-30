# শুরু করুন এখান থেকে

## ১. ফাইল বসান

ZIP খুলে সবকিছু আপনার প্রজেক্টের মূল ফোল্ডারে রাখুন, তিনটা কোডবেসের পাশে:

```
barksocial/
  CLAUDE.md  AGENTS.md  START-HERE.md
  .claude/   docs/
  backend/   mobile/   admin/     ← আপনার কোড (না থাকলে Phase 0 বানাবে)
```

`.claude` ফোল্ডারটা লুকানো থাকতে পারে, সেটাও কপি করতে হবে। আপনার আগে থেকেই `CLAUDE.md` থাকলে মুছবেন না, নিচে এটার লেখা যোগ করে দিন।

## ২. কমান্ড দিন

VS Code-এ ফোল্ডারটা খুলুন।

**Claude Code হলে:**

```
/phase
```

প্রতিবার এটাই লিখবেন। যে ফেজ বাকি আছে সেটা নিজে খুঁজে নিয়ে করবে, শেষে থামবে। নির্দিষ্ট ফেজ চাইলে `/phase 3`।

**Cursor, Copilot বা অন্য কিছু হলে:**

```
Read AGENTS.md and docs/PROGRESS.md, then build the next unfinished phase from docs/04-PHASES.md. Follow .claude/skills/phase/SKILL.md step by step. Stop when the phase is done and report in Bangla.
```

## ৩. প্রতি ফেজের পর

1. রিপোর্টে দেওয়া কমান্ড চালিয়ে অ্যাপটা নিজে দেখুন।
2. সমস্যা থাকলে সাধারণ ভাষায় বলুন, আগে ঠিক করান।
3. ঠিক থাকলে নতুন চ্যাট খুলে আবার `/phase` দিন। নতুন চ্যাটে কাজ পরিষ্কার হয়, আগের হিসাব `docs/PROGRESS.md`-তে থাকে।

## কিট আপডেট হলে

নতুন ZIP-এর `CLAUDE.md` আর `docs` ফোল্ডার পুরোনোটার ওপর বসান, শুধু **`docs/PROGRESS.md` বদলাবেন না** (ওখানে আপনার কাজের হিসাব আছে)। তারপর এই কমান্ড দিন:

```
The docs changed: Sell listings are free, there is no seller plan, and payments use Stripe and PayPal with a Payments page in admin, only for Premium, Business and Boost. Sellers add their own payment number to Sell listings and buyers send proof in chat; there is no in-app payment for items. Compare docs/schema.prisma with the current backend schema, add a safe migration without resetting the database, fix any code that used the old fields, record it in docs/PROGRESS.md, then stop.
```

## ৪. যা শুধু আপনি করতে পারবেন

| কখন | কী |
|---|---|
| Phase 1-এর আগে | Figma থেকে লোগো, অনবোর্ডিং ছবি, লগইন ব্যাকগ্রাউন্ড, থাবা আইকন এক্সপোর্ট করে `docs/design/assets/`-এ রাখা |
| Phase 1 | Google login-এর client id |
| Phase 4 | Firebase প্রজেক্ট (পুশ নোটিফিকেশন) |
| Phase 8 | Stripe ও PayPal-এর টেস্ট key, দাম চূড়ান্ত করা |
| Phase 10 | সার্ভার, ডোমেইন, Apple Developer অ্যাকাউন্ট |

এগুলো না থাকলেও কাজ থামবে না, টেস্ট মোডে চলবে।
