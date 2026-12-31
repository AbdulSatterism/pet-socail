import { z } from 'zod';
import {
  PageCategory,
  PetGender,
  prisma,
  type Profile,
  ProfileKind,
  Species,
} from '@/util/db';
import { fileUrl } from '@/util/storage';
import type { Actor } from '../../middlewares/actAs';

export const withOwnerName = {
  include: { owner: { select: { fullName: true } } },
} as const;
export type WithOwner = Profile & { owner: { fullName: string | null } };

const relationSchema = z.object({
  isOwn: z.boolean(),
  follow: z.enum(['NONE', 'REQUESTED', 'FOLLOWING']),
  followsMe: z.boolean(),
  friend: z.enum(['NONE', 'SENT', 'RECEIVED', 'FRIENDS']),
  muted: z.boolean(),
});
export type Relation = z.infer<typeof relationSchema>;

export const summarySchema = z.object({
  id: z.uuid(),
  kind: z.enum(ProfileKind),
  handle: z.string(),
  name: z.string(),
  avatarUrl: z.string().nullable(),
  ownerName: z.string().nullable(),
  species: z.enum(Species).nullable(),
  breed: z.string().nullable(),
  pageCategory: z.enum(PageCategory).nullable(),
  verified: z.boolean(),
  isPrivate: z.boolean(),
  relation: relationSchema,
});

export const publicProfileSchema = summarySchema.extend({
  bio: z.string().nullable(),
  gender: z.enum(PetGender).nullable(),
  birthDate: z.string().nullable(),
  traits: z.array(z.string()),
  /** City and area only, never an address. */
  place: z.string().nullable(),
  postCount: z.number().int(),
  followerCount: z.number().int(),
  followingCount: z.number().int(),
  friendCount: z.number().int(),
  /** False for a private profile that the viewer does not follow. */
  canSeeContent: z.boolean(),
});

/** What the acting profile has to do with each of these profiles, in four queries. */
export const relationsOf = async (actor: Actor, profiles: Profile[]) => {
  const me = actor.profile.id;
  const ids = { in: profiles.map(p => p.id) };
  const [follows, friends, requests, mutes] = await Promise.all([
    prisma.follow.findMany({
      where: {
        OR: [
          { followerId: me, followingId: ids },
          { followerId: ids, followingId: me },
        ],
      },
    }),
    prisma.friendship.findMany({
      where: {
        OR: [
          { profileAId: me, profileBId: ids },
          { profileAId: ids, profileBId: me },
        ],
      },
    }),
    prisma.friendRequest.findMany({
      where: {
        status: 'PENDING',
        OR: [
          { requesterId: me, addresseeId: ids },
          { requesterId: ids, addresseeId: me },
        ],
      },
    }),
    prisma.mute.findMany({ where: { muterId: me, mutedId: ids } }),
  ]);

  return (p: Profile): Relation => {
    const following = follows.find(
      f => f.followingId === p.id && f.followerId === me,
    );
    return {
      isOwn: p.ownerId === actor.userId,
      follow: !following
        ? 'NONE'
        : following.approvedAt
          ? 'FOLLOWING'
          : 'REQUESTED',
      followsMe: follows.some(
        f => f.followerId === p.id && f.followingId === me && f.approvedAt,
      ),
      friend: friends.some(f => f.profileAId === p.id || f.profileBId === p.id)
        ? 'FRIENDS'
        : requests.some(r => r.addresseeId === p.id)
          ? 'SENT'
          : requests.some(r => r.requesterId === p.id)
            ? 'RECEIVED'
            : 'NONE',
      muted: mutes.some(m => m.mutedId === p.id),
    };
  };
};

const toSummary = (p: WithOwner, relation: Relation) => ({
  id: p.id,
  kind: p.kind,
  handle: p.handle,
  name: p.name,
  avatarUrl: fileUrl(p.avatarKey),
  ownerName: p.owner.fullName,
  species: p.species,
  breed: p.breed,
  pageCategory: p.pageCategory,
  verified: Boolean(p.verifiedAt),
  isPrivate: p.isPrivate,
  relation,
});

export const toSummaries = async (actor: Actor, profiles: WithOwner[]) => {
  if (!profiles.length) return [];
  const relation = await relationsOf(actor, profiles);
  return profiles.map(p => toSummary(p, relation(p)));
};

type WithPlace = Profile & {
  owner: {
    fullName: string | null;
    city: { name: string } | null;
    area: { name: string } | null;
  };
};

export const toPublicProfile = async (actor: Actor, p: WithPlace) => {
  const relation = (await relationsOf(actor, [p]))(p);
  return {
    ...toSummary(p, relation),
    bio: p.bio,
    gender: p.gender,
    birthDate: p.birthDate?.toISOString().slice(0, 10) ?? null,
    traits: p.traits,
    place:
      [p.owner.area?.name, p.owner.city?.name].filter(Boolean).join(', ') ||
      null,
    postCount: p.postCount,
    followerCount: p.followerCount,
    followingCount: p.followingCount,
    friendCount: p.friendCount,
    canSeeContent:
      !p.isPrivate || relation.isOwn || relation.follow === 'FOLLOWING',
  };
};
