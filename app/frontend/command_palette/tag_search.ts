import { RemoteSearch } from "./data/remote_search";
import { ScoreTier } from "./matching/token_score";
import { searchPageResult, tagResult } from "./results";
import type { PaletteResult, ResultGroup, SearchPageItem } from "./types";

/** Shorter queries are not sent to the server. */
const MIN_REMOTE_QUERY_LENGTH = 3;

/** The search page needs at least this many characters. */
const MIN_SEARCH_PAGE_QUERY_LENGTH = 2;

/**
 * A query whose best local result is an exact match in these groups is
 * taken as a command ("profile", "la2 exercises"), not sent to the server.
 */
const COMMAND_GROUPS = new Set<ResultGroup>(["lecturePages", "goTo", "actions"]);

export class TagSearch {
  private readonly remote: RemoteSearch;

  constructor(url: string, private readonly searchPage: SearchPageItem) {
    this.remote = new RemoteSearch(url);
  }

  /**
   * The tags found for the query so far (unless they are among the local
   * results already, e.g. as recent ones) and the search page.
   */
  results(query: string, local: PaletteResult[]): PaletteResult<"tags">[] {
    const trimmed = query.trim();
    if (trimmed.length < MIN_SEARCH_PAGE_QUERY_LENGTH) {
      return [];
    }
    const localIds = new Set(local.map(result => result.id));
    const tags = (this.remote.cached(trimmed) ?? [])
      .map(tag => tagResult(tag, "tags", 0))
      .filter(result => !localIds.has(result.id));
    return [...tags, searchPageResult(this.searchPage, trimmed)];
  }

  /**
   * Asks the server for tags once the user pauses typing, unless the query
   * is too short, looks like a command or was asked for already. Calls
   * onSettled once the server has answered (not if cancelled).
   *
   * Returns whether an answer is pending.
   */
  request(query: string, local: PaletteResult[], onSettled: () => void): boolean {
    this.remote.cancel();
    const trimmed = query.trim();
    if (trimmed.length < MIN_REMOTE_QUERY_LENGTH || isCommand(local)
      || this.remote.cached(trimmed)) {
      return false;
    }
    this.remote.schedule(trimmed, onSettled);
    return true;
  }

  cancel(): void {
    this.remote.cancel();
  }
}

function isCommand(local: PaletteResult[]): boolean {
  const best = local.at(0);
  return best !== undefined && COMMAND_GROUPS.has(best.group) && best.score >= ScoreTier.EXACT;
}
