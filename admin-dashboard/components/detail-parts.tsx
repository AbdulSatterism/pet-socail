import { ArrowLeft } from "lucide-react";
import Link from "next/link";
import type { ReactNode } from "react";
import { formatTime } from "@/components/user-parts";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import type { ReportReason, ReportStatus } from "@/lib/api/client";
import { actionName, reasonNames, reportStatusNames } from "@/lib/names";

export function BackLink({ href, label }: { href: string; label: string }) {
  return (
    <Link
      href={href}
      className="flex w-fit items-center gap-1 text-sm text-muted-foreground hover:underline"
    >
      <ArrowLeft className="size-4" aria-hidden /> {label}
    </Link>
  );
}

export function Section(props: { title: string; empty?: string | false; children: ReactNode }) {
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

type Report = {
  id: string;
  reason: ReportReason;
  details: string | null;
  status: ReportStatus;
  createdAt: string;
};
export function ReportsSection({ reports }: { reports: Report[] }) {
  return (
    <Section title={`Reports (${reports.length})`} empty={!reports.length && "Nobody has reported this."}>
      <ul className="divide-y text-sm">
        {reports.map((r) => (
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
  );
}

type Entry = {
  id: string;
  action: string;
  reason: string;
  createdAt: string;
  adminName: string;
};
export function HistorySection({ history }: { history: Entry[] }) {
  return (
    <Section title="Moderation history" empty={!history.length && "Nothing has happened yet."}>
      <ul className="divide-y text-sm">
        {history.map((h) => (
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
  );
}

/** Rows of `Fact`. */
export function Facts({ children }: { children: ReactNode }) {
  return <dl className="grid grid-cols-[auto_1fr] gap-x-6 gap-y-2 text-sm">{children}</dl>;
}

export function Fact({ label, children }: { label: string; children: ReactNode }) {
  return (
    <>
      <dt className="text-muted-foreground">{label}</dt>
      <dd className="break-words">{children}</dd>
    </>
  );
}
