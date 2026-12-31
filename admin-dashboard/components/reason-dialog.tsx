"use client";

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
import { errorMessage } from "@/lib/api/client";

/** A button that asks for a reason before it does anything. */
export function ReasonDialog(props: {
  title: string;
  description: string;
  button: string;
  variant?: "default" | "destructive" | "outline";
  /** The user reads this text, so it needs another label. */
  sentToUser?: boolean;
  askDays?: boolean;
  onSubmit: (input: { reason: string; days?: number }) => Promise<unknown>;
}) {
  const { title, description, button, variant = "default", sentToUser, askDays, onSubmit } = props;
  const [open, setOpen] = useState(false);
  const [pending, setPending] = useState(false);
  const [error, setError] = useState<unknown>(null);

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    setPending(true);
    setError(null);
    try {
      await onSubmit({
        reason: String(form.get("reason")).trim(),
        days: Number(form.get("days")) || undefined,
      });
      setOpen(false);
    } catch (failure) {
      setError(failure);
    } finally {
      setPending(false);
    }
  }

  return (
    <Dialog
      open={open}
      onOpenChange={(next) => {
        setError(null);
        setOpen(next);
      }}
    >
      <DialogTrigger asChild>
        <Button variant={variant}>{button}</Button>
      </DialogTrigger>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>{title}</DialogTitle>
          <DialogDescription>{description}</DialogDescription>
        </DialogHeader>
        <form onSubmit={submit} className="flex flex-col gap-4">
          {askDays && (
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
            <Label htmlFor="reason">
              {sentToUser ? "Message to the user" : "Reason, for staff only"}
            </Label>
            <Textarea id="reason" name="reason" required minLength={3} maxLength={500} />
          </div>
          {error !== null && (
            <p role="alert" className="text-sm text-destructive">
              {errorMessage(error)}
            </p>
          )}
          <Button type="submit" variant={variant} disabled={pending}>
            {pending ? "Saving…" : button}
          </Button>
        </form>
      </DialogContent>
    </Dialog>
  );
}
