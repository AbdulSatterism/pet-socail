import { queryOptions } from "@tanstack/react-query";
import { api, ApiError, unwrap } from "./client";

/** The signed-in admin, or null when there is no session. */
export const sessionQuery = queryOptions({
  queryKey: ["session"],
  queryFn: async () => {
    try {
      return await unwrap(api.GET("/api/v1/admin/auth/me"));
    } catch (error) {
      if (error instanceof ApiError && error.status === 401) return null;
      throw error;
    }
  },
  staleTime: 60_000,
});
