import express from 'express';
import { z } from 'zod';
import { cursorMeta, document } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { cursorQuery } from '@/util/paging';
import requireUser, { currentAuth } from '../../middlewares/auth';
import { SocialService } from './social.service';

const params = z.object({ userId: z.uuid() });
const shared = { tag: 'Blocks', auth: 'user' as const };
document({
  ...shared,
  method: 'get',
  path: '/blocks',
  summary: 'Owners this user has blocked',
  query: cursorQuery,
  data: z.array(
    z.object({
      userId: z.uuid(),
      ownerName: z.string().nullable(),
      profileNames: z.array(z.string()),
      blockedAt: z.iso.datetime(),
    }),
  ),
  meta: cursorMeta,
});
document({
  ...shared,
  method: 'delete',
  path: '/blocks/:userId',
  summary: 'Unblock',
  params,
});

const router = express.Router();
router.use(requireUser);
router.get('/', async (req, res) => {
  const { items, meta } = await SocialService.listBlocks(
    currentAuth(res).user.id,
    cursorQuery.parse(req.query),
  );
  respond(res, items, { meta });
});
router.delete('/:userId', async (req, res) => {
  await SocialService.unblock(
    currentAuth(res).user.id,
    params.parse(req.params).userId,
  );
  res.status(204).end();
});

export const BlockRoutes = router;
