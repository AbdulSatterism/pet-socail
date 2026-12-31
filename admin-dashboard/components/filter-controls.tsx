"use client";

import type { FormEvent } from "react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { NativeSelect, NativeSelectOption } from "@/components/ui/native-select";

export function SearchBox(props: {
  value: string;
  label: string;
  placeholder: string;
  onSearch: (value: string) => void;
}) {
  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    props.onSearch(String(new FormData(event.currentTarget).get("q")).trim());
  }
  return (
    <form role="search" onSubmit={submit} className="flex w-full max-w-sm gap-2">
      <Input
        key={props.value}
        name="q"
        type="search"
        defaultValue={props.value}
        maxLength={100}
        aria-label={props.label}
        placeholder={props.placeholder}
      />
      <Button type="submit" variant="outline">
        Search
      </Button>
    </form>
  );
}

export function FilterSelect(props: {
  label: string;
  value: string;
  /** Text of the empty choice; leave out when one value is always chosen. */
  all?: string;
  options: Record<string, string>;
  onChange: (value: string) => void;
}) {
  return (
    <NativeSelect
      aria-label={props.label}
      value={props.value}
      onChange={(event) => props.onChange(event.target.value)}
    >
      {props.all && <NativeSelectOption value="">{props.all}</NativeSelectOption>}
      {Object.entries(props.options).map(([value, name]) => (
        <NativeSelectOption key={value} value={value}>
          {name}
        </NativeSelectOption>
      ))}
    </NativeSelect>
  );
}
