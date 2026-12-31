"use client";

import { keepPreviousData, useQuery } from "@tanstack/react-query";
import { PagedTable } from "@/components/paged-table";
import { Badge } from "@/components/ui/badge";
import { TableCell, TableRow } from "@/components/ui/table";
import { formatTime } from "@/components/user-parts";
import { useFilters } from "@/hooks/use-filters";
import { api, unwrapBody } from "@/lib/api/client";
import { speciesNames } from "@/lib/names";
import { AnnouncementDialog } from "./announcement-dialog";

export function Announcements() {
  const { page, set } = useFilters<never>();
  const query = { page, pageSize: 20 };
  const announcements = useQuery({
    queryKey: ["announcements", query],
    queryFn: () => unwrapBody(api.GET("/api/v1/admin/announcements", { params: { query } })),
    placeholderData: keepPreviousData,
    // Looks again while the worker is sending one.
    refetchInterval: ({ state }) =>
      state.data?.data.some((a) => a.sentAt === null) ? 2_000 : false,
  });

  return (
    <div className="flex flex-col gap-4">
      <AnnouncementDialog />
      <PagedTable
        query={announcements}
        columns={["Message", "For", { label: "Owners", right: true }, "Sent"]}
        noun="announcements"
        empty="Nothing was announced yet."
        onPage={(next) => set({ page: next })}
        row={(a) => (
          <TableRow key={a.id}>
            <TableCell className="max-w-md whitespace-normal">
              <p className="font-medium">{a.title}</p>
              <p className="break-words text-muted-foreground">{a.body}</p>
            </TableCell>
            <TableCell>
              {[a.species ? `${speciesNames[a.species]} owners` : "All owners", a.city]
                .filter(Boolean)
                .join(" in ")}
            </TableCell>
            <TableCell className="text-right tabular-nums">{a.recipients}</TableCell>
            <TableCell>
              {a.sentAt ? formatTime(a.sentAt) : <Badge variant="outline">Sending</Badge>}
              <p className="text-xs text-muted-foreground">by {a.adminName}</p>
            </TableCell>
          </TableRow>
        )}
      />
    </div>
  );
}
