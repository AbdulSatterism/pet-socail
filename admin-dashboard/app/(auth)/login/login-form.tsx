"use client";

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { useRouter } from "next/navigation";
import { useEffect, type FormEvent } from "react";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { api, errorMessage, unwrap } from "@/lib/api/client";
import { sessionQuery } from "@/lib/api/session";

export function LoginForm() {
  const router = useRouter();
  const queryClient = useQueryClient();
  const session = useQuery(sessionQuery);

  const login = useMutation({
    mutationFn: (body: { email: string; password: string }) =>
      unwrap(api.POST("/api/v1/admin/auth/login", { body })),
    onSuccess: (admin) => queryClient.setQueryData(sessionQuery.queryKey, admin),
  });

  useEffect(() => {
    if (session.data) router.replace("/");
  }, [session.data, router]);

  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    login.mutate({ email: String(form.get("email")), password: String(form.get("password")) });
  }

  return (
    <Card className="w-full max-w-sm">
      <CardHeader>
        <p className="text-lg font-bold text-primary">BarkSocial</p>
        <CardTitle>
          <h1>Admin login</h1>
        </CardTitle>
        <CardDescription>For BarkSocial staff only.</CardDescription>
      </CardHeader>
      <CardContent>
        <form method="post" onSubmit={submit} className="flex flex-col gap-4">
          <div className="flex flex-col gap-2">
            <Label htmlFor="email">Email</Label>
            <Input id="email" name="email" type="email" autoComplete="username" required autoFocus />
          </div>
          <div className="flex flex-col gap-2">
            <Label htmlFor="password">Password</Label>
            <Input
              id="password"
              name="password"
              type="password"
              autoComplete="current-password"
              required
            />
          </div>
          {login.isError && (
            <p role="alert" className="text-sm text-destructive">
              {errorMessage(login.error)}
            </p>
          )}
          <Button type="submit" className="font-semibold" disabled={login.isPending}>
            {login.isPending ? "Logging in…" : "Log in"}
          </Button>
        </form>
      </CardContent>
    </Card>
  );
}
