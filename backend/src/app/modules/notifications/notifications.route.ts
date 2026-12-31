import express from 'express';
import { z } from 'zod';
import { cursorMeta, document } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { DevicePlatform, NotificationType } from '@/util/db';
import { cursorQuery } from '@/util/paging';
import requireUser, { currentAuth } from '../../middlewares/auth';
import { NotificationsService } from './notifications.service';
import { PUSH_CATEGORIES } from './push';

const notification = z.object({
  id: z.uuid(),
  type: z.enum(NotificationType),
  profileId: z.uuid().nullable(),
  actor: z
    .object({
      id: z.uuid(),
      name: z.string(),
      avatarUrl: z.string().nullable(),
    })
    .nullable(),
  othersCount: z.number().int(),
  entityType: z.string().nullable(),
  entityId: z.uuid().nullable(),
  title: z.string().nullable(),
  body: z.string().nullable(),
  read: z.boolean(),
  createdAt: z.iso.datetime(),
});
const readSchema = z
  .object({ id: z.uuid().optional(), before: z.iso.datetime().optional() })
  .refine(v => Boolean(v.id) !== Boolean(v.before), 'Send either id or before');
const countersSchema = z.object({
  notifications: z.number().int(),
  profiles: z.array(
    z.object({
      profileId: z.uuid(),
      chats: z.number().int(),
      requests: z.number().int(),
    }),
  ),
});
const settings = z.record(z.enum(PUSH_CATEGORIES), z.boolean());
const changes = z.partialRecord(z.enum(PUSH_CATEGORIES), z.boolean());
const token = z.string().min(10).max(4096);
const deviceSchema = z.object({ token, platform: z.enum(DevicePlatform) });

const shared = { tag: 'Notifications', auth: 'user' as const };
document({
  ...shared,
  method: 'get',
  path: '/notifications',
  summary: 'For all own profiles, newest first',
  query: cursorQuery,
  data: z.array(notification),
  meta: cursorMeta,
});
document({
  ...shared,
  method: 'post',
  path: '/notifications/read',
  summary: 'Mark one, or all up to a moment, as read',
  body: readSchema,
});
document({
  ...shared,
  method: 'get',
  path: '/counters',
  summary: 'Unread numbers for the badges',
  data: countersSchema,
});
document({
  ...shared,
  method: 'get',
  path: '/me/push-settings',
  summary: 'Which push messages are on',
  data: settings,
});
document({
  ...shared,
  method: 'patch',
  path: '/me/push-settings',
  summary: 'Turn push messages on or off',
  body: changes,
  data: settings,
});
document({
  ...shared,
  method: 'put',
  path: '/me/devices',
  summary: 'Register this phone for push',
  body: deviceSchema,
});
document({
  ...shared,
  method: 'post',
  path: '/me/devices/remove',
  summary: 'No more push to this phone',
  body: z.object({ token }),
});

const router = express.Router();
const user = (res: express.Response) => currentAuth(res).user.id;
router.get('/notifications', requireUser, async (req, res) => {
  const { items, meta } = await NotificationsService.list(
    user(res),
    cursorQuery.parse(req.query),
  );
  respond(res, items, { meta });
});
router.post('/notifications/read', requireUser, async (req, res) => {
  await NotificationsService.markRead(user(res), readSchema.parse(req.body));
  res.status(204).end();
});
router.get('/counters', requireUser, async (_req, res) => {
  respond(res, await NotificationsService.counters(user(res)));
});
router.get('/me/push-settings', requireUser, async (_req, res) => {
  respond(res, await NotificationsService.pushSettings(user(res)));
});
router.patch('/me/push-settings', requireUser, async (req, res) => {
  respond(
    res,
    await NotificationsService.setPushSettings(
      user(res),
      changes.parse(req.body),
    ),
  );
});
router.put('/me/devices', requireUser, async (req, res) => {
  const device = deviceSchema.parse(req.body);
  await NotificationsService.addDevice(
    user(res),
    device.token,
    device.platform,
  );
  res.status(204).end();
});
router.post('/me/devices/remove', requireUser, async (req, res) => {
  await NotificationsService.removeDevice(
    user(res),
    z.object({ token }).parse(req.body).token,
  );
  res.status(204).end();
});

export const NotificationRoutes = router;
