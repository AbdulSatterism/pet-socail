import { Badge } from "@/components/ui/badge";

export function SeverityBadge({ severity }: { severity: number }) {
  if (severity === 1) return <Badge variant="destructive">Urgent</Badge>;
  return <Badge variant={severity === 2 ? "secondary" : "outline"}>{severity === 2 ? "High" : "Normal"}</Badge>;
}
