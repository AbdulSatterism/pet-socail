import express from 'express';
import { z } from 'zod';
import { cursorMeta, document } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { Visibility } from '@/util/db';
import { cursorQuery } from '@/util/paging';
import actAs, { currentActor } from '../../middlewares/actAs';
import requireUser from '../../middlewares/auth';
import { CommentsService } from '../comments/comments.service';
import { commentSchema, newCommentSchema } from '../comments/comments.route';
import { summarySchema } from '../profiles/publicProfile';
import { FeedService } from './feed.service';
import { postSchema } from './postShape';
import { PostsService } from './posts.service';

export const MAX_PICTURES = 10;
const caption = z
  .string()
  .trim()
  .max(2200)
  .transform(v => v || undefined);
const createSchema = z
  .object({
    id: z.uuid(),
    caption: caption.optional(),
    visibility: z.enum(Visibility).default('PUBLIC'),
    mediaIds: z.array(z.uuid()).max(MAX_PICTURES).default([]),
  })
  .refine(v => v.caption || v.mediaIds.length, {
    path: ['caption'],
    message: 'A post needs a text or a picture',
  })
  .refine(v => new Set(v.mediaIds).size === v.mediaIds.length, {
    path: ['mediaIds'],
    message: 'has the same picture twice',
  });
const changesSchema = z.object({
  caption: z
    .string()
    .trim()
    .max(2200)
    .transform(v => v || null)
    .nullable()
    .optional(),
  visibility: z.enum(Visibility).optional(),
  commentsLocked: z.boolean().optional(),
});
const idParams = z.object({ id: z.uuid() });
const tagParams = z.object({ tag: z.string().min(1).max(50) });
const searchQuery = cursorQuery.extend({ q: z.string().trim().min(1).max(60) });

const shared = { tag: 'Posts', auth: 'user' as const, actor: true };
const posts = {
  query: cursorQuery,
  data: z.array(postSchema),
  meta: cursorMeta,
};
const gone = { errors: { 404: 'Not found, hidden or not allowed to see' } };
const mine = { errors: { 403: 'NOT_AUTHOR', 404: 'Not found' } };
document({
  ...shared,
  method: 'get',
  path: '/feed',
  summary: 'Home feed, ranked',
  ...posts,
});
document({
  ...shared,
  method: 'get',
  path: '/saved',
  summary: 'Saved posts, last saved first',
  ...posts,
});
document({
  ...shared,
  method: 'get',
  path: '/hashtags/:tag/posts',
  summary: 'Posts with a hashtag',
  params: tagParams,
  ...posts,
});
document({
  ...shared,
  method: 'get',
  path: '/search/posts',
  summary: 'Posts by words in the text',
  ...posts,
  query: searchQuery,
});
document({
  ...shared,
  method: 'get',
  path: '/profiles/:id/posts',
  summary: 'Posts of a profile that the acting one may see',
  params: idParams,
  ...posts,
});
document({
  ...shared,
  method: 'post',
  path: '/posts',
  summary: 'Publish. The same id again returns the same post',
  body: createSchema,
  data: postSchema,
  status: 201,
  errors: { 409: 'MEDIA_NOT_READY', 429: 'RATE_LIMITED' },
});
document({
  ...shared,
  method: 'get',
  path: '/posts/:id',
  summary: 'One post',
  params: idParams,
  data: postSchema,
  ...gone,
});
document({
  ...shared,
  method: 'patch',
  path: '/posts/:id',
  summary: 'Edit text, audience or comments',
  params: idParams,
  body: changesSchema,
  data: postSchema,
  ...mine,
});
document({
  ...shared,
  method: 'delete',
  path: '/posts/:id',
  summary: 'Delete an own post',
  params: idParams,
  ...mine,
});
document({
  ...shared,
  method: 'get',
  path: '/posts/:id/paws',
  summary: 'Who gave a paw',
  params: idParams,
  query: cursorQuery,
  data: z.array(summarySchema),
  meta: cursorMeta,
  ...gone,
});
document({
  ...shared,
  method: 'get',
  path: '/posts/:id/comments',
  summary: 'Comments, newest first',
  params: idParams,
  query: cursorQuery,
  data: z.array(commentSchema),
  meta: cursorMeta,
  ...gone,
});
document({
  ...shared,
  method: 'post',
  path: '/posts/:id/comments',
  summary: 'Comment or reply. The same id again returns the same comment',
  params: idParams,
  body: newCommentSchema,
  data: commentSchema,
  status: 201,
  errors: { 403: 'COMMENTS_LOCKED', 404: 'Not found', 429: 'RATE_LIMITED' },
});

