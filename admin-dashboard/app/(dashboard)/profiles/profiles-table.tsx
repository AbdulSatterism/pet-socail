"use client";

import { keepPreviousData, useQuery } from "@tanstack/react-query";
import Link from "next/link";
import { FilterSelect, SearchBox } from "@/components/filter-controls";
import { PagedTable } from "@/components/paged-table";
import { Badge } from "@/components/ui/badge";
import { TableCell, TableRow } from "@/components/ui/table";
import { formatDay, Picture } from "@/components/user-parts";
import { oneOf, useFilters } from "@/hooks/use-filters";
import { api, unwrapBody } from "@/lib/api/client";
import { categoryNames, speciesNames } from "@/lib/names";

const kinds = { PET: "Pets", PAGE: "Pages" };
const states = { VISIBLE: "Visible", HIDDEN: "Hidden", VERIFIED: "Verified", PREMIUM: "Premium" };

export function ProfilesTable() {
  const { values, page, set } = useFilters("q", "kind", "species", "state");
  const query = {
    q: values.q || undefined,
    kind: oneOf(kinds, values.kind),
    species: oneOf(speciesNames, values.species),
    state: oneOf(states, values.state),
    page,
    pageSize: 20,
  };
  const profiles = useQuery({
    queryKey: ["profiles", query],
    queryFn: () => unwrapBody(api.GET("/api/v1/admin/profiles", { params: { query } })),
    placeholderData: keepPreviousData,
  });

  return (
    <div className="flex flex-col gap-4">
      <div className="flex flex-wrap items-center gap-2">
        <SearchBox
          value={values.q}
          label="Search profiles"
          placeholder="Name, @handle or owner"
          onSearch={(text) => set({ q: text })}
        />
        <FilterSelect
          label="Kind"
          all="Pets and pages"
          value={query.kind ?? ""}
          options={kinds}
          onChange={(value) => set({ kind: value })}
        />
        <FilterSelect
          label="Species"
          all="All species"
          value={query.species ?? ""}
          options={speciesNames}
          onChange={(value) => set({ species: value })}
        />
        <FilterSelect
          label="State"
          all="All states"
          value={query.state ?? ""}
          options={states}
          onChange={(value) => set({ state: value })}
        />
      </div>
      <PagedTable
        query={profiles}
        columns={["Profile", "Type", "Owner", { label: "Followers", right: true }, "Created", "State"]}
        noun="profiles"
        empty="No profiles found."
        onPage={(next) => set({ page: next })}
        row={(p) => (
          <TableRow key={p.id}>
            <TableCell>
              <div className="flex items-center gap-3">
                <Picture url={p.avatarUrl} name={p.name} />
                <div>
                  <Link href={`/profiles/${p.id}`} className="font-medium hover:underline">
                    {p.name}
                  </Link>
                  <p className="text-xs text-muted-foreground">@{p.handle}</p>
                </div>
              </div>
            </TableCell>
            <TableCell>
              {p.pageCategory
                ? `Page, ${categoryNames[p.pageCategory].toLowerCase()}`
                : p.species && speciesNames[p.species]}
            </TableCell>
            <TableCell>
              <Link href={`/users/${p.owner.id}`} className="hover:underline">
                {p.owner.fullName ?? p.owner.email}
              </Link>
            </TableCell>
            <TableCell className="text-right tabular-nums">{p.followerCount}</TableCell>
            <TableCell>{formatDay(p.createdAt)}</TableCell>
            <TableCell>
              <div className="flex gap-1">
                <Badge variant={p.hidden ? "destructive" : "secondary"}>
                  {p.hidden ? "Hidden" : "Visible"}
                </Badge>
                {p.verified && <Badge variant="outline">Verified</Badge>}
                {p.premium && <Badge variant="outline">Premium</Badge>}
              </div>
            </TableCell>
          </TableRow>
        )}
      />
    </div>
  );
}
