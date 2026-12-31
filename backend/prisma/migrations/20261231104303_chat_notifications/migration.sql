-- AlterTable
ALTER TABLE "Conversation" ADD COLUMN     "startedById" UUID;

-- AlterTable
ALTER TABLE "ConversationMember" ADD COLUMN     "isCleared" BOOLEAN NOT NULL DEFAULT false;

-- AlterTable
ALTER TABLE "Message" ADD COLUMN     "hiddenFor" UUID[];

-- AlterTable
ALTER TABLE "Notification" ADD COLUMN     "actorIds" UUID[];

-- AlterTable
ALTER TABLE "User" ADD COLUMN     "mutedPush" TEXT[];

-- CreateTable
CREATE TABLE "Announcement" (
    "id" UUID NOT NULL,
    "adminId" UUID NOT NULL,
    "title" VARCHAR(80) NOT NULL,
    "body" VARCHAR(500) NOT NULL,
    "cityId" INTEGER,
    "species" "Species",
    "recipients" INTEGER NOT NULL DEFAULT 0,
    "sentAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "Announcement_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "Announcement_createdAt_idx" ON "Announcement"("createdAt");

-- AddForeignKey
ALTER TABLE "Announcement" ADD CONSTRAINT "Announcement_adminId_fkey" FOREIGN KEY ("adminId") REFERENCES "AdminUser"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Announcement" ADD CONSTRAINT "Announcement_cityId_fkey" FOREIGN KEY ("cityId") REFERENCES "City"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- One unread row per group. Prisma cannot express a partial unique index.
CREATE UNIQUE INDEX "Notification_unread_group_key" ON "Notification" ("userId", "groupKey")
  WHERE "readAt" IS NULL AND "groupKey" IS NOT NULL;
