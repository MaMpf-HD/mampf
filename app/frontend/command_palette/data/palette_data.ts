import type { LectureEntry, UserPayload } from "../types";

export interface PaletteDataUrls {
  me: string;
  catalog: string;
}

export interface PaletteData {
  user: UserPayload;
  catalog: LectureEntry[];
}

/**
 * Requests that are currently being fetched. It's marked global here to outlive
 * the navbar, which Turbo replaces on every visit.
 *
 * Keyed by URL: the `me` URL carries the user and locale.
 * See also `reloadUser` below for revalidation of the user data.
 */
const requests = new Map<string, Promise<unknown>>();
const reloads = new Map<string, Promise<UserPayload>>();
const fetchedAt = new Map<string, number>();

/** Cached user data younger than this is not refetched (in milliseconds). */
const USER_MAX_AGE = 60_000;

/** Loads the palette's data once per URL and hands out the same promise afterwards. */
export function loadPaletteData(urls: PaletteDataUrls): Promise<PaletteData> {
  for (const url of requests.keys()) {
    if (url !== urls.me && url !== urls.catalog) {
      requests.delete(url);
    }
  }

  return Promise.all([
    cachedFetch<UserPayload>(urls.me),
    cachedFetch<LectureEntry[]>(urls.catalog),
  ]).then(([user, catalog]) => ({ user, catalog }));
}

/**
 * Fetches the user's data again since data might have changed on the server
 * (e.g. a student becoming a tutor).
 *
 * Updates the cached data and resolves to the new data if it is older than
 * USER_MAX_AGE or `force` is set, otherwise resolves to null.
 */
export async function reloadUser(
  urls: PaletteDataUrls, force = false,
): Promise<PaletteData | null> {
  const age = Date.now() - (fetchedAt.get(urls.me) ?? 0);
  if (!force && age < USER_MAX_AGE) {
    return null;
  }
  let reload = reloads.get(urls.me);
  if (!reload) {
    reload = fetchJson<UserPayload>(urls.me).then((user) => {
      requests.set(urls.me, Promise.resolve(user));
      return user;
    }).finally(() => reloads.delete(urls.me));
    reloads.set(urls.me, reload);
  }
  const [user, catalog] = await Promise.all([
    reload, cachedFetch<LectureEntry[]>(urls.catalog),
  ]);
  return { user, catalog };
}

function cachedFetch<T>(url: string): Promise<T> {
  let request = requests.get(url) as Promise<T> | undefined;
  if (!request) {
    request = fetchJson<T>(url).catch((error: unknown) => {
      requests.delete(url);
      throw error;
    });
    requests.set(url, request);
  }
  return request;
}

async function fetchJson<T>(url: string): Promise<T> {
  const response = await fetch(url, {
    headers: { Accept: "application/json" },
    credentials: "same-origin",
  });
  if (!response.ok) {
    throw new Error(`Command palette: ${url} answered ${response.status}`);
  }
  const data = await response.json() as T;
  fetchedAt.set(url, Date.now());
  return data;
}
