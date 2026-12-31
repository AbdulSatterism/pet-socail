import express from 'express';
import { z } from 'zod';
import { cursorMeta, document } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { cursorQuery } from '@/util/paging';
import actAs, { currentActor } from '../../middlewares/actAs';
import requireUser from '../../middlewares/auth';
import { summarySchema } from '../profiles/publicProfile';
import { ChatService } from './chat.service';
import { messageSchema } from './chatShape';

const chatSchema = z.object({
  id: z.uuid(),
  other: summarySchema,
  lastMessage: messageSchema.nullable(),
  unreadCount: z.number().int(),
  isRequest: z.boolean(),
  isWaiting: z.boolean(),
  muted: z.boolean(),
  online: z.boolean(),
  otherReadAt: z.iso.datetime().nullable(),
  lastMessageAt: z.iso.datetime(),
});
const listQuery = cursorQuery.extend({
  kind: z.enum(['inbox', 'requests']).default('inbox'),
  q: z.string().trim().max(60).optional(),
});
const messagesQuery = cursorQuery.extend({
  after: z.iso.datetime().optional(),
});
const idParams = z.object({ id: z.uuid() });

const shared = { tag: 'Chat', auth: 'user' as const, actor: true };
const gone = { errors: { 404: 'Not found' } };
document({
  ...shared,
  method: 'get',
  path: '/conversations',
  summary:
    'Chats of the acting profile, or requests of strangers. Messages are sent over the socket',
  query: listQuery,
  data: z.array(chatSchema),
  meta: cursorMeta,
});
document({
  ...shared,
  method: 'get',
  path: '/conversations/with/:id',
  summary: 'The chat with a profile, if there is one',
  params: idParams,
  data: z.object({
    other: summarySchema,
    chat: chatSchema.nullable(),
    canWrite: z.boolean(),
  }),
  ...gone,
});
document({
  ...shared,
  method: 'get',
  path: '/conversations/:id',
  summary: 'One chat',
  params: idParams,
  data: chatSchema,
  ...gone,
});
document({
  ...shared,
  method: 'get',
  path: '/conversations/:id/messages',
  summary: 'Newest first. With `after`: the ones since then, oldest first',
  params: idParams,
  query: messagesQuery,
  data: z.array(messageSchema),
  meta: cursorMeta,
  ...gone,
});
document({
  ...shared,
  method: 'post',
  path: '/conversations/:id/accept',
  summary: 'Accept a message request',
  params: idParams,
  data: chatSchema,
  ...gone,
});
document({
  ...shared,
  method: 'delete',
  path: '/conversations/:id',
  summary: 'Delete the chat for this side only',
  params: idParams,
  ...gone,
});
document({
  ...shared,
  method: 'delete',
  path: '/messages/:id',
  summary: 'Delete a message for this side only',
  params: idParams,
  ...gone,
});

export const ConversationRoutes = express.Router();
const router = ConversationRoutes;
router.use(requireUser, actAs);
router.get('/', async (req, res) => {
  const { items, meta } = await ChatService.list(
    currentActor(res),
    listQuery.parse(req.query),
  );
  respond(res, items, { meta });
});
router.get('/with/:id', async (req, res) => {
  respond(
    res,
    await ChatService.withProfile(
      currentActor(res),
      idParams.parse(req.params).id,
    ),
  );
});
router.get('/:id', async (req, res) => {
  respond(
    res,
    await ChatService.get(currentActor(res), idParams.parse(req.params).id),
  );
});
router.get('/:id/messages', async (req, res) => {
  const { id } = idParams.parse(req.params);
  const { items, meta } = await ChatService.messages(
    currentActor(res),
    id,
    messagesQuery.parse(req.query),
  );
  respond(res, items, { meta });
});
router.post('/:id/accept', async (req, res) => {
  respond(
    res,
    await ChatService.accept(currentActor(res), idParams.parse(req.params).id),
  );
});
router.delete('/:id', async (req, res) => {
  await ChatService.clear(currentActor(res), idParams.parse(req.params).id);
  res.status(204).end();
});
for (const [method, muted] of [
  ['put', true],
  ['delete', false],
] as const) {
  document({
    ...shared,
    method,
    path: '/conversations/:id/mute',
    summary: muted ? 'No push for this chat' : 'Push again',
    params: idParams,
    data: chatSchema,
    ...gone,
  });
  router[method]('/:id/mute', async (req, res) => {
    respond(
      res,
      await ChatService.setMuted(
        currentActor(res),
        idParams.parse(req.params).id,
        muted,
      ),
    );
  });
}

export const MessageRoutes = express.Router();
MessageRoutes.delete('/:id', requireUser, actAs, async (req, res) => {
  await ChatService.hideMessage(
    currentActor(res),
    idParams.parse(req.params).id,
  );
  res.status(204).end();
});
