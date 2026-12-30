import express from 'express';
import { z } from 'zod';
import { document } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { PetGender, ProfileKind, Species } from '@/util/db';
import requireUser, { currentAuth } from '../../middlewares/auth';
import { SessionService } from '../auth/session.service';
import { ProfilesService } from '../profiles/profiles.service';
import { MeService } from './me.service';

/** Optional text: spaces are cut and an empty value counts as missing. */
const text = (max: number) =>
  z
    .string()
    .trim()
    .max(max)
    .transform(v => v || undefined)
    .optional();

const ownerSchema = z.object({
  fullName: z.string().trim().min(2).max(80),
  cityId: z.number().int().positive(),
  areaId: z.number().int().positive().optional(),
  bio: text(300),
  avatarMediaId: z.uuid().optional(),
});
const petSchema = z.object({
  name: z.string().trim().min(1).max(50),
  species: z.enum(Species),
  breed: text(60),
  bio: text(300),
  gender: z.enum(PetGender).optional(),
  birthDate: z.iso
    .date()
    .refine(
      v => v <= new Date().toISOString().slice(0, 10) && v >= '1950-01-01',
      'is not possible',
    )
    .optional(),
  traits: z.array(z.string().trim().min(1).max(40)).max(8).optional(),
  avatarMediaId: z.uuid().optional(),
});

const place = z.object({ id: z.number().int(), name: z.string() });
const profileSchema = z.object({
  id: z.uuid(),
  kind: z.enum(ProfileKind),
  handle: z.string(),
  name: z.string(),
  avatarUrl: z.string().nullable(),
  bio: z.string().nullable(),
  species: z.enum(Species).nullable(),
  breed: z.string().nullable(),
  gender: z.enum(PetGender).nullable(),
  birthDate: z.string().nullable(),
  traits: z.array(z.string()),
  isPrimary: z.boolean(),
});
const meSchema = z.object({
  id: z.uuid(),
  email: z.email(),
  fullName: z.string().nullable(),
  avatarUrl: z.string().nullable(),
  bio: z.string().nullable(),
  city: place.nullable(),
  area: place.nullable(),
  activeProfileId: z.uuid().nullable(),
  profiles: z.array(profileSchema),
  nextStep: z.enum(['OWNER_PROFILE', 'PET_PROFILE', 'DONE']),
});
export const sessionSchema = z.object({
  id: z.uuid(),
  userAgent: z.string().nullable(),
  ip: z.string().nullable(),
  lastUsedAt: z.iso.datetime(),
  current: z.boolean(),
});
const idParams = z.object({ id: z.uuid() });

const shared = { tag: 'Me', auth: 'user' as const };
document({
  ...shared,
  method: 'get',
  path: '/me',
  summary: 'The logged-in owner, their pets and the next setup step',
  data: meSchema,
});
document({
  ...shared,
  method: 'patch',
  path: '/me',
  summary: 'Save the owner profile',
  body: ownerSchema,
  data: meSchema,
});
document({
  ...shared,
  method: 'post',
  path: '/me/pets',
  summary: 'Add a pet. The first one is the primary pet',
  body: petSchema,
  data: profileSchema,
  status: 201,
  errors: { 409: 'MEDIA_NOT_READY or PET_LIMIT' },
});
document({
  ...shared,
  method: 'get',
  path: '/me/sessions',
  summary: 'Phones that are logged in',
  data: z.array(sessionSchema),
});
document({
  ...shared,
  method: 'delete',
  path: '/me/sessions/:id',
  summary: 'Log out one phone',
  params: idParams,
});

const router = express.Router();
router.use(requireUser);

router.get('/', async (_req, res) =>
  respond(res, await MeService.get(currentAuth(res).user.id)),
);
router.patch('/', async (req, res) => {
  const input = ownerSchema.parse(req.body);
  respond(res, await MeService.updateOwner(currentAuth(res).user.id, input));
});
router.post('/pets', async (req, res) => {
  const input = petSchema.parse(req.body);
  respond(
    res,
    await ProfilesService.createPet(currentAuth(res).user.id, input),
    { status: 201 },
  );
});
router.get('/sessions', async (_req, res) => {
  const { user, familyId } = currentAuth(res);
  respond(res, await SessionService.list(user.id, familyId));
});
router.delete('/sessions/:id', async (req, res) => {
  const { id } = idParams.parse(req.params);
  await SessionService.revokeOwn(currentAuth(res).user.id, id);
  res.status(204).end();
});

export const MeRoutes = router;
