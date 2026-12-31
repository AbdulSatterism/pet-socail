-- Search inside names. Trusted extension: the database owner may create it.
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- CreateIndex
CREATE INDEX "Profile_followerCount_id_idx" ON "Profile"("followerCount", "id");

-- CreateIndex
CREATE INDEX "Profile_name_idx" ON "Profile" USING GIN ("name" gin_trgm_ops);

-- CreateIndex
CREATE INDEX "Profile_handle_idx" ON "Profile" USING GIN ("handle" gin_trgm_ops);

-- CreateIndex
CREATE INDEX "User_fullName_idx" ON "User" USING GIN ("fullName" gin_trgm_ops);

-- One open friend request per pair, whoever sent it. Prisma cannot express this index.
CREATE UNIQUE INDEX "FriendRequest_pending_pair_key" ON "FriendRequest"
  (LEAST("requesterId", "addresseeId"), GREATEST("requesterId", "addresseeId"))
  WHERE "status" = 'PENDING';
