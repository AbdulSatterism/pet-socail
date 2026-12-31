"use client";

import { useQuery, useQueryClient } from "@tanstack/react-query";
import Link from "next/link";
import {
  BackLink,
  Fact,
  Facts,
  HistorySection,
  ReportsSection,
  Section,
} from "@/components/detail-parts";
import { ErrorState } from "@/components/error-state";
import { TableSkeleton } from "@/components/paged-table";
import { ReasonDialog } from "@/components/reason-dialog";
import { Badge } from "@/components/ui/badge";
import { formatTime, Pictures, StatusBadge } from "@/components/user-parts";
import { oneOf } from "@/hooks/use-filters";
import { api, unwrap, type ContentDetail } from "@/lib/api/client";
import { sessionQuery } from "@/lib/api/session";
import { contentNames, contentStatusNames, visibilityNames } from "@/lib/names";

export function ContentDetailView(props: { type: string; id: string }) {
  const type = oneOf(contentNames, props.type);
  if (!type) return <p className="text-sm text-muted-foreground">Not found.</p>;
  return <Detail type={type} id={props.id} />;
}

function Detail({ type, id }: { type: ContentDetail["type"]; id: string }) {
  const session = useQuery(sessionQuery);
  const queryClient = useQueryClient();
  const path = { type, id };
  const query = useQuery({
    queryKey: ["content-item", type, id],
    queryFn: () => unwrap(api.GET("/api/v1/admin/content/{type}/{id}", { params: { path } })),
  });

  async function act(action: "hide" | "restore", { reason }: { reason: string }) {
    const item = await unwrap(
      api.POST(`/api/v1/admin/content/{type}/{id}/${action}`, {
        params: { path },
        body: { reason },
      }),
    );
    queryClient.setQueryData(["content-item", type, id], item);
    await queryClient.invalidateQueries({ queryKey: ["content"] });
  }

  if (query.isError) return <ErrorState error={query.error} onRetry={() => query.refetch()} />;
  if (!query.data) return <TableSkeleton />;
  const item = query.data;
  const { preview } = item;
  const name = contentNames[type].toLowerCase();
  const canModerate = session.data?.role === "SUPER_ADMIN" || session.data?.role === "MODERATOR";

  return (
    <div className="flex flex-col gap-6">
      <BackLink href={`/content?type=${type}`} label="Content" />
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div className="flex items-center gap-3">
          <h1 className="text-xl font-semibold">
            {contentNames[type]} by {preview.name}
          </h1>
          <Badge variant={item.status === "ACTIVE" ? "secondary" : "destructive"}>
            {contentStatusNames[item.status]}
          </Badge>
        </div>
        {canModerate && item.status === "HIDDEN" && (
          <ReasonDialog
            button="Show again"
            title={`Show this ${name} again`}
            description="It comes back to every list."
            onSubmit={(input) => act("restore", input)}
          />
        )}
        {canModerate && item.status === "ACTIVE" && (
          <ReasonDialog
            button="Hide"
            title={`Hide this ${name}`}
            description="It disappears from every list, for the author too."
            variant="destructive"
            onSubmit={(input) => act("hide", input)}
          />
        )}
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <Section title={contentNames[type]}>
          <div className="flex flex-col gap-4 text-sm">
            <p className="break-words whitespace-pre-wrap">{preview.text ?? "No text."}</p>
            <Pictures pictures={preview.pictures} />
            {item.postId && (
              <Link href={`/content/POST/${item.postId}`} className="w-fit hover:underline">
                Open the post
              </Link>
            )}
          </div>
        </Section>
        <Section title="Facts">
          <Facts>
            <Fact label="Author">
              <Link href={`/profiles/${preview.profileId}`} className="hover:underline">
                {preview.name} (@{preview.handle})
              </Link>
            </Fact>
            <Fact label="Owner">
              <span className="flex items-center gap-2">
                <Link href={`/users/${preview.owner.id}`} className="hover:underline">
                  {preview.owner.fullName ?? preview.owner.email}
                </Link>
                <StatusBadge status={preview.owner.status} />
              </span>
            </Fact>
            <Fact label="Published">{formatTime(item.createdAt)}</Fact>
            {item.expiresAt && <Fact label="Ends">{formatTime(item.expiresAt)}</Fact>}
            {item.visibility && <Fact label="Audience">{visibilityNames[item.visibility]}</Fact>}
            {item.pawCount !== null && <Fact label="Paws">{item.pawCount}</Fact>}
            {item.commentCount !== null && <Fact label="Comments">{item.commentCount}</Fact>}
          </Facts>
        </Section>
        <ReportsSection reports={item.reports} />
        <HistorySection history={item.history} />
      </div>
    </div>
  );
}
