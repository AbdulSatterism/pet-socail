import type { Prisma } from '@/util/db';

export type AdminActor = { id: string; ip?: string };

/** Every admin write calls this in the same transaction as the change. */
export const audit = (
  tx: Prisma.TransactionClient,
  actor: AdminActor,
  entry: {
    action: string;
    target?: string;
    targetId?: string;
    before?: Prisma.InputJsonValue;
    after?: Prisma.InputJsonValue;
  },
) =>
  tx.adminAuditLog.create({
    data: { adminId: actor.id, ip: actor.ip, ...entry },
  });
