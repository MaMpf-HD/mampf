import { itemText } from "../matching/normalize";
import {
  globalResult, lecturePageResult, lectureResult, tagResult,
} from "../results";
import type {
  GlobalItem, IndexedDestination, IndexedGlobal, IndexedLecture, IndexedRecent,
  LectureEntry, PaletteIndex, PaletteResult, RecentTarget,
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
 * Check the stored recent targets against the current index to get rid of those
 * that are no longer reachable (e.g. a lecture the user has left in the meantime).
 */
function resolveRecent(
  entries: RecentEntry[], index: PaletteIndex,
): PaletteResult<"recent">[] {
  const lectures = new Map(index.lectures.map(indexed => [indexed.lecture.id, indexed]));
  return entries.flatMap(({ target }) => {
    const result = recentResult(target, index, lectures);
    return result ? [result] : [];
  });
}

function recentResult(
  target: RecentTarget, index: PaletteIndex, lectures: Map<number, IndexedLecture>,
): PaletteResult<"recent"> | undefined {
  switch (target.kind) {
    case "tag":
      return tagResult(target.tag, "recent", 0);
    case "global": {
      const global = index.globals.find(indexed => indexed.item.key === target.key);
      return global?.item.method === "get" ? globalResult(global, "recent", 0) : undefined;
    }
    case "lecture": {
      const indexed = lectures.get(target.lectureId);
      return indexed ? lectureResult(indexed.lecture, "recent", 0) : undefined;
    }
    case "lecturePage": {
      const indexed = lectures.get(target.lectureId);
      const path = indexed?.lecture.destinations?.[target.destinationKey];
      const destination = index.destinations.get(target.destinationKey);
      if (!indexed || !path || !destination) {
        return undefined;
      }
      return lecturePageResult(indexed.lecture, destination, path, "recent", 0);
    }
  }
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
