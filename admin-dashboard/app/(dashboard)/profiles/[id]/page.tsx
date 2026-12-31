import type { Metadata } from "next";
import { Suspense } from "react";
import { TableSkeleton } from "@/components/paged-table";
import { ProfileDetailView } from "./profile-detail";

export const metadata: Metadata = { title: "Profile" };
// The dashboard shell renders pages in the browser only, after it knows the admin,
// so Next.js cannot check them for instant navigation on the server.
export const instant = false;

export default function ProfilePage({ params }: PageProps<"/profiles/[id]">) {
  return (
    <main>
      <Suspense fallback={<TableSkeleton />}>
        {params.then(({ id }) => (
          <ProfileDetailView id={id} />
        ))}
      </Suspense>
    </main>
  );
}
