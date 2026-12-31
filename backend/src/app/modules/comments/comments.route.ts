import express from 'express';
import { z } from 'zod';
import { cursorMeta, document } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { cursorQuery } from '@/util/paging';
import actAs, { currentActor } from '../../middlewares/actAs';
import requireUser from '../../middlewares/auth';
import { summarySchema } from '../profiles/publicProfile';
import { CommentsService } from './comments.service';

export const newCommentSchema = z.object({
  id: z.uuid(),
  body: z.string().trim().min(1).max(1000),
  parentId: z.uuid().optional(),
});
export const commentSchema = z.object({
  id: z.uuid(),
  postId: z.uuid(),
  parentId: z.uuid().nullable(),
  author: summarySchema,
  body: z.string(),
  reactionCount: z.number().int(),
  replyCount: z.number().int(),
  pawed: z.boolean(),
  canDelete: z.boolean(),
  createdAt: z.iso.datetime(),
});
const idParams = z.object({ id: z.uuid() });

const shared = {
  tag: 'Comments',
  auth: 'user' as const,
  actor: true,
  params: idParams,
};
document({
  ...shared,
  method: 'get',
  path: '/comments/:id/replies',
  summary: 'Replies, oldest first',
  query: cursorQuery,
  data: z.array(commentSchema),
  meta: cursorMeta,
});
document({
  ...shared,
  method: 'delete',
  path: '/comments/:id',
  summary: 'Delete an own comment, or one under an own post',
  errors: { 403: 'NOT_AUTHOR', 404: 'Not found' },
});

const router = express.Router();
router.use(requireUser, actAs);
router.get('/:id/replies', async (req, res) => {
  const { id } = idParams.parse(req.params);
  const { items, meta } = await CommentsService.listReplies(
    currentActor(res),
    id,
    cursorQuery.parse(req.query),
  );
  respond(res, items, { meta });
});
router.delete('/:id', async (req, res) => {
  await CommentsService.remove(
    currentActor(res),
    idParams.parse(req.params).id,
  );
  res.status(204).end();
});
for (const [method, on] of [
  ['put', true],
  ['delete', false],
] as const) {
  document({
    ...shared,
    method,
    path: '/comments/:id/paw',
    summary: on ? 'Give a paw' : 'Take it back',
    data: commentSchema,
    errors: { 404: 'Not found' },
  });
  router[method]('/:id/paw', async (req, res) => {
    respond(
      res,
      await CommentsService.setPaw(
        currentActor(res),
        idParams.parse(req.params).id,
        on,
      ),
    );
  });
}

export const CommentRoutes = router;
