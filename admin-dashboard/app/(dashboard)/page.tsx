import type { Metadata } from "next";
import { SystemStatusCard } from "./system-status-card";

export const metadata: Metadata = { title: "Overview" };

export default function OverviewPage() {
  return (
    <main className="flex flex-col gap-6">
      <h1 className="text-xl font-semibold">Overview</h1>
      <SystemStatusCard />
    </main>
  );
}
