"use client";

import { useMutation, useQueryClient } from "@tanstack/react-query";
import {
  FileWarning,
  Flag,
  Images,
  LayoutDashboard,
  LogOut,
  Megaphone,
  PawPrint,
  Users,
  type LucideIcon,
} from "lucide-react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import {
  Sidebar,
  SidebarContent,
  SidebarFooter,
  SidebarGroup,
  SidebarHeader,
  SidebarMenu,
  SidebarMenuButton,
  SidebarMenuItem,
} from "@/components/ui/sidebar";
import { api, type Admin } from "@/lib/api/client";
import { sessionQuery } from "@/lib/api/session";

// A page is added here in the phase that builds it, so no link leads nowhere.
// `roles` hides links that the API would refuse; SUPER_ADMIN sees everything.
const moderation: Admin["role"][] = ["MODERATOR", "SUPPORT"];
const items: { href: string; label: string; icon: LucideIcon; roles?: Admin["role"][] }[] = [
  { href: "/", label: "Overview", icon: LayoutDashboard },
  { href: "/users", label: "Users", icon: Users },
  { href: "/profiles", label: "Profiles & pages", icon: PawPrint, roles: moderation },
  { href: "/content", label: "Content", icon: Images, roles: moderation },
  { href: "/media", label: "Media jobs", icon: FileWarning, roles: moderation },
  { href: "/reports", label: "Reports", icon: Flag, roles: moderation },
  { href: "/announcements", label: "Announcements", icon: Megaphone, roles: ["MODERATOR"] },
];

const roleNames: Record<Admin["role"], string> = {
  SUPER_ADMIN: "Super admin",
  MODERATOR: "Moderator",
  SUPPORT: "Support",
  FINANCE: "Finance",
};

export function AppSidebar({ admin }: { admin: Admin }) {
  const pathname = usePathname();
  const visible = items.filter(
    ({ roles }) => !roles || admin.role === "SUPER_ADMIN" || roles.includes(admin.role),
  );
  const queryClient = useQueryClient();
  const logout = useMutation({
    mutationFn: async () => {
      const { response } = await api.POST("/api/v1/admin/auth/logout");
      if (!response.ok) throw new Error("logout failed");
    },
    onSuccess: () => {
      // Keep the session query itself: the shell watches it to leave the page.
      queryClient.setQueryData(sessionQuery.queryKey, null);
      queryClient.removeQueries({
        predicate: (query) => query.queryKey[0] !== sessionQuery.queryKey[0],
      });
    },
  });

  return (
    <Sidebar>
      <SidebarHeader>
        <p className="px-2 py-1 text-lg font-bold text-primary">BarkSocial</p>
      </SidebarHeader>
      <SidebarContent>
        <SidebarGroup>
          <SidebarMenu>
            {visible.map(({ href, label, icon: Icon }) => (
              <SidebarMenuItem key={href}>
                <SidebarMenuButton asChild isActive={href === "/" ? pathname === "/" : pathname.startsWith(href)}>
                  <Link href={href}>
                    <Icon aria-hidden />
                    <span>{label}</span>
                  </Link>
                </SidebarMenuButton>
              </SidebarMenuItem>
            ))}
          </SidebarMenu>
        </SidebarGroup>
      </SidebarContent>
      <SidebarFooter>
        <div className="px-2 text-sm">
          <p className="truncate font-medium">{admin.name}</p>
          <p className="truncate text-xs text-muted-foreground">
            {roleNames[admin.role]}, {admin.email}
          </p>
        </div>
        {logout.isError && (
          <p role="alert" className="px-2 text-xs text-destructive">
            Could not log out. Try again.
          </p>
        )}
        <SidebarMenu>
          <SidebarMenuItem>
            <SidebarMenuButton onClick={() => logout.mutate()} disabled={logout.isPending}>
              <LogOut aria-hidden />
              <span>Log out</span>
            </SidebarMenuButton>
          </SidebarMenuItem>
        </SidebarMenu>
      </SidebarFooter>
    </Sidebar>
  );
}