/** Lists that live under other paths. Mounted at the root of the API. */
export const postLists = express.Router();
const guard: express.RequestHandler[] = [requireUser, actAs];
postLists.get('/feed', ...guard, async (req, res) => {
  const { items, meta } = await FeedService.list(
    currentActor(res),
    cursorQuery.parse(req.query),
  );
  respond(res, items, { meta });
});
postLists.get('/saved', ...guard, async (req, res) => {
  const { items, meta } = await PostsService.listSaved(
    currentActor(res),
    cursorQuery.parse(req.query),
  );
  respond(res, items, { meta });
});
postLists.get('/hashtags/:tag/posts', ...guard, async (req, res) => {
  const { tag } = tagParams.parse(req.params);
  const { items, meta } = await PostsService.listByTag(
    currentActor(res),
    tag,
    cursorQuery.parse(req.query),
  );
  respond(res, items, { meta });
});
postLists.get('/search/posts', ...guard, async (req, res) => {
  const { q, ...page } = searchQuery.parse(req.query);
  const { items, meta } = await PostsService.search(currentActor(res), q, page);
  respond(res, items, { meta });
});
postLists.get('/profiles/:id/posts', ...guard, async (req, res) => {
  const { id } = idParams.parse(req.params);
  const { items, meta } = await PostsService.listByProfile(
    currentActor(res),
    id,
    cursorQuery.parse(req.query),
  );
  respond(res, items, { meta });
});

const router = express.Router();
router.use(requireUser, actAs);
router.post('/', async (req, res) => {
  respond(
    res,
    await PostsService.create(currentActor(res), createSchema.parse(req.body)),
    { status: 201 },
  );
});
router.get('/:id', async (req, res) => {
  respond(
    res,
    await PostsService.get(currentActor(res), idParams.parse(req.params).id),
  );
});
router.patch('/:id', async (req, res) => {
  const { id } = idParams.parse(req.params);
  respond(
    res,
    await PostsService.update(
      currentActor(res),
      id,
      changesSchema.parse(req.body),
    ),
  );
});
router.delete('/:id', async (req, res) => {
  await PostsService.remove(currentActor(res), idParams.parse(req.params).id);
  res.status(204).end();
});
for (const [name, set, summary] of [
  ['paw', PostsService.setPaw, 'a paw'],
  ['save', PostsService.setSaved, 'the bookmark'],
] as const) {
  for (const [method, on] of [
    ['put', true],
    ['delete', false],
  ] as const) {
    document({
      ...shared,
      method,
      path: `/posts/:id/${name}`,
      summary: `${on ? 'Give' : 'Take back'} ${summary}`,
      params: idParams,
      data: postSchema,
      ...gone,
    });
    router[method](`/:id/${name}`, async (req, res) => {
      respond(
        res,
        await set(currentActor(res), idParams.parse(req.params).id, on),
      );
    });
  }
}
router.get('/:id/paws', async (req, res) => {
  const { id } = idParams.parse(req.params);
  const { items, meta } = await PostsService.listPaws(
    currentActor(res),
    id,
    cursorQuery.parse(req.query),
  );
  respond(res, items, { meta });
});
router.get('/:id/comments', async (req, res) => {
  const { id } = idParams.parse(req.params);
  const { items, meta } = await CommentsService.list(
    currentActor(res),
    id,
    cursorQuery.parse(req.query),
  );
  respond(res, items, { meta });
});
router.post('/:id/comments', async (req, res) => {
  const { id } = idParams.parse(req.params);
  const input = newCommentSchema.parse(req.body);
  respond(res, await CommentsService.create(currentActor(res), id, input), {
    status: 201,
  });
});

export const PostRoutes = router;
