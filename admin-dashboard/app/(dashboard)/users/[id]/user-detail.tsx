"use client";

import { useQuery, useQueryClient } from "@tanstack/react-query";
import Link from "next/link";
import { BackLink, Fact, Facts, Section } from "@/components/detail-parts";
import { ErrorState } from "@/components/error-state";
import { TableSkeleton } from "@/components/paged-table";
import { ReasonDialog } from "@/components/reason-dialog";
import { Badge } from "@/components/ui/badge";
import { formatDay, formatTime, Picture, StatusBadge } from "@/components/user-parts";
import { api, unwrap, type UserStatus } from "@/lib/api/client";
import { sessionQuery } from "@/lib/api/session";
import { actionName, speciesNames } from "@/lib/names";

type Action = "warn" | "suspend" | "ban" | "restore";
/** The API has the same rules; this only leaves out buttons that it would refuse. */
const actions: (Omit<Parameters<typeof ReasonDialog>[0], "onSubmit"> & {
  name: Action;
  from: UserStatus[];
})[] = [
  {
    name: "warn",
    from: ["ACTIVE", "SUSPENDED"],
    button: "Warn",
    title: "Warn this user",
    description: "They get this message by email. Nothing else changes.",
    variant: "outline",
    sentToUser: true,
  },
  {
    name: "suspend",
    from: ["ACTIVE"],
    button: "Suspend",
    title: "Suspend this user",
    description: "They are logged out on every phone, cannot log in, and nobody sees their pets.",
    variant: "destructive",
    askDays: true,
  },
  {
    name: "ban",
    from: ["ACTIVE", "SUSPENDED", "PENDING_DELETION"],
    button: "Ban",
    title: "Ban this user",
    description: "The account is closed until an admin restores it.",
    variant: "destructive",
  },
  {
    name: "restore",
    from: ["SUSPENDED", "BANNED"],
    button: "Restore",
    title: "Restore this user",
    description: "They can log in again.",
  },
];

export function UserDetailView({ id }: { id: string }) {
  const session = useQuery(sessionQuery);
  const queryClient = useQueryClient();
  const query = useQuery({
    queryKey: ["user", id],
    queryFn: () => unwrap(api.GET("/api/v1/admin/users/{id}", { params: { path: { id } } })),
  });

  async function act(action: Action, body: { reason: string; days?: number }) {
    const user = await unwrap(
      api.POST(`/api/v1/admin/users/{id}/${action}`, { params: { path: { id } }, body }),
    );
    queryClient.setQueryData(["user", id], user);
    await queryClient.invalidateQueries({ queryKey: ["users"] });
  }

  if (query.isError) return <ErrorState error={query.error} onRetry={() => query.refetch()} />;
  if (!query.data) return <TableSkeleton />;

  const user = query.data;
  // The API checks the role too; this only hides a button that would be refused.
  const canModerate = session.data?.role === "SUPER_ADMIN" || session.data?.role === "MODERATOR";

  return (
    <div className="flex flex-col gap-6">
      <BackLink href="/users" label="Users" />

      <div className="flex flex-wrap items-center justify-between gap-4">
        <div className="flex items-center gap-3">
          <Picture url={user.avatarUrl} name={user.fullName ?? user.email} size="lg" />
          <div>
            <h1 className="text-xl font-semibold">{user.fullName ?? "No name yet"}</h1>
            <p className="text-sm text-muted-foreground">{user.email}</p>
          </div>
          <StatusBadge status={user.status} />
        </div>
        {canModerate && (
          <div className="flex flex-wrap gap-2">
            {actions.flatMap(({ name, from, ...dialog }) =>
              from.includes(user.status)
                ? [<ReasonDialog key={name} {...dialog} onSubmit={(body) => act(name, body)} />]
                : [],
            )}
          </div>
        )}
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <Section title="Account">
          <Facts>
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
          </Facts>
        </Section>

        <Section title={`Pets and pages (${user.pets.length})`} empty={!user.pets.length && "No pets yet."}>
          <ul className="divide-y">
            {user.pets.map((pet) => (
              <li key={pet.id} className="flex items-center gap-3 py-3">
                <Picture url={pet.avatarUrl} name={pet.name} />
                <div className="text-sm">
                  <p className="font-medium">
                    <Link href={`/profiles/${pet.id}`} className="hover:underline">
                      {pet.name}
                    </Link>{" "}
                    <span className="text-muted-foreground">@{pet.handle}</span>
                  </p>
                  <p className="text-xs text-muted-foreground">
                    {[pet.species ? speciesNames[pet.species] : "Page", pet.breed].filter(Boolean).join(", ")}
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
                  {actionName(s.action)}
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
