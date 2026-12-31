import type { Metadata } from "next";
import { Suspense } from "react";
import { TableSkeleton } from "@/components/paged-table";
import { ContentTable } from "./content-table";

export const metadata: Metadata = { title: "Content" };
// The dashboard shell renders pages in the browser only, after it knows the admin,
// so Next.js cannot check them for instant navigation on the server.
export const instant = false;

export default function ContentPage() {
  return (
    <main className="flex flex-col gap-6">
      <h1 className="text-xl font-semibold">Content</h1>
      <Suspense fallback={<TableSkeleton />}>
        <ContentTable />
      </Suspense>
    </main>
  );
}
