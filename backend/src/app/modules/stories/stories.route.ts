import express from 'express';
import { z } from 'zod';
import { cursorMeta, document } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { cursorQuery } from '@/util/paging';
import actAs, { currentActor } from '../../middlewares/actAs';
import requireUser from '../../middlewares/auth';
import { pictureSchema } from '../posts/postShape';
import { summarySchema } from '../profiles/publicProfile';
import { StoriesService } from './stories.service';

const createSchema = z.object({
  id: z.uuid(),
  mediaId: z.uuid(),
  caption: z
    .string()
    .trim()
    .max(200)
    .transform(v => v || undefined)
    .optional(),
});
const storySchema = z.object({
  id: z.uuid(),
  picture: pictureSchema,
  caption: z.string().nullable(),
  createdAt: z.iso.datetime(),
  expiresAt: z.iso.datetime(),
  seen: z.boolean(),
  pawed: z.boolean(),
  viewCount: z.number().int().nullable(),
});
const idParams = z.object({ id: z.uuid() });

const shared = { tag: 'Stories', auth: 'user' as const, actor: true };
const gone = { errors: { 404: 'Not found or expired' } };
document({
  ...shared,
  method: 'get',
  path: '/stories',
  summary: 'Running stories of the acting profile, its follows and friends',
  data: z.array(
    z.object({ author: summarySchema, stories: z.array(storySchema) }),
  ),
});
document({
  ...shared,
  method: 'get',
  path: '/profiles/:id/stories',
  summary: 'Running stories of one profile',
  params: idParams,
  data: z.array(storySchema),
});
document({
  ...shared,
  method: 'post',
  path: '/stories',
  summary: 'Publish for 24 hours. The same id again returns the same story',
  body: createSchema,
  data: storySchema,
  status: 201,
  errors: { 409: 'MEDIA_NOT_READY', 429: 'RATE_LIMITED' },
});
document({
  ...shared,
  method: 'delete',
  path: '/stories/:id',
  summary: 'Delete an own story',
  params: idParams,
  errors: { 403: 'NOT_AUTHOR', 404: 'Not found' },
});
document({
  ...shared,
  method: 'post',
  path: '/stories/:id/view',
  summary: 'Mark as seen',
  params: idParams,
  ...gone,
});
document({
  ...shared,
  method: 'get',
  path: '/stories/:id/viewers',
  summary: 'Who has seen an own story',
  params: idParams,
  query: cursorQuery,
  data: z.array(summarySchema.extend({ pawed: z.boolean() })),
  meta: cursorMeta,
  errors: { 403: 'NOT_AUTHOR', 404: 'Not found' },
});

const router = express.Router();
router.use(requireUser, actAs);
router.get('/', async (_req, res) =>
  respond(res, await StoriesService.row(currentActor(res))),
);
router.post('/', async (req, res) => {
  respond(
    res,
    await StoriesService.create(
      currentActor(res),
      createSchema.parse(req.body),
    ),
    { status: 201 },
  );
});
router.delete('/:id', async (req, res) => {
  await StoriesService.remove(currentActor(res), idParams.parse(req.params).id);
  res.status(204).end();
});
router.post('/:id/view', async (req, res) => {
  await StoriesService.view(currentActor(res), idParams.parse(req.params).id);
  res.status(204).end();
});
for (const [method, on] of [
  ['put', true],
  ['delete', false],
] as const) {
  document({
    ...shared,
    method,
    path: '/stories/:id/paw',
    summary: on ? 'Give a paw' : 'Take it back',
    params: idParams,
    data: storySchema,
    ...gone,
  });
  router[method]('/:id/paw', async (req, res) => {
    respond(
      res,
      await StoriesService.setPaw(
        currentActor(res),
        idParams.parse(req.params).id,
        on,
      ),
    );
  });
}
router.get('/:id/viewers', async (req, res) => {
  const { id } = idParams.parse(req.params);
  const { items, meta } = await StoriesService.listViewers(
    currentActor(res),
    id,
    cursorQuery.parse(req.query),
  );
  respond(res, items, { meta });
});

export const StoryRoutes = router;

export const profileStories = express.Router();
profileStories.get(
  '/profiles/:id/stories',
  requireUser,
  actAs,
  async (req, res) => {
    respond(
      res,
      await StoriesService.ofProfile(
        currentActor(res),
        idParams.parse(req.params).id,
      ),
    );
  },
);
