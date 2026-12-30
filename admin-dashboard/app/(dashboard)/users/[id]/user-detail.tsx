"use client";

import { useQuery } from "@tanstack/react-query";
import { ArrowLeft } from "lucide-react";
import Link from "next/link";
import type { ReactNode } from "react";
import { ErrorState } from "@/components/error-state";
import { Badge } from "@/components/ui/badge";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { formatDay, formatTime, Picture, StatusBadge } from "@/components/user-parts";
import { api, unwrap, type UserDetail } from "@/lib/api/client";
import { sessionQuery } from "@/lib/api/session";
import { UsersTableSkeleton } from "../users-table";
import { StatusDialog } from "./status-dialog";

const actionNames: Record<string, string> = { SUSPEND: "Suspended", RESTORE: "Restored" };
const speciesNames: Record<NonNullable<UserDetail["pets"][number]["species"]>, string> = {
  CAT: "Cat",
  DOG: "Dog",
  BIRD: "Bird",
  RABBIT: "Rabbit",
  OTHER: "Other",
};

export function UserDetailView({ id }: { id: string }) {
  const session = useQuery(sessionQuery);
  const query = useQuery({
    queryKey: ["user", id],
    queryFn: () => unwrap(api.GET("/api/v1/admin/users/{id}", { params: { path: { id } } })),
  });

  if (query.isError) return <ErrorState error={query.error} onRetry={() => query.refetch()} />;
  if (!query.data) return <UsersTableSkeleton />;

  const user = query.data;
  // The API checks the role too; this only hides a button that would be refused.
  const canModerate = session.data?.role === "SUPER_ADMIN" || session.data?.role === "MODERATOR";

  return (
    <div className="flex flex-col gap-6">
      <Link
        href="/users"
        className="flex w-fit items-center gap-1 text-sm text-muted-foreground hover:underline"
      >
        <ArrowLeft className="size-4" aria-hidden /> Users
      </Link>

      <div className="flex flex-wrap items-center justify-between gap-4">
        <div className="flex items-center gap-3">
          <Picture url={user.avatarUrl} name={user.fullName ?? user.email} size="lg" />
          <div>
            <h1 className="text-xl font-semibold">{user.fullName ?? "No name yet"}</h1>
            <p className="text-sm text-muted-foreground">{user.email}</p>
          </div>
          <StatusBadge status={user.status} />
        </div>
        {canModerate && user.status === "ACTIVE" && <StatusDialog id={id} action="suspend" />}
        {canModerate && user.status === "SUSPENDED" && <StatusDialog id={id} action="restore" />}
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <Section title="Account">
          <dl className="grid grid-cols-[auto_1fr] gap-x-6 gap-y-2 text-sm">
            <Fact label="Joined">{formatTime(user.createdAt)}</Fact>
            <Fact label="Place">
              {[user.area, user.city].filter(Boolean).join(", ") || "Not set"}
            </Fact>
            <Fact label="Email">{user.emailVerified ? "Verified" : "Not verified"}</Fact>
            <Fact label="Logs in with">
              {user.loginMethods.map((m) => (m === "GOOGLE" ? "Google" : "Password")).join(", ")}
            </Fact>
            {user.status === "SUSPENDED" && (
              <Fact label="Suspended until">
                {user.suspendedUntil ? formatTime(user.suspendedUntil) : "An admin restores it"}
              </Fact>
            )}
            <Fact label="Bio">{user.bio ?? "None"}</Fact>
          </dl>
        </Section>

        <Section title={`Pets (${user.pets.length})`} empty={!user.pets.length && "No pets yet."}>
          <ul className="divide-y">
            {user.pets.map((pet) => (
              <li key={pet.id} className="flex items-center gap-3 py-3">
                <Picture url={pet.avatarUrl} name={pet.name} />
                <div className="text-sm">
                  <p className="font-medium">
                    {pet.name} <span className="text-muted-foreground">@{pet.handle}</span>
                  </p>
                  <p className="text-xs text-muted-foreground">
                    {[pet.species && speciesNames[pet.species], pet.breed].filter(Boolean).join(", ")}
                  </p>
                </div>
                {pet.isPrimary && (
                  <Badge variant="outline" className="ml-auto">
                    Primary
                  </Badge>
                )}
              </li>
            ))}
          </ul>
        </Section>

        <Section
          title={`Logged-in phones (${user.sessions.length})`}
          empty={!user.sessions.length && "Not logged in anywhere."}
        >
          <ul className="divide-y text-sm">
            {user.sessions.map((s) => (
              <li key={s.id} className="py-3">
                <p className="break-words">{s.userAgent ?? "Unknown app"}</p>
                <p className="text-xs text-muted-foreground">
                  {s.ip ?? "Unknown address"}, last login refresh {formatTime(s.lastUsedAt)}
                </p>
              </li>
            ))}
          </ul>
        </Section>

        <Section
          title="Moderation history"
          empty={!user.sanctions.length && "Nothing has happened yet."}
        >
          <ul className="divide-y text-sm">
            {user.sanctions.map((s) => (
              <li key={s.id} className="py-3">
                <p className="font-medium">
                  {actionNames[s.action] ?? s.action}
                  {s.until && ` until ${formatDay(s.until)}`}
                </p>
                <p className="break-words">{s.reason}</p>
                <p className="text-xs text-muted-foreground">
                  {s.adminName}, {formatTime(s.createdAt)}
                </p>
              </li>
            ))}
          </ul>
        </Section>
      </div>
    </div>
  );
}

function Section(props: { title: string; empty?: string | false; children: ReactNode }) {
  return (
    <Card>
      <CardHeader>
        <CardTitle>
          <h2>{props.title}</h2>
        </CardTitle>
      </CardHeader>
      <CardContent>
        {props.empty ? (
          <p className="text-sm text-muted-foreground">{props.empty}</p>
        ) : (
          props.children
        )}
      </CardContent>
    </Card>
  );
}

function Fact({ label, children }: { label: string; children: ReactNode }) {
  return (
    <>
      <dt className="text-muted-foreground">{label}</dt>
      <dd className="break-words">{children}</dd>
    </>
  );
}
