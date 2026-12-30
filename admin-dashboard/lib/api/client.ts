import createClient from "openapi-fetch";
import type { components, paths } from "./schema";

export type Admin = components["schemas"]["Admin"];
export type SystemStatus = components["schemas"]["SystemStatus"];

/** Typed from the backend's OpenAPI file. Refresh it with `npm run api:types`. */
export const api = createClient<paths>({
  baseUrl: process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:4000",
  credentials: "include",
});

/** `code` comes from the API and is what the UI switches on. Status 0 means no answer. */
export class ApiError extends Error {
  constructor(
    public status: number,
    public code: string,
  ) {
    super(code);
  }
}

type Result<T> = { data?: { data: T }; error?: unknown; response: Response };

export async function unwrap<T>(call: Promise<Result<T>>): Promise<T> {
  let result: Result<T>;
  try {
    result = await call;
  } catch {
    throw new ApiError(0, "NETWORK");
  }
  if (result.data) return result.data.data;
  const body = result.error as { error?: { code?: string } } | undefined;
  throw new ApiError(result.response.status, body?.error?.code ?? "UNKNOWN");
}

export function errorMessage(error: unknown): string {
  const code = error instanceof ApiError ? error.code : "UNKNOWN";
  switch (code) {
    case "NETWORK":
      return "Cannot reach the server. Check that the API is running.";
    case "INVALID_CREDENTIALS":
      return "Email or password is wrong.";
    case "RATE_LIMITED":
      return "Too many attempts. Wait a few minutes and try again.";
    case "VALIDATION_ERROR":
      return "Check the fields and try again.";
    default:
      return "Something went wrong. Please try again.";
  }
}
