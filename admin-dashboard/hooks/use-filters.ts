"use client";

import { usePathname, useRouter, useSearchParams } from "next/navigation";

/** Filters and page number live in the address, so back and reload keep them. */
export function useFilters<Key extends string>(...keys: Key[]) {
  const router = useRouter();
  const pathname = usePathname();
  const params = useSearchParams();
  const values = Object.fromEntries(keys.map((key) => [key, params.get(key) ?? ""])) as Record<
    Key,
    string
  >;
  const page = Math.max(1, Math.floor(Number(params.get("page"))) || 1);

  /** A changed filter starts at page 1. */
  function set(next: Partial<Record<Key, string>> & { page?: number }) {
    const query = new URLSearchParams();
    for (const key of keys) {
      const value = next[key] ?? values[key];
      if (value) query.set(key, value);
    }
    if (next.page && next.page > 1) query.set("page", String(next.page));
    router.push(query.size ? `${pathname}?${query}` : pathname);
  }
  return { values, page, set };
}

/** The value when it is one of the keys of `names`; anything else in the address is ignored. */
export const oneOf = <T extends string>(names: Record<T, string>, value: string) =>
  value in names ? (value as T) : undefined;
