"use client";

import { useQuery } from "@tanstack/react-query";
import { ErrorState } from "@/components/error-state";
import { Badge } from "@/components/ui/badge";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Skeleton } from "@/components/ui/skeleton";
import { api, unwrap, type SystemStatus } from "@/lib/api/client";

const parts: { key: keyof SystemStatus; label: string; use: string }[] = [
  { key: "database", label: "Database", use: "Stores all data" },
  { key: "redis", label: "Redis", use: "Limits, jobs and live events" },
  { key: "worker", label: "Worker", use: "Email, push and other background jobs" },
];

export function SystemStatusCard() {
  const status = useQuery({
    queryKey: ["system"],
    queryFn: () => unwrap(api.GET("/api/v1/admin/system")),
    refetchInterval: 15_000,
  });

  return (
    <Card className="max-w-xl">
      <CardHeader>
        <CardTitle>
          <h2>System status</h2>
        </CardTitle>
        <CardDescription>Checked every 15 seconds.</CardDescription>
      </CardHeader>
      <CardContent>
        {status.isError ? (
          <ErrorState error={status.error} onRetry={() => status.refetch()} />
        ) : (
          <ul className="divide-y">
            {parts.map(({ key, label, use }) => (
              <li key={key} className="flex items-center justify-between gap-4 py-3">
                <div>
                  <p className="text-sm font-medium">{label}</p>
                  <p className="text-xs text-muted-foreground">{use}</p>
                </div>
                {!status.data ? (
                  <Skeleton className="h-5 w-16" />
                ) : status.data[key] === "up" ? (
                  <Badge variant="secondary">Running</Badge>
                ) : (
                  <Badge variant="destructive">Not running</Badge>
                )}
              </li>
            ))}
          </ul>
        )}
      </CardContent>
    </Card>
  );
}
