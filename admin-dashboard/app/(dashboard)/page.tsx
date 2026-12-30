import type { Metadata } from "next";
import { SystemStatusCard } from "./system-status-card";

export const metadata: Metadata = { title: "Overview" };

// The dashboard shell renders pages in the browser only, after it knows the admin,
// so Next.js cannot check them for instant navigation on the server.
export const instant = false;

export default function OverviewPage() {
  return (
    <main className="flex flex-col gap-6">
      <h1 className="text-xl font-semibold">Overview</h1>
      <SystemStatusCard />
    </main>
  );
}
