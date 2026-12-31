"use client";

import { keepPreviousData, useQuery } from "@tanstack/react-query";
import Link from "next/link";
import { FilterSelect, SearchBox } from "@/components/filter-controls";
import { PagedTable } from "@/components/paged-table";
import { TableCell, TableRow } from "@/components/ui/table";
import { formatTime, Picture } from "@/components/user-parts";
import { oneOf, useFilters } from "@/hooks/use-filters";
import { api, fileSrc, unwrapBody } from "@/lib/api/client";
import { contentNames } from "@/lib/names";

const types = { POST: "Posts", REEL: "Reels", COMMENT: "Comments", STORY: "Stories" };
const statuses = { ACTIVE: "Visible", HIDDEN: "Hidden", DELETED: "Deleted" };

export function ContentTable() {
  const { values, page, set } = useFilters("type", "status", "q");
  const query = {
    type: oneOf(types, values.type) ?? ("POST" as const),
    status: oneOf(statuses, values.status) ?? ("ACTIVE" as const),
    q: values.q || undefined,
    page,
    pageSize: 20,
  };
  const content = useQuery({
    queryKey: ["content", query],
    queryFn: () => unwrapBody(api.GET("/api/v1/admin/content", { params: { query } })),
    placeholderData: keepPreviousData,
  });

  return (
    <div className="flex flex-col gap-4">
      <div className="flex flex-wrap items-center gap-2">
        <FilterSelect
          label="Type"
          value={query.type}
          options={types}
          onChange={(value) => set({ type: value })}
        />
        <FilterSelect
          label="Status"
          value={query.status}
          options={statuses}
          onChange={(value) => set({ status: value })}
        />
        <SearchBox
          value={values.q}
          label="Search content"
          placeholder="Text, author or @handle"
          onSearch={(text) => set({ q: text })}
        />
      </div>
      <PagedTable
        query={content}
        columns={["Content", "Author", "Published"]}
        noun={types[query.type].toLowerCase()}
        empty="Nothing found."
        onPage={(next) => set({ page: next })}
        row={({ id, type, preview, createdAt }) => {
          const picture = preview.pictures[0];
          return (
            <TableRow key={id}>
              <TableCell>
                <Link href={`/content/${type}/${id}`} className="flex items-center gap-3">
                  {picture && (
                    // The API has made small copies already.
                    // eslint-disable-next-line @next/next/no-img-element
                    <img
                      src={fileSrc(picture.thumbUrl)}
                      alt=""
                      className="size-12 rounded-md border object-cover"
                    />
                  )}
                  <span className="max-w-md truncate font-medium hover:underline">
                    {preview.text ?? `${contentNames[type]} without text`}
                  </span>
                </Link>
              </TableCell>
              <TableCell>
                <Link
                  href={`/profiles/${preview.profileId}`}
                  className="flex items-center gap-2 hover:underline"
                >
                  <Picture url={preview.avatarUrl} name={preview.name} />
                  {preview.name}
                </Link>
              </TableCell>
              <TableCell>{formatTime(createdAt)}</TableCell>
            </TableRow>
          );
        }}
      />
    </div>
  );
}
