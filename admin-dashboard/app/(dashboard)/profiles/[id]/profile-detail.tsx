"use client";

import { useQuery, useQueryClient } from "@tanstack/react-query";
import Link from "next/link";
import { BackLink, Fact, Facts, Section } from "@/components/detail-parts";
import { ErrorState } from "@/components/error-state";
import { TableSkeleton } from "@/components/paged-table";
import { ReasonDialog } from "@/components/reason-dialog";
import { Badge } from "@/components/ui/badge";
import { formatTime, Picture } from "@/components/user-parts";
import { api, unwrap } from "@/lib/api/client";
import { sessionQuery } from "@/lib/api/session";
import {
  actionName,
  categoryNames,
  reasonNames,
  reportStatusNames,
  speciesNames,
} from "@/lib/names";

export function ProfileDetailView({ id }: { id: string }) {
  const session = useQuery(sessionQuery);
  const queryClient = useQueryClient();
  const query = useQuery({
    queryKey: ["profile", id],
    queryFn: () => unwrap(api.GET("/api/v1/admin/profiles/{id}", { params: { path: { id } } })),
  });

  async function act(action: "hide" | "restore", { reason }: { reason: string }) {
    const profile = await unwrap(
      api.POST(`/api/v1/admin/profiles/{id}/${action}`, {
        params: { path: { id } },
        body: { reason },
      }),
    );
    queryClient.setQueryData(["profile", id], profile);
    await queryClient.invalidateQueries({ queryKey: ["profiles"] });
  }

  if (query.isError) return <ErrorState error={query.error} onRetry={() => query.refetch()} />;
  if (!query.data) return <TableSkeleton />;
  const profile = query.data;
  const canModerate = session.data?.role === "SUPER_ADMIN" || session.data?.role === "MODERATOR";

  return (
    <div className="flex flex-col gap-6">
      <BackLink href="/profiles" label="Profiles & pages" />
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div className="flex items-center gap-3">
          <Picture url={profile.avatarUrl} name={profile.name} size="lg" />
          <div>
            <h1 className="text-xl font-semibold">{profile.name}</h1>
            <p className="text-sm text-muted-foreground">@{profile.handle}</p>
          </div>
          <Badge variant={profile.hidden ? "destructive" : "secondary"}>
            {profile.hidden ? "Hidden" : "Visible"}
          </Badge>
        </div>
        {canModerate &&
          (profile.hidden ? (
            <ReasonDialog
              button="Show again"
              title="Show this profile again"
              description="Everyone can find it, and it can act again."
              onSubmit={(input) => act("restore", input)}
            />
          ) : (
            <ReasonDialog
              button="Hide"
              title="Hide this profile"
              description="Only the owner still sees it, and it cannot follow, post or write."
              variant="destructive"
              onSubmit={(input) => act("hide", input)}
            />
          ))}
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <Section title="Profile">
          <Facts>
            <Fact label="Owner">
              <Link href={`/users/${profile.owner.id}`} className="hover:underline">
                {profile.owner.fullName ?? profile.owner.email}
              </Link>
            </Fact>
            <Fact label="Type">
              {profile.pageCategory
                ? `Page, ${categoryNames[profile.pageCategory].toLowerCase()}`
                : [profile.species && speciesNames[profile.species], profile.breed]
                    .filter(Boolean)
                    .join(", ")}
            </Fact>
            <Fact label="Bio">{profile.bio ?? "None"}</Fact>
            {profile.traits.length > 0 && <Fact label="Traits">{profile.traits.join(", ")}</Fact>}
            <Fact label="Privacy">{profile.isPrivate ? "Private" : "Public"}</Fact>
            <Fact label="Ties">
              {profile.followerCount} followers, {profile.followingCount} following,{" "}
              {profile.friendCount} friends
            </Fact>
            <Fact label="Created">{formatTime(profile.createdAt)}</Fact>
          </Facts>
        </Section>
        <Section
          title={`Reports (${profile.reports.length})`}
          empty={!profile.reports.length && "Nobody has reported this profile."}
        >
          <ul className="divide-y text-sm">
            {profile.reports.map((r) => (
              <li key={r.id} className="py-3">
                <Link href={`/reports/${r.id}`} className="font-medium hover:underline">
                  {reasonNames[r.reason]}
                </Link>
                {r.details && <p className="break-words">{r.details}</p>}
                <p className="text-xs text-muted-foreground">
                  {reportStatusNames[r.status]}, {formatTime(r.createdAt)}
                </p>
              </li>
            ))}
          </ul>
        </Section>
        <Section
          title="Moderation history"
          empty={!profile.history.length && "Nothing has happened yet."}
        >
          <ul className="divide-y text-sm">
            {profile.history.map((h) => (
              <li key={h.id} className="py-3">
                <p className="font-medium">{actionName(h.action)}</p>
                <p className="break-words">{h.reason}</p>
                <p className="text-xs text-muted-foreground">
                  {h.adminName}, {formatTime(h.createdAt)}
                </p>
              </li>
            ))}
          </ul>
        </Section>
      </div>
    </div>
  );
}
