"use client";

import { keepPreviousData, useQuery } from "@tanstack/react-query";
import Link from "next/link";
import { FilterSelect } from "@/components/filter-controls";
import { PagedTable } from "@/components/paged-table";
import { TableCell, TableRow } from "@/components/ui/table";
import { formatTime, Picture } from "@/components/user-parts";
import { oneOf, useFilters } from "@/hooks/use-filters";
import { api, unwrapBody } from "@/lib/api/client";
import { contentNames, reasonNames, reportStatusNames } from "@/lib/names";
import { SeverityBadge } from "./severity-badge";

// Nothing sets "In review" yet, so it is not offered.
const { OPEN, ACTIONED, DISMISSED } = reportStatusNames;
const statuses = { OPEN, ACTIONED, DISMISSED };

const contentTarget: Record<string, string> = { ...contentNames, MESSAGE: "Message" };

export function ReportsTable() {
  const { values, page, set } = useFilters("status", "reason");
  const query = {
    status: oneOf(reportStatusNames, values.status) ?? ("OPEN" as const),
    reason: oneOf(reasonNames, values.reason),
    page,
    pageSize: 20,
  };
  const reports = useQuery({
    queryKey: ["reports", query],
    queryFn: () => unwrapBody(api.GET("/api/v1/admin/reports", { params: { query } })),
    placeholderData: keepPreviousData,
  });

  return (
    <div className="flex flex-col gap-4">
      <div className="flex flex-wrap items-center gap-2">
        <FilterSelect
          label="Status"
          value={query.status}
          options={statuses}
          onChange={(value) => set({ status: value })}
        />
        <FilterSelect
          label="Reason"
          all="All reasons"
          value={query.reason ?? ""}
          options={reasonNames}
          onChange={(value) => set({ reason: value })}
        />
      </div>
      <PagedTable
        query={reports}
        columns={["Reason", "About", "Details", "Reported"]}
        noun="reports"
        empty={query.status === "OPEN" ? "The queue is empty." : "No reports found."}
        onPage={(next) => set({ page: next })}
        row={(r) => (
          <TableRow key={r.id}>
            <TableCell>
              <div className="flex items-center gap-2">
                <SeverityBadge severity={r.severity} />
                <Link href={`/reports/${r.id}`} className="font-medium hover:underline">
                  {reasonNames[r.reason]}
                </Link>
              </div>
            </TableCell>
            <TableCell>
              {r.preview ? (
                <div className="flex items-center gap-3">
                  <Picture url={r.preview.avatarUrl} name={r.preview.name} />
                  <div>
                    <p>{r.preview.name}</p>
                    <p className="text-xs text-muted-foreground">
                      {r.target !== "PROFILE" && `${contentTarget[r.target] ?? r.target} by `}
                      {r.preview.owner.fullName ?? r.preview.owner.email}
                    </p>
                  </div>
                </div>
              ) : (
                "Deleted"
              )}
            </TableCell>
            <TableCell className="max-w-xs truncate">{r.details ?? "No details"}</TableCell>
            <TableCell>{formatTime(r.createdAt)}</TableCell>
          </TableRow>
        )}
      />
    </div>
  );
}
