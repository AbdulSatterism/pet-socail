"use client";

import { useMutation, useQueryClient } from "@tanstack/react-query";
import { useState, type FormEvent } from "react";
import { Button } from "@/components/ui/button";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from "@/components/ui/dialog";
import { Label } from "@/components/ui/label";
import { NativeSelect, NativeSelectOption } from "@/components/ui/native-select";
import { Textarea } from "@/components/ui/textarea";
import { api, errorMessage, unwrap } from "@/lib/api/client";

const texts = {
  suspend: {
    title: "Suspend this user",
    description: "They are logged out on every phone and cannot log in.",
    button: "Suspend",
  },
  restore: {
    title: "Restore this user",
    description: "They can log in again.",
    button: "Restore",
  },
};

export function StatusDialog({ id, action }: { id: string; action: keyof typeof texts }) {
  const [open, setOpen] = useState(false);
  const queryClient = useQueryClient();
  const text = texts[action];

  const change = useMutation({
    mutationFn: ({ reason, days }: { reason: string; days?: number }) => {
      const params = { path: { id } };
      return unwrap(
        action === "suspend"
          ? api.POST("/api/v1/admin/users/{id}/suspend", { params, body: { reason, days } })
          : api.POST("/api/v1/admin/users/{id}/restore", { params, body: { reason } }),
      );
    },
    onSuccess: (user) => {
      setOpen(false);
      queryClient.setQueryData(["user", id], user);
      return queryClient.invalidateQueries({ queryKey: ["users"] });
    },
  });

  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    change.mutate({
      reason: String(form.get("reason")).trim(),
      days: Number(form.get("days")) || undefined,
    });
  }

  return (
    <Dialog
      open={open}
      onOpenChange={(next) => {
        change.reset();
        setOpen(next);
      }}
    >
      <DialogTrigger asChild>
        <Button variant={action === "suspend" ? "destructive" : "default"}>{text.button}</Button>
      </DialogTrigger>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>{text.title}</DialogTitle>
          <DialogDescription>{text.description}</DialogDescription>
        </DialogHeader>
        <form onSubmit={submit} className="flex flex-col gap-4">
          {action === "suspend" && (
            <div className="flex flex-col gap-2">
              <Label htmlFor="days">How long</Label>
              <NativeSelect id="days" name="days" defaultValue="7">
                <NativeSelectOption value="1">1 day</NativeSelectOption>
                <NativeSelectOption value="7">7 days</NativeSelectOption>
                <NativeSelectOption value="30">30 days</NativeSelectOption>
                <NativeSelectOption value="">Until an admin restores it</NativeSelectOption>
              </NativeSelect>
            </div>
          )}
          <div className="flex flex-col gap-2">
            <Label htmlFor="reason">Reason, for staff only</Label>
            <Textarea id="reason" name="reason" required minLength={3} maxLength={500} />
          </div>
          {change.isError && (
            <p role="alert" className="text-sm text-destructive">
              {errorMessage(change.error)}
            </p>
          )}
          <Button
            type="submit"
            variant={action === "suspend" ? "destructive" : "default"}
            disabled={change.isPending}
          >
            {change.isPending ? "Saving…" : text.button}
          </Button>
        </form>
      </DialogContent>
    </Dialog>
  );
}
