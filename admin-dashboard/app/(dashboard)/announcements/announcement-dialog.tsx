"use client";

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { useState, type FormEvent } from "react";
import { FilterSelect } from "@/components/filter-controls";
import { Button } from "@/components/ui/button";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";
import { oneOf } from "@/hooks/use-filters";
import { api, errorMessage, unwrap } from "@/lib/api/client";
import { speciesNames } from "@/lib/names";

export function AnnouncementDialog() {
  const [open, setOpen] = useState(false);
  return (
    <Dialog open={open} onOpenChange={setOpen}>
      <DialogTrigger asChild>
        <Button className="w-fit">New announcement</Button>
      </DialogTrigger>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>New announcement</DialogTitle>
          <DialogDescription>
            Goes out at once as a push and into the notification list. It cannot be taken back.
          </DialogDescription>
        </DialogHeader>
        <AnnouncementForm onSent={() => setOpen(false)} />
      </DialogContent>
    </Dialog>
  );
}

function AnnouncementForm({ onSent }: { onSent: () => void }) {
  const queryClient = useQueryClient();
  const [city, setCity] = useState("");
  const [speciesValue, setSpecies] = useState("");
  const segment = {
    cityId: Number(city) || undefined,
    species: oneOf(speciesNames, speciesValue),
  };

  const cities = useQuery({
    queryKey: ["cities"],
    queryFn: () => unwrap(api.GET("/api/v1/places/cities")),
    staleTime: Infinity,
  });
  const audience = useQuery({
    queryKey: ["audience", segment],
    queryFn: () =>
      unwrap(api.GET("/api/v1/admin/announcements/audience", { params: { query: segment } })),
  });
  const send = useMutation({
    mutationFn: (text: { title: string; body: string }) =>
      unwrap(api.POST("/api/v1/admin/announcements", { body: { ...text, ...segment } })),
    onSuccess: () => {
      onSent();
      return queryClient.invalidateQueries({ queryKey: ["announcements"] });
    },
  });

  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    send.mutate({
      title: String(form.get("title")).trim(),
      body: String(form.get("body")).trim(),
    });
  }
  const owners = audience.data?.owners;

  return (
    <form onSubmit={submit} className="flex flex-col gap-4">
      <div className="flex flex-col gap-2">
        <Label htmlFor="title">Title</Label>
        <Input id="title" name="title" required minLength={3} maxLength={80} />
      </div>
      <div className="flex flex-col gap-2">
        <Label htmlFor="body">Message</Label>
        <Textarea id="body" name="body" required minLength={3} maxLength={500} />
      </div>
      <div className="flex flex-wrap gap-2">
        <FilterSelect
          label="City"
          all="Every city"
          value={city}
          options={Object.fromEntries((cities.data ?? []).map((c) => [String(c.id), c.name]))}
          onChange={setCity}
        />
        <FilterSelect
          label="Species"
          all="Owners of any pet"
          value={speciesValue}
          options={speciesNames}
          onChange={setSpecies}
        />
      </div>
      <p className="text-sm text-muted-foreground" aria-live="polite">
        {owners === undefined
          ? "Counting owners…"
          : `${owners} ${owners === 1 ? "owner gets" : "owners get"} it.`}
      </p>
      {send.isError && (
        <p role="alert" className="text-sm text-destructive">
          {errorMessage(send.error)}
        </p>
      )}
      <Button type="submit" disabled={send.isPending || !owners}>
        {send.isPending ? "Sending…" : "Send now"}
      </Button>
    </form>
  );
}
