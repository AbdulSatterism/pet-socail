"use client";

import type { ReactNode } from "react";
import { ErrorState } from "@/components/error-state";
import { Button } from "@/components/ui/button";
import { Skeleton } from "@/components/ui/skeleton";
import { Table, TableBody, TableHead, TableHeader, TableRow } from "@/components/ui/table";

type Column = string | { label: string; right: true };
type Query<Row> = {
  data?: { data: Row[]; meta: { page: number; pageSize: number; total: number } };
  isError: boolean;
  error: unknown;
  isPlaceholderData: boolean;
  refetch: () => unknown;
};

/** A table with its loading, empty and error states and the page buttons. */
export function PagedTable<Row>(props: {
  query: Query<Row>;
  columns: Column[];
  row: (row: Row) => ReactNode;
  empty: string;
  /** For the total, such as "users". */
  noun: string;
  onPage: (page: number) => void;
}) {
  const { query, columns, row, empty, noun, onPage } = props;
  if (query.isError) return <ErrorState error={query.error} onRetry={() => query.refetch()} />;
  if (!query.data) return <TableSkeleton />;

  const { page, pageSize, total } = query.data.meta;
  const pages = Math.max(1, Math.ceil(total / pageSize));
  return (
    <>
      {query.data.data.length === 0 ? (
        <p className="rounded-lg border bg-card py-12 text-center text-sm text-muted-foreground">
          {empty}
        </p>
      ) : (
        <div className="rounded-lg border bg-card" aria-busy={query.isPlaceholderData}>
          <Table>
            <TableHeader>
              <TableRow>
                {columns.map((column) =>
                  typeof column === "string" ? (
                    <TableHead key={column}>{column}</TableHead>
                  ) : (
                    <TableHead key={column.label} className="text-right">
                      {column.label}
                    </TableHead>
                  ),
                )}
              </TableRow>
            </TableHeader>
            <TableBody>{query.data.data.map(row)}</TableBody>
          </Table>
        </div>
      )}
      <nav aria-label="Pages" className="flex items-center justify-between text-sm">
        <p className="text-muted-foreground">
          {total} {noun}, page {page} of {pages}
        </p>
        <div className="flex gap-2">
          <Button variant="outline" disabled={page <= 1} onClick={() => onPage(page - 1)}>
            Previous
          </Button>
          <Button variant="outline" disabled={page >= pages} onClick={() => onPage(page + 1)}>
            Next
          </Button>
        </div>
      </nav>
    </>
  );
}

export function TableSkeleton() {
  return (
    <div role="status" aria-label="Loading" className="flex flex-col gap-2">
      {Array.from({ length: 6 }, (_, i) => (
        <Skeleton key={i} className="h-12 w-full" />
      ))}
    </div>
  );
}
