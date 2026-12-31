# BarkSocial backend

REST API, Socket.IO and BullMQ worker. Node 22.12+, Express 5, Prisma 7, PostgreSQL, Redis.

Start the databases first (`docker compose up -d` in the root folder), then:

```bash
npm install
cp .env.example .env
npm run prisma:deploy   # apply migrations
npm run seed            # cities, areas, admins and, outside production, demo owners, pages and ties
npm run dev:api         # http://localhost:4000, docs on /docs
npm run dev:worker      # background jobs, in a second terminal
```

| Command | Use |
|---|---|
| `npm run typecheck`, `npm run lint`, `npm test` | Checks. Tests use their own databases, `barksocial_test_1` to `_4` |
| `npm run prisma:migrate -- --name <what>` | New migration after a change in `prisma/schema.prisma` |
| `npm run admin:reset-totp -- <email>` | New two-step login for an admin who lost the phone |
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

Uploaded files go to `UPLOAD_DIR`: `private` holds raw uploads, `public` is served on `/files`.
