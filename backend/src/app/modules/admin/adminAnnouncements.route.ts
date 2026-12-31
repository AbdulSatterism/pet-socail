import express from 'express';
import { z } from 'zod';
import { document, pageMeta } from '@/openapi/registry';
import { notificationQueue } from '@/queues';
import { respond } from '@/shared/respond';
import { type Announcement, prisma, Species } from '@/util/db';
import AppError from '../../errors/AppError';
import adminAuth, { currentAdmin } from '../../middlewares/adminAuth';
import { audit } from './audit';

const segment = {
  cityId: z.coerce.number().int().positive().optional(),
  species: z.enum(Species).optional(),
};
const createSchema = z.object({
  title: z.string().trim().min(3).max(80),
  body: z.string().trim().min(3).max(500),
  ...segment,
});
const listQuery = z.object({
  page: z.coerce.number().int().min(1).max(100_000).default(1),
  pageSize: z.coerce.number().int().min(1).max(100).default(20),
});
const row = z.object({
  id: z.uuid(),
  title: z.string(),
  body: z.string(),
  city: z.string().nullable(),
  species: z.enum(Species).nullable(),
  recipients: z.number().int(),
  /** Null while the worker is sending. */
  sentAt: z.string().nullable(),
  createdAt: z.string(),
  adminName: z.string(),
});

const include = { city: true, admin: { select: { name: true } } } as const;
const toRow = (
  a: Announcement & { city: { name: string } | null; admin: { name: string } },
) => ({
  id: a.id,
  title: a.title,
  body: a.body,
  city: a.city?.name ?? null,
  species: a.species,
  recipients: a.recipients,
  sentAt: a.sentAt?.toISOString() ?? null,
  createdAt: a.createdAt.toISOString(),
  adminName: a.admin.name,
});

const audience = ({
  cityId,
  species,
}: {
  cityId?: number;
  species?: Species;
}) =>
  prisma.user.count({
    where: {
      status: 'ACTIVE',
      ...(cityId && { cityId }),
      ...(species && { profiles: { some: { species, deletedAt: null } } }),
    },
  });

const shared = { tag: 'Admin announcements', auth: 'admin' as const };
document({
  ...shared,
  method: 'get',
  path: '/admin/announcements',
  summary: 'Newest first',
  query: listQuery,
  data: z.array(row),
  meta: pageMeta,
});
document({
  ...shared,
  method: 'get',
  path: '/admin/announcements/audience',
  summary: 'How many owners a segment has now',
  query: z.object(segment),
  data: z.object({ owners: z.number().int() }),
});
document({
  ...shared,
  method: 'post',
  path: '/admin/announcements',
  summary: 'Send a push and an in-app message to a segment',
  body: createSchema,
  data: row,
  status: 201,
  errors: { 403: 'Role not allowed' },
});

const router = express.Router();
router.use(adminAuth('MODERATOR'));
router.get('/', async (req, res) => {
  const { page, pageSize } = listQuery.parse(req.query);
  const [total, rows] = await prisma.$transaction([
    prisma.announcement.count(),
    prisma.announcement.findMany({
      include,
      orderBy: { createdAt: 'desc' },
      skip: (page - 1) * pageSize,
      take: pageSize,
    }),
  ]);
  respond(res, rows.map(toRow), { meta: { page, pageSize, total } });
});
router.get('/audience', async (req, res) => {
  respond(res, { owners: await audience(z.object(segment).parse(req.query)) });
});
router.post('/', async (req, res) => {
  const input = createSchema.parse(req.body);
  if (
    input.cityId &&
    !(await prisma.city.count({ where: { id: input.cityId } }))
  ) {
    throw new AppError(400, 'Unknown city', 'VALIDATION_ERROR');
  }
  const actor = currentAdmin(req, res);
  const announcement = await prisma.$transaction(async tx => {
    const created = await tx.announcement.create({
      data: { ...input, adminId: actor.id },
      include,
    });
    await audit(tx, actor, {
      action: 'ANNOUNCEMENT_SEND',
      target: 'ANNOUNCEMENT',
      targetId: created.id,
      after: input,
    });
    return created;
  });
  await notificationQueue.add('announcement', {
    announcementId: announcement.id,
  });
  respond(res, toRow(announcement), { status: 201 });
});

export const AdminAnnouncementRoutes = router;
