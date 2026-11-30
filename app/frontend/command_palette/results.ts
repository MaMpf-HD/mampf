import type {
  IndexedDestination, IndexedGlobal, LectureEntry, PaletteResult, ResultGroup,
  ResultTarget, SearchPageItem, TagHit,
} from "./types";

export function resultId(target: ResultTarget): string {
  switch (target.kind) {
    case "lecture":
      return `lecture:${target.lectureId}`;
    case "lecturePage":
      return `lecture:${target.lectureId}:${target.destinationKey}`;
    case "global":
      return `global:${target.key}`;
    case "tag":
      return `tag:${target.tag.id}`;
    case "searchPage":
      return "searchPage";
  }
}

/** The name under which a lecture is shown, e.g. "LA 2 WS 24/25". */
function lectureName(lecture: LectureEntry): string {
  return lecture.term ? `${lecture.short} ${lecture.term}` : lecture.short;
}

export function lectureResult<Group extends ResultGroup>(
  lecture: LectureEntry, group: Group, score: number,
): PaletteResult<Group> {
  const target: ResultTarget = { kind: "lecture", lectureId: lecture.id };
  return {
    id: resultId(target),
    target: target,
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
  const target: ResultTarget = {
    kind: "lecturePage", lectureId: lecture.id, destinationKey: destination.info.key,
  };
  return {
    id: resultId(target),
    target: target,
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
  const target: ResultTarget = { kind: "global", key: indexed.item.key };
  return {
    id: resultId(target),
    target: target,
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
  const target: ResultTarget = { kind: "tag", tag: tag };
  return {
    id: resultId(target),
    target: target,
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
  const target: ResultTarget = { kind: "searchPage" };
  return {
    id: resultId(target),
    target: target,
    group: "tags",
    icon: "bi-search",
    label: item.label.replace("{query}", () => query),
    detail: item.detail,
    path: `${item.path}?${new URLSearchParams({ search: query }).toString()}`,
    method: "get",
    score: 0,
  };
}
