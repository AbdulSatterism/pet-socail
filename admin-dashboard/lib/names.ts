import type { ProfileDetail, ReportReason, ReportStatus, UserStatus } from "@/lib/api/client";

export const statusNames: Record<UserStatus, string> = {
  ACTIVE: "Active",
  SUSPENDED: "Suspended",
  BANNED: "Banned",
  PENDING_DELETION: "Deletion requested",
  DELETED: "Deleted",
};
export const speciesNames: Record<NonNullable<ProfileDetail["species"]>, string> = {
  CAT: "Cat",
  DOG: "Dog",
  BIRD: "Bird",
  RABBIT: "Rabbit",
  OTHER: "Other",
};
export const categoryNames: Record<NonNullable<ProfileDetail["pageCategory"]>, string> = {
  PET_SHOP: "Pet shop",
  FOOD_SELLER: "Food seller",
  VET_CLINIC: "Vet clinic",
  SHELTER: "Shelter",
  GROOMER: "Groomer",
  TRAINER: "Trainer",
  OTHER: "Other",
};
export const reasonNames: Record<ReportReason, string> = {
  ANIMAL_CRUELTY: "Animal cruelty",
  ILLEGAL_WILDLIFE: "Illegal wildlife",
  NUDITY_OR_VIOLENCE: "Nudity or violence",
  HARASSMENT: "Harassment",
  SCAM: "Scam",
  IMPERSONATION: "Impersonation",
  SPAM: "Spam",
  OTHER: "Other",
};
export const reportStatusNames: Record<ReportStatus, string> = {
  OPEN: "Open",
  IN_REVIEW: "In review",
  ACTIONED: "Action taken",
  DISMISSED: "Dismissed",
};
const actionNames: Record<string, string> = {
  WARN: "Warned",
  SUSPEND: "Suspended",
  BAN: "Banned",
  RESTORE: "Restored",
  HIDE: "Hidden",
};
export const actionName = (action: string) => actionNames[action] ?? action;
