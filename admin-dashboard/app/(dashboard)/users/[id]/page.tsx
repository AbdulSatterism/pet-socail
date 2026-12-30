import type { Metadata } from "next";
import { Suspense } from "react";
import { UsersTableSkeleton } from "../users-table";
import { UserDetailView } from "./user-detail";

export const metadata: Metadata = { title: "User" };

// The dashboard shell renders pages in the browser only, after it knows the admin,
// so Next.js cannot check them for instant navigation on the server.
export const instant = false;

export default function UserPage({ params }: PageProps<"/users/[id]">) {
  return (
    <main>
      <Suspense fallback={<UsersTableSkeleton />}>
        {params.then(({ id }) => (
          <UserDetailView id={id} />
        ))}
      </Suspense>
    </main>
  );
}
