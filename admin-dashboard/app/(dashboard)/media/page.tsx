import type { Metadata } from "next";
import { Suspense } from "react";
import { TableSkeleton } from "@/components/paged-table";
import { MediaTable } from "./media-table";

export const metadata: Metadata = { title: "Media jobs" };
// The dashboard shell renders pages in the browser only, after it knows the admin,
// so Next.js cannot check them for instant navigation on the server.
export const instant = false;

export default function MediaPage() {
  return (
    <main className="flex flex-col gap-6">
      <h1 className="text-xl font-semibold">Media jobs</h1>
      <p className="text-sm text-muted-foreground">
        Uploads whose processing failed. Retry one once the cause is fixed; the raw file is
        kept for a day.
      </p>
      <Suspense fallback={<TableSkeleton />}>
        <MediaTable />
      </Suspense>
    </main>
  );
}
