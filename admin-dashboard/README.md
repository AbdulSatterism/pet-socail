# BarkSocial admin

Next.js App Router, Tailwind, shadcn/ui, TanStack Query. It talks to the API in `../backend`.

```bash
npm install
cp .env.example .env.local
npm run dev             # http://localhost:3000
```

Checks: `npm run typecheck && npm run lint && npm run build`.

API types come from the backend. After a route changes, run `npm run openapi` in `backend/`
and then `npm run api:types` here. Never edit `lib/api/schema.d.ts` by hand.

A page is added to `components/layout/app-sidebar.tsx` in the phase that builds it.
