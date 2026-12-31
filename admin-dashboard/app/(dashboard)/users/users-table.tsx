"use client";

import { keepPreviousData, useQuery } from "@tanstack/react-query";
import Link from "next/link";
import { FilterSelect, SearchBox } from "@/components/filter-controls";
import { PagedTable } from "@/components/paged-table";
import { TableCell, TableRow } from "@/components/ui/table";
import { formatDay, Picture, StatusBadge } from "@/components/user-parts";
import { oneOf, useFilters } from "@/hooks/use-filters";
import { api, unwrapBody } from "@/lib/api/client";
import { statusNames } from "@/lib/names";

export function UsersTable() {
  const { values, page, set } = useFilters("q", "status");
  const q = values.q || undefined;
  const status = oneOf(statusNames, values.status);
  const users = useQuery({
    queryKey: ["users", { q, status, page }],
    queryFn: () =>
      unwrapBody(
        api.GET("/api/v1/admin/users", { params: { query: { q, status, page, pageSize: 20 } } }),
      ),
    placeholderData: keepPreviousData,
  });

  return (
    <div className="flex flex-col gap-4">
      <div className="flex flex-wrap items-center gap-2">
        <SearchBox
          value={values.q}
          label="Search users"
          placeholder="Email, name, pet or @handle"
          onSearch={(text) => set({ q: text })}
        />
        <FilterSelect
          label="Status"
          all="All statuses"
          value={status ?? ""}
          options={statusNames}
          onChange={(value) => set({ status: value })}
        />
      </div>
      <PagedTable
        query={users}
        columns={["User", "Place", { label: "Pets", right: true }, "Joined", "Status"]}
        noun="users"
        empty="No users found."
        onPage={(next) => set({ page: next })}
        row={(user) => (
          <TableRow key={user.id}>
            <TableCell>
              <div className="flex items-center gap-3">
                <Picture url={user.avatarUrl} name={user.fullName ?? user.email} />
                <div>
                  <Link href={`/users/${user.id}`} className="font-medium hover:underline">
                    {user.fullName ?? "No name yet"}
                  </Link>
                  <p className="text-xs text-muted-foreground">{user.email}</p>
                </div>
              </div>
            </TableCell>
            <TableCell>{[user.area, user.city].filter(Boolean).join(", ") || "Not set"}</TableCell>
            <TableCell className="text-right tabular-nums">{user.petCount}</TableCell>
            <TableCell>{formatDay(user.createdAt)}</TableCell>
            <TableCell>
              <StatusBadge status={user.status} />
            </TableCell>
          </TableRow>
        )}
      />
    </div>
  );
}
