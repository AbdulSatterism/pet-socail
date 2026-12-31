"use client";

import { keepPreviousData, useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import Link from "next/link";
import { PagedTable } from "@/components/paged-table";
import { Button } from "@/components/ui/button";
import { TableCell, TableRow } from "@/components/ui/table";
import { formatTime } from "@/components/user-parts";
import { useFilters } from "@/hooks/use-filters";
import { api, unwrap, unwrapBody } from "@/lib/api/client";

const typeNames = { IMAGE: "Picture", VIDEO: "Video" } as const;

function megabytes(bytes: number | null) {
  if (!bytes) return "—";
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
}

export function MediaTable() {
  const { page, set } = useFilters<"tab">();
  const query = { page, pageSize: 20 };
  const queryClient = useQueryClient();
  const failed = useQuery({
    queryKey: ["failed-media", query],
    queryFn: () => unwrapBody(api.GET("/api/v1/admin/media/failed", { params: { query } })),
    placeholderData: keepPreviousData,
  });

  const retry = useMutation({
    mutationFn: (id: string) =>
      unwrap(api.POST("/api/v1/admin/media/{id}/retry", { params: { path: { id } } })),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ["failed-media"] }),
  });

  return (
    <div className="flex flex-col gap-4">
      {retry.isError && (
        <p role="alert" className="text-sm text-destructive">
          Could not start it again. The upload may be gone.
        </p>
      )}
      <PagedTable
        query={failed}
        columns={["Type", "Size", "Uploader", "Failed", ""]}
        noun="failed uploads"
        empty="No failed media jobs. Everything processed."
        onPage={(next) => set({ page: next })}
        row={({ id, type, sizeBytes, createdAt, uploader }) => (
          <TableRow key={id}>
            <TableCell>{typeNames[type]}</TableCell>
            <TableCell>{megabytes(sizeBytes)}</TableCell>
            <TableCell>
              <Link href={`/users/${uploader.id}`} className="hover:underline">
                {uploader.fullName ?? uploader.email}
              </Link>
            </TableCell>
            <TableCell>{formatTime(createdAt)}</TableCell>
            <TableCell className="text-right">
              <Button
                size="sm"
                variant="outline"
                disabled={retry.isPending}
                onClick={() => retry.mutate(id)}
              >
                Retry
              </Button>
            </TableCell>
          </TableRow>
        )}
      />
    </div>
  );
}
