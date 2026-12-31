-- AlterTable
ALTER TABLE "Message" ALTER COLUMN "hiddenFor" SET DEFAULT ARRAY[]::UUID[];

-- AlterTable
ALTER TABLE "Notification" ALTER COLUMN "actorIds" SET DEFAULT ARRAY[]::UUID[];

-- AlterTable
ALTER TABLE "User" ALTER COLUMN "mutedPush" SET DEFAULT ARRAY[]::TEXT[];

-- Rows from before the default hold NULL, which filters would leave out.
UPDATE "User" SET "mutedPush" = '{}' WHERE "mutedPush" IS NULL;
UPDATE "Message" SET "hiddenFor" = '{}' WHERE "hiddenFor" IS NULL;
UPDATE "Notification" SET "actorIds" = '{}' WHERE "actorIds" IS NULL;
