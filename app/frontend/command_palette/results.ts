import type {
  IndexedDestination, IndexedGlobal, LectureEntry, PaletteResult, ResultGroup,
  SearchPageItem, TagHit,
} from "./types";

/** The id of searchPageResult, which is not remembered as recent. */
export const SEARCH_PAGE_ID = "search:tags";

/** The parts of a PaletteResult#id, e.g. "lecture:5:exercises". */
export interface ResultId {
  kind: string;
  key: string;
  destinationKey?: string;
}

export function parseResultId(id: string): ResultId {
  const [kind, key, destinationKey] = id.split(":");
  return { kind, key, destinationKey };
}

/** The name under which a lecture is shown, e.g. "LA 2 WS 24/25". */
function lectureName(lecture: LectureEntry): string {
  return lecture.term ? `${lecture.short} ${lecture.term}` : lecture.short;
}

export function lectureResult<Group extends ResultGroup>(
  lecture: LectureEntry, group: Group, score: number,
): PaletteResult<Group> {
  return {
    id: `lecture:${lecture.id}`,
    group: group,
    icon: "bi-journal-bookmark",
    label: lectureName(lecture),
    detail: lecture.title,
    path: lecture.path,
    method: "get",
    score: score,
  };
}

export function lecturePageResult<Group extends ResultGroup>(
  lecture: LectureEntry, destination: IndexedDestination, path: string,
  group: Group, score: number,
): PaletteResult<Group> {
  return {
    id: `lecture:${lecture.id}:${destination.info.key}`,
    group: group,
    icon: destination.info.icon,
    label: destination.info.label,
    detail: lectureName(lecture),
    path: path,
    method: "get",
    score: score,
  };
}

export function globalResult<Group extends ResultGroup>(
  indexed: IndexedGlobal, group: Group, score: number,
): PaletteResult<Group> {
  return {
    id: `global:${indexed.item.key}`,
    group: group,
    icon: indexed.item.icon,
    label: indexed.item.label,
    detail: "",
    path: indexed.item.path,
    method: indexed.item.method,
    score: score,
  };
}

export function tagResult<Group extends ResultGroup>(
  tag: TagHit, group: Group, score: number,
): PaletteResult<Group> {
  return {
    id: `tag:${tag.id}`,
    group: group,
    icon: "bi-tag",
    label: tag.title,
    detail: "",
    path: tag.path,
    method: "get",
    score: score,
  };
}

/** The search page with its tag search already run for the query. */
export function searchPageResult(item: SearchPageItem, query: string): PaletteResult<"tags"> {
  return {
    id: SEARCH_PAGE_ID,
    group: "tags",
    icon: "bi-search",
    label: item.label.replace("{query}", () => query),
    detail: item.detail,
    path: `${item.path}?${new URLSearchParams({ search: query }).toString()}`,
    method: "get",
    score: 0,
  };
}
