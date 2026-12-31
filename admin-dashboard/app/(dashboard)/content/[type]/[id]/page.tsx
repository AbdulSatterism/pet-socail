import type { Metadata } from "next";
import { Suspense } from "react";
import { TableSkeleton } from "@/components/paged-table";
import { ContentDetailView } from "./content-detail";

export const metadata: Metadata = { title: "Content" };
// The dashboard shell renders pages in the browser only, after it knows the admin,
// so Next.js cannot check them for instant navigation on the server.
export const instant = false;

export default function ContentItemPage({ params }: PageProps<"/content/[type]/[id]">) {
  return (
    <main>
      <Suspense fallback={<TableSkeleton />}>
        {params.then(({ type, id }) => (
          <ContentDetailView type={type} id={id} />
        ))}
      </Suspense>
    </main>
  );
}
