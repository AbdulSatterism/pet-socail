import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { Badge } from "@/components/ui/badge";
import { fileSrc, type UserStatus } from "@/lib/api/client";

export const statusNames: Record<UserStatus, string> = {
  ACTIVE: "Active",
  SUSPENDED: "Suspended",
  BANNED: "Banned",
  PENDING_DELETION: "Deletion requested",
  DELETED: "Deleted",
};

export function StatusBadge({ status }: { status: UserStatus }) {
  const variant =
    status === "ACTIVE"
      ? "secondary"
      : status === "SUSPENDED" || status === "BANNED"
        ? "destructive"
        : "outline";
  return <Badge variant={variant}>{statusNames[status]}</Badge>;
}

/** Decorative: the name always stands beside it. */
export function Picture(props: { url: string | null; name: string | null; size?: "lg" }) {
  return (
    <Avatar size={props.size} aria-hidden>
      <AvatarImage src={fileSrc(props.url)} alt="" />
      <AvatarFallback>{(props.name ?? "?").charAt(0).toUpperCase()}</AvatarFallback>
    </Avatar>
  );
}

const dayFormat = new Intl.DateTimeFormat("en-GB", { dateStyle: "medium" });
const timeFormat = new Intl.DateTimeFormat("en-GB", { dateStyle: "medium", timeStyle: "short" });
export const formatDay = (iso: string) => dayFormat.format(new Date(iso));
export const formatTime = (iso: string) => timeFormat.format(new Date(iso));
