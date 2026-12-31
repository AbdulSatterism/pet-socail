import { Prisma, prisma, type ReportReason } from '@/util/db';
import AppError from '../../errors/AppError';
import type { Actor } from '../../middlewares/actAs';
import { ChatService } from '../chat/chat.service';
import { CommentsService } from '../comments/comments.service';
import { PostsService } from '../posts/posts.service';
import { visibilityFilter } from '../profiles/visibility';
import { StoriesService } from '../stories/stories.service';

type Target = 'PROFILE' | 'POST' | 'COMMENT' | 'STORY' | 'MESSAGE';
type Input = {
  target: Target;
  targetId: string;
  reason: ReportReason;
  details?: string;
};

/** The profile behind the target. Throws when the reporter may not see it. */
const authorOf = async (actor: Actor, target: Target, id: string) => {
  switch (target) {
    case 'PROFILE':
      return id;
    case 'POST':
      return (await PostsService.visible(actor, id)).authorId;
    case 'COMMENT':
      return (await CommentsService.visible(actor, id)).authorId;
    case 'MESSAGE':
      return (await ChatService.visibleMessage(actor, id)).senderId;
    case 'STORY':
      return (await StoriesService.visible(actor, id)).authorId;
  }
};

/** One report per person and target. Reporting again after a decision opens it again. */
const create = async (
  actor: Actor,
  { target, targetId, reason, details }: Input,
) => {
  const reporterId = actor.userId;
  const author = await prisma.profile.findFirst({
    where: {
      AND: [
        { id: await authorOf(actor, target, targetId) },
        visibilityFilter(reporterId),
      ],
    },
  });
  if (!author) throw new AppError(404, 'Not found');
  if (author.ownerId === reporterId) {
    throw new AppError(400, 'This is your own', 'OWN_PROFILE');
  }
  try {
    await prisma.report.create({
      data: { reporterId, target, targetId, reason, details },
    });
  } catch (err) {
    if (
      !(
        err instanceof Prisma.PrismaClientKnownRequestError &&
        err.code === 'P2002'
      )
    )
      throw err;
    await prisma.report.updateMany({
      where: {
        reporterId,
        target,
        targetId,
        status: { in: ['ACTIONED', 'DISMISSED'] },
      },
      data: {
        reason,
        details: details ?? null,
        status: 'OPEN',
        assignedToId: null,
        resolvedAt: null,
        createdAt: new Date(),
      },
    });
  }
};

export const ReportsService = { create };
