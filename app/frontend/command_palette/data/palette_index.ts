import { itemText } from "../matching/normalize";
import {
  globalResult, lecturePageResult, lectureResult, parseResultId, tagResult,
} from "../results";
import type {
  GlobalItem, IndexedDestination, IndexedGlobal, IndexedLecture, IndexedRecent,
  LectureEntry, PaletteIndex, PaletteResult,
} from "../types";
import type { PaletteData } from "./palette_data";
import type { RecentEntry } from "./recent_results";

/**
 * Builds the index of what the command palette can search through:
 * first the user's lectures, then the rest of the catalog.
 */
export function buildIndex(
  data: PaletteData, recent: RecentEntry[], actions: GlobalItem[],
): PaletteIndex {
  const myIds = new Set(data.user.lectures.map(lecture => lecture.id));
  const catalogOnly = data.catalog.filter(lecture => !myIds.has(lecture.id));

  const index: PaletteIndex = {
    lectures: [
      ...data.user.lectures.map(lecture => indexLecture(lecture, true)),
      ...catalogOnly.map(lecture => indexLecture(lecture, false)),
    ],
    destinations: new Map(data.user.destinations.map((info) => {
      const indexed: IndexedDestination = {
        info: info,
        texts: [itemText(info.label)],
        keywords: info.keywords.map(itemText),
      };
      return [info.key, indexed];
    })),
    globals: data.user.globals.map(indexGlobal),
    actions: actions.map(indexGlobal),
    recent: [],
  };
  index.recent = resolveRecent(recent, index).map(indexRecent);
  return index;
}

/**
 * Check the stored recent ids against the current index to get rid of those
 * that are no longer reachable (e.g. a lecture the user has left in the meantime).
 */
function resolveRecent(
  entries: RecentEntry[], index: PaletteIndex,
): PaletteResult<"recent">[] {
  const lectures = new Map(index.lectures.map(indexed => [indexed.lecture.id, indexed]));
  const results: PaletteResult<"recent">[] = [];

  for (const { id, snapshot } of entries) {
    const { kind, key, destinationKey } = parseResultId(id);
    if (kind === "tag") {
      if (snapshot) {
        const { label, path } = snapshot;
        results.push(tagResult({ id: Number(key), title: label, path }, "recent", 0));
      }
      continue;
    }
    if (kind === "global") {
      const global = index.globals.find(indexed => indexed.item.key === key);
      if (global && global.item.method === "get") {
        results.push(globalResult(global, "recent", 0));
      }
      continue;
    }

    const indexed = kind === "lecture" ? lectures.get(Number(key)) : undefined;
    if (!indexed) {
      continue;
    }
    if (destinationKey === undefined) {
      results.push(lectureResult(indexed.lecture, "recent", 0));
      continue;
    }
    const path = indexed.lecture.destinations?.[destinationKey];
    const destination = index.destinations.get(destinationKey);
    if (path && destination) {
      results.push(lecturePageResult(indexed.lecture, destination, path, "recent", 0));
    }
  }
  return results;
}

function indexLecture(lecture: LectureEntry, mine: boolean): IndexedLecture {
  const texts = [itemText(lecture.short), itemText(lecture.title)];
  if (lecture.term) {
    texts.push(itemText(lecture.term));
  }
  return { lecture, mine, texts };
}

function indexGlobal(item: GlobalItem): IndexedGlobal {
  return {
    item: item,
    texts: [itemText(item.label)],
    keywords: item.keywords.map(itemText),
  };
}

function indexRecent(result: PaletteResult<"recent">): IndexedRecent {
  return { result, texts: [itemText(result.label), itemText(result.detail)] };
}
