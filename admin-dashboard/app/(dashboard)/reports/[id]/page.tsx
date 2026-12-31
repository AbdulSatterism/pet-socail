import type { Metadata } from "next";
import { Suspense } from "react";
import { TableSkeleton } from "@/components/paged-table";
import { ReportDetailView } from "./report-detail";

export const metadata: Metadata = { title: "Report" };
// The dashboard shell renders pages in the browser only, after it knows the admin,
// so Next.js cannot check them for instant navigation on the server.
export const instant = false;

export default function ReportPage({ params }: PageProps<"/reports/[id]">) {
  return (
    <main>
      <Suspense fallback={<TableSkeleton />}>
        {params.then(({ id }) => (
          <ReportDetailView id={id} />
        ))}
      </Suspense>
    </main>
  );
}
