import express, { type Response } from 'express';
import { z } from 'zod';
import { cursorMeta, document } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { cursorQuery } from '@/util/paging';
import actAs, { type Actor, currentActor } from '../../middlewares/actAs';
import requireUser from '../../middlewares/auth';
import { SocialService } from '../social/social.service';
import { ProfilesService } from './profiles.service';
import { publicProfileSchema, summarySchema } from './publicProfile';

const idParams = z.object({ id: z.uuid() });
const idsQuery = z.object({
  ids: z
    .string()
    .transform(v => v.split(','))
    .pipe(z.array(z.uuid()).min(1).max(20)),
});
const listParams = idParams.extend({
  list: z.enum(['followers', 'following', 'friends']),
});
const requestParams = z.object({
  list: z.enum(['friends', 'followers', 'sent']),
});

const shared = { tag: 'Profiles', auth: 'user' as const, actor: true };
const summaries = { data: z.array(summarySchema), meta: cursorMeta };
document({
  ...shared,
  method: 'get',
  path: '/profiles',
  summary: 'Several profiles. Unknown and blocked ones are left out',
  query: z.object({ ids: z.string() }),
  data: z.array(summarySchema),
});
document({
  ...shared,
  method: 'get',
  path: '/profiles/:id',
  summary: 'One profile by id or handle, with the relation to the acting one',
  params: z.object({ id: z.string() }),
  data: publicProfileSchema,
  errors: { 404: 'Not found, hidden or blocked' },
});
document({
  ...shared,
  method: 'get',
  path: '/profiles/:id/:list',
  summary: 'followers, following or friends',
  params: listParams,
  query: cursorQuery,
  ...summaries,
  errors: { 403: 'PROFILE_PRIVATE', 404: 'Not found' },
});
document({
  ...shared,
  method: 'get',
  path: '/requests/:list',
  summary:
    'Waiting requests: friends (received), sent, or followers of a private profile',
  params: requestParams,
  query: cursorQuery,
  ...summaries,
});

type Change = (actor: Actor, id: string) => Promise<unknown>;
type Method = 'put' | 'delete' | 'post';

const profiles = express.Router();
const requests = express.Router();
for (const router of [profiles, requests]) router.use(requireUser, actAs);

/** A change that answers with the new state, so the app needs no second request. */
const change = (
  router: express.Router,
  base: '/profiles' | '/requests',
  method: Method,
  path: string,
  summary: string,
  run: Change,
) => {
  document({
    ...shared,
    method,
    path: `${base}${path}`,
    summary,
    params: idParams,
    data: publicProfileSchema,
    errors: {
      400: 'OWN_PROFILE or PAGES_HAVE_NO_FRIENDS',
      403: 'PROFILE_NOT_OWNED',
      404: 'Not found',
      429: 'RATE_LIMITED',
    },
  });
  router[method](path, async (req, res: Response) => {
    const { id } = idParams.parse(req.params);
    const actor = currentActor(res);
    await run(actor, id);
    respond(res, await ProfilesService.get(actor, id));
  });
};

const s = SocialService;
change(
  profiles,
  '/profiles',
  'put',
  '/:id/follow',
  'Follow, or ask a private profile',
  s.follow,
);
change(
  profiles,
  '/profiles',
  'delete',
  '/:id/follow',
  'Unfollow, or take the request back',
  s.unfollow,
);
change(
  profiles,
  '/profiles',
  'put',
  '/:id/friend',
  'Send a friend request. Accepts one that is waiting',
  s.sendFriendRequest,
);
change(
  profiles,
  '/profiles',
  'delete',
  '/:id/friend',
  'Unfriend, or take the request back',
  s.removeFriend,
);
change(
  profiles,
  '/profiles',
  'put',
  '/:id/mute',
  'Hide posts and stories of this profile',
  s.mute,
);
change(profiles, '/profiles', 'delete', '/:id/mute', 'Stop muting', s.unmute);
change(
  requests,
  '/requests',
  'post',
  '/friends/:id/accept',
  'Accept the friend request of this profile',
  (a, id) => s.answerFriendRequest(a, id, true),
);
change(
  requests,
  '/requests',
  'post',
  '/friends/:id/decline',
  'Decline the friend request of this profile',
  (a, id) => s.answerFriendRequest(a, id, false),
);
change(
  requests,
  '/requests',
  'post',
  '/followers/:id/accept',
  'Let this profile follow',
  (a, id) => s.answerFollow(a, id, true),
);
change(
  requests,
  '/requests',
  'post',
  '/followers/:id/decline',
  'Refuse this follower',
  (a, id) => s.answerFollow(a, id, false),
);

document({
  ...shared,
  method: 'post',
  path: '/profiles/:id/block',
  summary: 'Block the owner of this profile with all their pets and pages',
  params: idParams,
});
profiles.post('/:id/block', async (req, res) => {
  const { id } = idParams.parse(req.params);
  await SocialService.block(currentActor(res).userId, id);
  res.status(204).end();
});

profiles.get('/', async (req, res) => {
  const { ids } = idsQuery.parse(req.query);
  respond(res, await ProfilesService.getMany(currentActor(res), ids));
});
profiles.get('/:id', async (req, res) => {
  respond(res, await ProfilesService.get(currentActor(res), req.params.id));
});
profiles.get('/:id/:list', async (req, res) => {
  const { id, list } = listParams.parse(req.params);
  const { items, meta } = await SocialService.listTies(
    currentActor(res),
    id,
    list,
    cursorQuery.parse(req.query),
  );
  respond(res, items, { meta });
});
requests.get('/:list', async (req, res) => {
  const { list } = requestParams.parse(req.params);
  const { items, meta } = await SocialService.listRequests(
    currentActor(res),
    list,
    cursorQuery.parse(req.query),
  );
  respond(res, items, { meta });
});

export const ProfileRoutes = profiles;
export const RequestRoutes = requests;
