import type { Metadata } from "next";
import { Suspense } from "react";
import { TableSkeleton } from "@/components/paged-table";
import { Announcements } from "./announcements";

export const metadata: Metadata = { title: "Announcements" };
// The dashboard shell renders pages in the browser only, after it knows the admin,
// so Next.js cannot check them for instant navigation on the server.
export const instant = false;

export default function AnnouncementsPage() {
  return (
    <main className="flex flex-col gap-6">
      <h1 className="text-xl font-semibold">Announcements</h1>
      <Suspense fallback={<TableSkeleton />}>
        <Announcements />
      </Suspense>
    </main>
  );
}
