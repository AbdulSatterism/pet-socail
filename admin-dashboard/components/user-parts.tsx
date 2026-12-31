import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { Badge } from "@/components/ui/badge";
import { fileSrc, type UserStatus } from "@/lib/api/client";
import { statusNames } from "@/lib/names";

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

/** The author described nothing, so a screen reader hears only the number. */
export function Pictures({
  pictures,
}: {
  pictures: { type?: "IMAGE" | "VIDEO"; url: string; thumbUrl: string }[];
}) {
  if (!pictures.length) return null;
  return (
    <ul className="flex flex-wrap gap-2">
      {pictures.map((p, i) =>
        p.type === "VIDEO" ? (
          <li key={p.url}>
            {/* The API has already made a 720p MP4 and a poster. */}
            <video
              src={fileSrc(p.url)}
              poster={fileSrc(p.thumbUrl)}
              controls
              preload="none"
              className="h-48 w-28 rounded-lg border bg-black object-cover"
            />
          </li>
        ) : (
          <li key={p.url}>
            <a href={fileSrc(p.url)} target="_blank" rel="noreferrer">
              {/* The API has made small copies already. */}
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img
                src={fileSrc(p.thumbUrl)}
                alt={`Picture ${i + 1} of ${pictures.length}`}
                className="size-28 rounded-lg border object-cover"
              />
            </a>
          </li>
        ),
      )}
    </ul>
  );
}

const dayFormat = new Intl.DateTimeFormat("en-GB", { dateStyle: "medium" });
const timeFormat = new Intl.DateTimeFormat("en-GB", { dateStyle: "medium", timeStyle: "short" });
export const formatDay = (iso: string) => dayFormat.format(new Date(iso));
export const formatTime = (iso: string) => timeFormat.format(new Date(iso));
