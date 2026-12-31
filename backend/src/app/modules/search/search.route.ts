import express from 'express';
import { z } from 'zod';
import { cursorMeta, document } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { ProfileKind, Species } from '@/util/db';
import { cursorQuery } from '@/util/paging';
import actAs, { currentActor } from '../../middlewares/actAs';
import requireUser, { currentAuth } from '../../middlewares/auth';
import rateLimit from '../../middlewares/rateLimit';
import { summarySchema } from '../profiles/publicProfile';
import { SearchService } from './search.service';

const query = cursorQuery.extend({
  q: z.string().trim().min(1).max(60),
  kind: z.enum(ProfileKind).optional(),
  species: z.enum(Species).optional(),
});
const suggestedQuery = z.object({
  limit: z.coerce.number().int().min(1).max(30).default(15),
});

const shared = {
  tag: 'Search',
  auth: 'user' as const,
  actor: true,
  method: 'get' as const,
};
document({
  ...shared,
  path: '/search/profiles',
  summary: 'Pets and pages by name, handle or owner',
  query,
  data: z.array(summarySchema),
  meta: cursorMeta,
});
document({
  ...shared,
  path: '/search/suggested',
  summary: 'Profiles this one may like to follow',
  query: suggestedQuery,
  data: z.array(summarySchema),
});

const router = express.Router();
router.use(requireUser, actAs);

router.get(
  '/profiles',
  rateLimit({
    name: 'search',
    limit: 120,
    windowSeconds: 60,
    key: (_req, res) => currentAuth(res).user.id,
  }),
  async (req, res) => {
    const { items, meta } = await SearchService.profiles(
      currentActor(res),
      query.parse(req.query),
    );
    respond(res, items, { meta });
  },
);
router.get('/suggested', async (req, res) => {
  const { limit } = suggestedQuery.parse(req.query);
  respond(res, await SearchService.suggested(currentActor(res), limit));
});

export const SearchRoutes = router;
