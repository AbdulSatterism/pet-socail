import createClient from "openapi-fetch";
import type { components, paths } from "./schema";

export type Admin = components["schemas"]["Admin"];
export type SystemStatus = components["schemas"]["SystemStatus"];

type Json<T> = T extends { content: { "application/json": infer Body } } ? Body : never;
export type UserList = Json<paths["/api/v1/admin/users"]["get"]["responses"][200]>;
export type UserDetail = Json<paths["/api/v1/admin/users/{id}"]["get"]["responses"][200]>["data"];
export type UserStatus = UserDetail["status"];
export type ProfileDetail = Json<
  paths["/api/v1/admin/profiles/{id}"]["get"]["responses"][200]
>["data"];
export type ReportDetail = Json<
  paths["/api/v1/admin/reports/{id}"]["get"]["responses"][200]
>["data"];
export type ContentDetail = Json<
  paths["/api/v1/admin/content/{type}/{id}"]["get"]["responses"][200]
>["data"];
export type ReportStatus = ReportDetail["status"];
export type ReportReason = ReportDetail["reason"];
export type Decision =
  paths["/api/v1/admin/reports/{id}/resolve"]["post"]["requestBody"]["content"]["application/json"]["decision"];

const API_URL = process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:4000";

/** Typed from the backend's OpenAPI file. Refresh it with `npm run api:types`. */
export const api = createClient<paths>({
  baseUrl: API_URL,
  credentials: "include",
});

/** Pictures may have an address without a host, which belongs to the API. */
export const fileSrc = (url: string | null) => (url ? new URL(url, API_URL).href : undefined);

/** `code` comes from the API and is what the UI switches on. Status 0 means no answer. */
export class ApiError extends Error {
  constructor(
    public status: number,
    public code: string,
  ) {
    super(code);
  }
}

type Result<Body> = { data?: Body; error?: unknown; response: Response };

/** The whole body, for lists that also carry `meta`. */
export async function unwrapBody<Body>(call: Promise<Result<Body>>): Promise<Body> {
  let result: Result<Body>;
  try {
    result = await call;
  } catch {
    throw new ApiError(0, "NETWORK");
  }
  if (result.data) return result.data;
  const body = result.error as { error?: { code?: string } } | undefined;
  throw new ApiError(result.response.status, body?.error?.code ?? "UNKNOWN");
}

export async function unwrap<T>(call: Promise<Result<{ data: T }>>): Promise<T> {
  return (await unwrapBody(call)).data;
}

export function errorMessage(error: unknown): string {
  const code = error instanceof ApiError ? error.code : "UNKNOWN";
  switch (code) {
    case "NETWORK":
      return "Cannot reach the server. Check that the API is running.";
    case "INVALID_CREDENTIALS":
      return "Email or password is wrong.";
    case "CODE_INVALID":
      return "This code is not right. Wait for a new code in the app and try again.";
    case "STEP_EXPIRED":
      return "This login took too long. Start again.";
    case "WRONG_STATUS":
      return "This has changed meanwhile, or the user's status does not allow it. Reload the page.";
    case "TARGET_GONE":
      return "The reported thing was deleted. You can only dismiss this report.";
    case "FORBIDDEN":
      return "Your role cannot do this.";
    case "NOT_FOUND":
      return "Not found.";
    case "RATE_LIMITED":
      return "Too many attempts. Wait a few minutes and try again.";
    case "VALIDATION_ERROR":
      return "Check the fields and try again.";
    default:
      return "Something went wrong. Please try again.";
  }
}
