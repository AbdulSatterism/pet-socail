# BarkSocial backend

REST API, Socket.IO and BullMQ worker. Node 22.12+, Express 5, Prisma 7, PostgreSQL, Redis.

Start the databases first (`docker compose up -d` in the root folder), then:

```bash
npm install
cp .env.example .env
npm run prisma:deploy   # apply migrations
npm run seed            # cities, areas and admin accounts
npm run dev:api         # http://localhost:4000, docs on /docs
npm run dev:worker      # background jobs, in a second terminal
```

| Command | Use |
|---|---|
| `npm run typecheck`, `npm run lint`, `npm test` | Checks. Tests use a separate `barksocial_test` database |
| `npm run prisma:migrate -- --name <what>` | New migration after a change in `prisma/schema.prisma` |
| `npm run openapi` | Write the API description for the admin app |
| `npm run build`, `npm run start:api`, `npm run start:worker` | Production |

## Layout

```
src/config       environment, checked with zod at start
src/app/modules  one folder per feature: route -> service
src/app/middlewares, src/app/errors
src/queues       BullMQ queues and workers
src/realtime     socket events; the socket server is helpers/socketHelper.ts
src/util         Prisma and Redis clients
prisma           schema and migrations
```

`src/app/modules/auth`, `src/app/modules/user` and the helpers listed in `.eslintignore` come from the
original starter. They are not mounted and are rebuilt in Phase 1.
