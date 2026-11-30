import { resultId } from "../results";
import type { RecentTarget, TagHit } from "../types";

/** How many results the palette remembers. */
const MAX_RECENT = 6;

export interface RecentEntry {
  target: RecentTarget;
  /** The language the palette was in when the target was visited. */
  locale: string;
}

export function loadRecent(userId: number, locale: string): RecentEntry[] {
  return loadAll(userId)
    .filter(entry => entry.target.kind !== "tag" || entry.locale === locale);
}

export function rememberRecent(userId: number, target: RecentTarget, locale: string): void {
  const id = resultId(target);
  const others = loadAll(userId).filter(entry => resultId(entry.target) !== id);
  const updated = [{ target, locale }, ...others].slice(0, MAX_RECENT);
  try {
    localStorage.setItem(storageKey(userId), JSON.stringify(updated));
  }
  catch {
    // Nothing to do (localStorage may be unavailable).
  }
}

function loadAll(userId: number): RecentEntry[] {
  try {
    const stored = localStorage.getItem(storageKey(userId));
    const parsed: unknown = stored ? JSON.parse(stored) : [];
    if (!Array.isArray(parsed)) {
      return [];
    }
    return parsed.flatMap(parseEntry);
  }
  catch {
    return [];
  }
}

function parseEntry(stored: unknown): RecentEntry[] {
  if (!isRecord(stored) || typeof stored.locale !== "string"
    || !isRecentTarget(stored.target)) {
    return [];
  }
  return [{ target: stored.target, locale: stored.locale }];
}

function isRecentTarget(value: unknown): value is RecentTarget {
  if (!isRecord(value)) {
    return false;
  }
  switch (value.kind) {
    case "lecture":
      return Number.isInteger(value.lectureId);
    case "lecturePage":
      return Number.isInteger(value.lectureId) && typeof value.destinationKey === "string";
    case "global":
      return typeof value.key === "string";
    case "tag":
      return isTagHit(value.tag);
    default:
      return false;
  }
}

function isTagHit(value: unknown): value is TagHit {
  return isRecord(value) && Number.isInteger(value.id) && typeof value.title === "string"
    && isLocalPath(value.path);
}

function isLocalPath(path: unknown): path is string {
  if (typeof path !== "string" || !path.startsWith("/")) {
    return false;
  }
  try {
    return new URL(path, window.location.origin).origin === window.location.origin;
  }
  catch {
    return false;
  }
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null;
}

function storageKey(userId: number): string {
  return `mampf:command-palette:recent:${userId}`;
}
