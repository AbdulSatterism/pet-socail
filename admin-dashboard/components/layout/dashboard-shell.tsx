"use client";

import { useQuery } from "@tanstack/react-query";
import { useRouter } from "next/navigation";
import { Suspense, useEffect, type ReactNode } from "react";
import { ErrorState } from "@/components/error-state";
import { AppSidebar } from "@/components/layout/app-sidebar";
import { SidebarInset, SidebarProvider, SidebarTrigger } from "@/components/ui/sidebar";
import { Skeleton } from "@/components/ui/skeleton";
import { sessionQuery } from "@/lib/api/session";

/** Shows pages to signed-in admins only. The API checks the session again on every call. */
export function DashboardShell({ children }: { children: ReactNode }) {
  const router = useRouter();
  const session = useQuery(sessionQuery);
  const signedOut = session.data === null;

  useEffect(() => {
    if (signedOut) router.replace("/login");
  }, [signedOut, router]);

  if (session.isError && !session.data) {
    return <ErrorState error={session.error} onRetry={() => session.refetch()} />;
  }
  if (!session.data) {
    return (
      <div className="flex flex-col gap-4 p-6" role="status" aria-label="Loading">
        <Skeleton className="h-8 w-48" />
        <Skeleton className="h-40 w-full" />
      </div>
    );
  }

  return (
    <SidebarProvider>
      <Suspense>
        <AppSidebar admin={session.data} />
      </Suspense>
      <SidebarInset className="bg-background">
        <header className="flex h-12 items-center border-b bg-card px-4 md:hidden">
          <SidebarTrigger />
        </header>
        <div className="p-4 md:p-6">{children}</div>
      </SidebarInset>
    </SidebarProvider>
  );
}
