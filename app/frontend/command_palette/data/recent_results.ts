/** How many results the palette remembers. */
const MAX_RECENT = 6;

export interface RecentSnapshot {
  label: string;
  path: string;
  locale: string;
}

export interface RecentEntry {
  id: string;
  snapshot?: RecentSnapshot;
}

export function loadRecent(userId: number): RecentEntry[] {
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

export function rememberRecent(userId: number, id: string, snapshot?: RecentSnapshot): void {
  const others = loadRecent(userId).filter(recent => recent.id !== id);
  const updated = [{ id, snapshot }, ...others].slice(0, MAX_RECENT);
  try {
    localStorage.setItem(storageKey(userId), JSON.stringify(updated.map(serializeEntry)));
  }
  catch {
    // Nothing to do: see loadRecent.
  }
}

function parseEntry(stored: unknown): RecentEntry[] {
  if (typeof stored === "string") {
    return [{ id: stored }];
  }
  if (typeof stored !== "object" || stored === null) {
    return [];
  }
  const { id, label, path, locale } = stored as Record<string, unknown>;
  if (typeof id !== "string" || typeof label !== "string" || typeof locale !== "string"
    || !isLocalPath(path)) {
    return [];
  }
  return [{ id, snapshot: { label, path, locale } }];
}

function isLocalPath(path: unknown): path is string {
  return typeof path === "string" && path.startsWith("/") && !path.startsWith("//")
    && !path.startsWith("/\\");
}

function serializeEntry(entry: RecentEntry): string | object {
  return entry.snapshot ? { id: entry.id, ...entry.snapshot } : entry.id;
}

function storageKey(userId: number): string {
  return `mampf:command-palette:recent:${userId}`;
}
