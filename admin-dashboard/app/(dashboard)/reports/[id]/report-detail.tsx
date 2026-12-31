"use client";

import { useQuery, useQueryClient } from "@tanstack/react-query";
import Link from "next/link";
import { BackLink, Fact, Facts, Section } from "@/components/detail-parts";
import { ErrorState } from "@/components/error-state";
import { TableSkeleton } from "@/components/paged-table";
import { ReasonDialog } from "@/components/reason-dialog";
import { Badge } from "@/components/ui/badge";
import { formatTime, Picture, Pictures, StatusBadge } from "@/components/user-parts";
import { api, unwrap, type Decision, type ReportDetail } from "@/lib/api/client";
import { sessionQuery } from "@/lib/api/session";
import { contentNames, reasonNames, reportStatusNames } from "@/lib/names";
import { SeverityBadge } from "../severity-badge";

type Choice = Omit<Parameters<typeof ReasonDialog>[0], "onSubmit"> & { decision: Decision };

const targetNames: Record<string, string> = {
  ...contentNames,
  PROFILE: "Profile",
  MESSAGE: "Message",
};

/** Decisions that make sense now. The API checks them again. */
function choicesFor({ preview, target }: ReportDetail): Choice[] {
  const thing = targetNames[target].toLowerCase();
  const choices: Choice[] = [
    {
      decision: "DISMISS",
      button: "Dismiss",
      title: "Dismiss this report",
      description: `Nothing happens to the ${thing}.`,
      variant: "outline",
    },
  ];
  if (!preview) return choices;
  const { status } = preview.owner;
  if (status === "ACTIVE" || status === "SUSPENDED") {
    choices.push({
      decision: "WARN",
      button: "Warn",
      title: "Warn the owner",
      description: "They get this message by email.",
      variant: "outline",
      sentToUser: true,
    });
  }
  if (!preview.hidden) {
    choices.push({
      decision: "HIDE",
      button: `Hide ${thing}`,
      title: `Hide this ${thing}`,
      description:
        target === "PROFILE"
          ? "Only the owner still sees it. Their other pets stay visible."
          : "It disappears from every list, for the author too.",
      variant: "destructive",
    });
  }
  if (status === "ACTIVE") {
    choices.push({
      decision: "SUSPEND",
      button: "Suspend",
      title: "Suspend the owner",
      description: "They are logged out, and nobody sees their pets.",
      variant: "destructive",
      askDays: true,
    });
  }
  if (status === "ACTIVE" || status === "SUSPENDED") {
    choices.push({
      decision: "BAN",
      button: "Ban",
      title: "Ban the owner",
      description: "The account is closed until an admin restores it.",
      variant: "destructive",
    });
  }
  return choices;
}

export function ReportDetailView({ id }: { id: string }) {
  const session = useQuery(sessionQuery);
  const queryClient = useQueryClient();
  const query = useQuery({
    queryKey: ["report", id],
    queryFn: () => unwrap(api.GET("/api/v1/admin/reports/{id}", { params: { path: { id } } })),
  });

  async function resolve(decision: Decision, input: { reason: string; days?: number }) {
    await unwrap(
      api.POST("/api/v1/admin/reports/{id}/resolve", {
        params: { path: { id } },
        body: { decision, ...input },
      }),
    );
    // A decision can change the profile, the user and other reports.
    await queryClient.invalidateQueries({
      predicate: ({ queryKey }) => queryKey[0] !== sessionQuery.queryKey[0],
    });
  }

  if (query.isError) return <ErrorState error={query.error} onRetry={() => query.refetch()} />;
  if (!query.data) return <TableSkeleton />;
  const report = query.data;
  const { preview } = report;
  const isOpen = report.status === "OPEN" || report.status === "IN_REVIEW";
  const canModerate = session.data?.role === "SUPER_ADMIN" || session.data?.role === "MODERATOR";

  return (
    <div className="flex flex-col gap-6">
      <BackLink href="/reports" label="Reports" />
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div className="flex items-center gap-3">
          <h1 className="text-xl font-semibold">{reasonNames[report.reason]}</h1>
          <SeverityBadge severity={report.severity} />
          <Badge variant="outline">{reportStatusNames[report.status]}</Badge>
        </div>
        {isOpen && canModerate && (
          <div className="flex flex-wrap gap-2">
            {choicesFor(report).map(({ decision, ...dialog }) => (
              <ReasonDialog
                key={decision}
                {...dialog}
                onSubmit={(input) => resolve(decision, input)}
              />
            ))}
          </div>
        )}
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <Section title="Report">
          <Facts>
            <Fact label="Details">{report.details ?? "None given"}</Fact>
            <Fact label="Reported by">
              <Link href={`/users/${report.reporter.id}`} className="hover:underline">
                {report.reporter.fullName ?? report.reporter.email}
              </Link>
            </Fact>
            <Fact label="Reported">{formatTime(report.createdAt)}</Fact>
            <Fact label="Other reports">
              {report.otherReports === 0
                ? "None about this"
                : `${report.otherReports} about this`}
            </Fact>
            {report.resolvedAt && (
              <Fact label="Decided">
                {formatTime(report.resolvedAt)}
                {report.resolvedBy && ` by ${report.resolvedBy}`}
              </Fact>
            )}
          </Facts>
        </Section>
        <Section
          title={`Reported ${targetNames[report.target].toLowerCase()}`}
          empty={!preview && "It was deleted."}
        >
          {preview && (
            <div className="flex flex-col gap-4 text-sm">
              <div className="flex items-center gap-3">
                <Picture url={preview.avatarUrl} name={preview.name} size="lg" />
                <div>
                  <Link
                    href={`/profiles/${preview.profileId}`}
                    className="font-medium hover:underline"
                  >
                    {preview.name}
                  </Link>
                  <p className="text-muted-foreground">@{preview.handle}</p>
                </div>
                {preview.hidden && <Badge variant="destructive">Hidden</Badge>}
              </div>
              <p className="break-words whitespace-pre-wrap">{preview.text ?? "No text."}</p>
              <Pictures pictures={preview.pictures} />
              {report.target in contentNames && (
                <Link
                  href={`/content/${report.target}/${report.targetId}`}
                  className="w-fit hover:underline"
                >
                  Open the {targetNames[report.target].toLowerCase()}
                </Link>
              )}
              <p className="flex items-center gap-2">
                Owner:
                <Link href={`/users/${preview.owner.id}`} className="hover:underline">
                  {preview.owner.fullName ?? preview.owner.email}
                </Link>
                <StatusBadge status={preview.owner.status} />
              </p>
            </div>
          )}
        </Section>
      </div>
    </div>
  );
}
