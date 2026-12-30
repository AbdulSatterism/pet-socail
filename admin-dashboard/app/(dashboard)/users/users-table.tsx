"use client";

import { keepPreviousData, useQuery } from "@tanstack/react-query";
import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import type { FormEvent } from "react";
import { ErrorState } from "@/components/error-state";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { NativeSelect, NativeSelectOption } from "@/components/ui/native-select";
import { Skeleton } from "@/components/ui/skeleton";
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/components/ui/table";
import { formatDay, Picture, StatusBadge, statusNames } from "@/components/user-parts";
import { api, unwrapBody, type UserStatus } from "@/lib/api/client";

const isStatus = (value: string | null): value is UserStatus =>
  value !== null && value in statusNames;

/** Search, filter and page live in the address, so back and reload keep them. */
export function UsersTable() {
  const router = useRouter();
  const params = useSearchParams();
  const q = params.get("q") ?? "";
  const statusParam = params.get("status");
  const status = isStatus(statusParam) ? statusParam : undefined;
  const page = Math.max(1, Math.floor(Number(params.get("page"))) || 1);

  const users = useQuery({
    queryKey: ["users", { q, status, page }],
    queryFn: () =>
      unwrapBody(
        api.GET("/api/v1/admin/users", {
          params: { query: { q: q || undefined, status, page, pageSize: 20 } },
        }),
      ),
    placeholderData: keepPreviousData,
  });

  function go(next: { q?: string; status?: string; page?: number }) {
    const values = { q, status: status ?? "", page: 1, ...next };
    const query = new URLSearchParams();
    if (values.q) query.set("q", values.q);
    if (values.status) query.set("status", values.status);
    if (values.page > 1) query.set("page", String(values.page));
    router.push(query.size ? `/users?${query}` : "/users");
  }

  function search(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    go({ q: String(new FormData(event.currentTarget).get("q")).trim() });
  }

  const pages = users.data ? Math.max(1, Math.ceil(users.data.meta.total / 20)) : 1;

  return (
    <div className="flex flex-col gap-4">
      <div className="flex flex-wrap items-center gap-2">
        <form role="search" onSubmit={search} className="flex w-full max-w-sm gap-2">
          <Input
            key={q}
            name="q"
            type="search"
            defaultValue={q}
            maxLength={100}
            aria-label="Search users"
            placeholder="Email, name, pet or @handle"
          />
          <Button type="submit" variant="outline">
            Search
          </Button>
        </form>
        <NativeSelect
          aria-label="Status"
          value={status ?? ""}
          onChange={(event) => go({ status: event.target.value })}
        >
          <NativeSelectOption value="">All statuses</NativeSelectOption>
          {Object.entries(statusNames).map(([value, name]) => (
            <NativeSelectOption key={value} value={value}>
              {name}
            </NativeSelectOption>
          ))}
        </NativeSelect>
      </div>

      {users.isError ? (
        <ErrorState error={users.error} onRetry={() => users.refetch()} />
      ) : !users.data ? (
        <UsersTableSkeleton />
      ) : users.data.data.length === 0 ? (
        <p className="rounded-lg border bg-card py-12 text-center text-sm text-muted-foreground">
          No users found.
        </p>
      ) : (
        <div className="rounded-lg border bg-card" aria-busy={users.isPlaceholderData}>
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>User</TableHead>
                <TableHead>Place</TableHead>
                <TableHead className="text-right">Pets</TableHead>
                <TableHead>Joined</TableHead>
                <TableHead>Status</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {users.data.data.map((user) => (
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
              ))}
            </TableBody>
          </Table>
        </div>
      )}

      {users.data && (
        <nav aria-label="Pages" className="flex items-center justify-between text-sm">
          <p className="text-muted-foreground">
            {users.data.meta.total} users, page {page} of {pages}
          </p>
          <div className="flex gap-2">
            <Button variant="outline" disabled={page <= 1} onClick={() => go({ page: page - 1 })}>
              Previous
            </Button>
            <Button variant="outline" disabled={page >= pages} onClick={() => go({ page: page + 1 })}>
              Next
            </Button>
          </div>
        </nav>
      )}
    </div>
  );
}

export function UsersTableSkeleton() {
  return (
    <div role="status" aria-label="Loading" className="flex flex-col gap-2">
      {Array.from({ length: 6 }, (_, i) => (
        <Skeleton key={i} className="h-12 w-full" />
      ))}
    </div>
  );
}
