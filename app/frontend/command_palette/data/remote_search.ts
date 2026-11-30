import type { SearchPayload, TagHit } from "../types";

/** How long the user has to stop typing before the server is asked. */
const DELAY_MS = 300;

/** How many queries' answers are kept, the oldest are dropped first. */
const MAX_CACHED = 50;

const cache = new Map<string, TagHit[]>();

/** Searches the server for tags while the user types. */
export class RemoteSearch {
  private timer: number | undefined;
  private abortController: AbortController | null = null;

  constructor(private readonly url: string) {}

  cached(query: string): TagHit[] | undefined {
    return cache.get(this.cacheKey(query));
  }

  /**
   * Searches after DELAY_MS unless another query comes in first. Calls
   * onSettled once the search is done or has failed, but not when it was
   * cancelled.
   */
  schedule(query: string, onSettled: () => void): void {
    this.cancel();
    this.timer = window.setTimeout(() => {
      void this.fetch(query, onSettled);
    }, DELAY_MS);
  }

  cancel(): void {
    window.clearTimeout(this.timer);
    this.abortController?.abort();
    this.abortController = null;
  }

  private async fetch(query: string, onSettled: () => void): Promise<void> {
    const abortController = new AbortController();
    this.abortController = abortController;
    const url = new URL(this.url, window.location.origin);
    url.searchParams.set("q", query);

    try {
      const response = await fetch(url, {
        headers: { Accept: "application/json" },
        credentials: "same-origin",
        signal: abortController.signal,
      });
      if (!response.ok) {
        throw new Error(`Command palette: search answered ${response.status}`);
      }
      const payload = await response.json() as SearchPayload;
      this.store(query, payload.tags);
    }
    catch (error) {
      if (abortController.signal.aborted) {
        return;
      }
      console.warn(error);
    }
    if (this.abortController === abortController) {
      this.abortController = null;
    }
    onSettled();
  }

  private store(query: string, tags: TagHit[]): void {
    const key = this.cacheKey(query);
    cache.delete(key);
    cache.set(key, tags);
    if (cache.size > MAX_CACHED) {
      const oldest = cache.keys().next().value;
      if (oldest !== undefined) {
        cache.delete(oldest);
      }
    }
  }

  /** Consider queries to be the same when they only differ in case or spacing. */
  private cacheKey(query: string): string {
    return `${this.url} ${query.trim().toLowerCase().replace(/\s+/g, " ")}`;
  }
}
