"use client";

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { useRouter } from "next/navigation";
import { QRCodeSVG } from "qrcode.react";
import { useEffect, type FormEvent, type ReactNode } from "react";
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

  const password = useMutation({
    mutationFn: (body: { email: string; password: string }) =>
      unwrap(api.POST("/api/v1/admin/auth/login", { body })),
  });
  const code = useMutation({
    mutationFn: (body: { ticket: string; code: string }) =>
      unwrap(api.POST("/api/v1/admin/auth/totp", { body })),
    onSuccess: (admin) => queryClient.setQueryData(sessionQuery.queryKey, admin),
  });

  useEffect(() => {
    if (session.data) router.replace("/");
  }, [session.data, router]);

  // Next.js keeps a page alive after leaving it. Without this, the QR code would stay in
  // the document and a later logout would come back to the old code step.
  const forgetPassword = password.reset;
  const forgetCode = code.reset;
  useEffect(
    () => () => {
      forgetPassword();
      forgetCode();
    },
    [forgetPassword, forgetCode],
  );

  function submitPassword(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    password.mutate({ email: String(form.get("email")), password: String(form.get("password")) });
  }

  function startAgain() {
    password.reset();
    code.reset();
  }

  if (!password.data) {
    return (
      // The keys keep React from reusing the password field as the code field.
      <LoginCard key="password" title="Admin login" description="For BarkSocial staff only.">
        <form method="post" onSubmit={submitPassword} className="flex flex-col gap-4">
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
          <FormError error={password.error} />
          <Button type="submit" className="font-semibold" disabled={password.isPending}>
            {password.isPending ? "Checking…" : "Continue"}
          </Button>
        </form>
      </LoginCard>
    );
  }

  const { ticket, setup } = password.data;
  function submitCode(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    code.mutate({ ticket, code: String(new FormData(event.currentTarget).get("code")) });
  }

  return (
    <LoginCard
      key="code"
      title={setup ? "Set up two-step login" : "Two-step login"}
      description={
        setup
          ? "Scan this code with an authenticator app such as Google Authenticator. Then enter the 6 digits it shows."
          : "Enter the 6 digits from your authenticator app."
      }
    >
      <form method="post" onSubmit={submitCode} className="flex flex-col gap-4">
        {setup && (
          <div className="flex flex-col items-center gap-3">
            <div className="rounded-lg bg-white p-3">
              <QRCodeSVG value={setup.url} size={176} title="QR code for the authenticator app" />
            </div>
            <p className="text-center text-xs text-muted-foreground">
              Cannot scan it? Type this key in the app:
              <br />
              <code className="font-mono break-all text-foreground">{setup.secret}</code>
            </p>
          </div>
        )}
        <div className="flex flex-col gap-2">
          <Label htmlFor="code">Code</Label>
          <Input
            id="code"
            name="code"
            inputMode="numeric"
            autoComplete="one-time-code"
            pattern="[0-9]{6}"
            maxLength={6}
            title="6 digits"
            required
            autoFocus
          />
        </div>
        <FormError error={code.error} />
        <Button type="submit" className="font-semibold" disabled={code.isPending || code.isSuccess}>
          {code.isPending ? "Logging in…" : "Log in"}
        </Button>
        <Button type="button" variant="ghost" onClick={startAgain}>
          Start again
        </Button>
      </form>
    </LoginCard>
  );
}

function LoginCard(props: { title: string; description: string; children: ReactNode }) {
  return (
    <Card className="w-full max-w-sm">
      <CardHeader>
        <p className="text-lg font-bold text-primary">BarkSocial</p>
        <CardTitle>
          <h1>{props.title}</h1>
        </CardTitle>
        <CardDescription>{props.description}</CardDescription>
      </CardHeader>
      <CardContent>{props.children}</CardContent>
    </Card>
  );
}

function FormError({ error }: { error: unknown }) {
  if (!error) return null;
  return (
    <p role="alert" className="text-sm text-destructive">
      {errorMessage(error)}
    </p>
  );
}
