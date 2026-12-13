import { describe, expect, it } from "vitest";
import { buildIndex } from "../data/palette_index";
import type { PaletteData } from "../data/palette_data";
import type { LectureEntry, PaletteResult } from "../types";
import { rank } from "./ranking";

const DESTINATIONS = {
  exercises: "/exercises",
  script: "/script",
};

function lecture(overrides: Partial<LectureEntry> & { id: number }): LectureEntry {
  return {
    path: `/lectures/${overrides.id}`,
    title: "Untitled",
    short: "U",
    term: null,
    term_distance: null,
    participation: "enrolled",
    destinations: DESTINATIONS,
    ...overrides,
  };
}

const data: PaletteData = {
  user: {
    globals: [
      { key: "profile", icon: "bi-person", label: "Profile", keywords: [], path: "/profile" },
    ],
    destinations: [
      {
        key: "exercises", icon: "bi-pencil", label: "Exercises",
        keywords: ["Übungen", "Übungsblätter", "exercise sheets"],
      },
      { key: "script", icon: "bi-file", label: "Script", keywords: ["Skript"] },
    ],
    lectures: [
      lecture({
        id: 1, title: "Lineare Algebra 2", short: "LA 2",
        term: "WS 24/25", term_distance: 0, pinned: true,
      }),
      lecture({
        id: 2, title: "Lineare Algebra 2", short: "LA 2",
        term: "WS 22/23", term_distance: 4,
      }),
      lecture({
        id: 3, title: "Analysis 1", short: "Ana 1",
        term: "WS 24/25", term_distance: 0,
      }),
      lecture({ id: 5, title: "Maßtheorie", short: "MT", participation: "enrolled" }),
      // Same text, different participation, listed bookmarked-first:
      lecture({ id: 6, title: "Topologie", short: "Top", participation: "bookmarked" }),
      lecture({ id: 7, title: "Topologie", short: "Top", participation: "enrolled" }),
      // Same text and participation:
      lecture({ id: 8, title: "Stochastik", short: "Stoch" }),
      lecture({ id: 9, title: "Stochastik", short: "Stoch" }),
    ],
  },
  catalog: [
    lecture({
      id: 4, title: "Algebra", short: "Algebra", term: "WS 24/25", term_distance: 0,
    }),
  ],
};

function search(query: string, recentIds: string[] = []): PaletteResult[] {
  return rank(query, buildIndex(data, recentIds));
}

function ids(query: string): string[] {
  return search(query).map(result => result.id);
}

describe("rank lectures", () => {
  it("finds a lecture by its spaced short title without the space", () => {
    expect(ids("la2").slice(0, 2)).toEqual(["lecture:1", "lecture:2"]);
  });

  it("prefers a closer term for otherwise equal lectures", () => {
    const [first, second] = search("la2");
    expect(first.score).toBeGreaterThan(second.score);
  });

  it("finds lectures with umlaut-free or ß-free queries", () => {
    expect(ids("masstheorie")).toContain("lecture:5");
    expect(ids("maßtheorie")).toContain("lecture:5");
    expect(ids("mass")).toContain("lecture:5");
  });

  it("weighs participation against term distance", () => {
    expect(ids("algebra").filter(id => id.split(":").length === 2))
      .toEqual(["lecture:1", "lecture:4", "lecture:2"]);
  });

  it("puts enrolled before bookmarked lectures of equal text", () => {
    expect(ids("topologie")).toEqual(["lecture:7", "lecture:6"]);
  });

  it("keeps the given order for exact ties", () => {
    expect(ids("stochastik")).toEqual(["lecture:8", "lecture:9"]);
  });

  it("returns nothing for a query matching nothing", () => {
    expect(ids("qqqqq")).toEqual([]);
  });
});

describe("rank numbers", () => {
  it("matches \"2\" as a whole word, not inside \"24/25\"", () => {
    const found = ids("2");
    expect(found).toContain("lecture:1");
    expect(found).not.toContain("lecture:3");
  });

  it("matches \"24\" as a term", () => {
    const found = ids("24");
    expect(found).toContain("lecture:3");
    expect(found).not.toContain("lecture:2");
  });
});

describe("rank lecture pages", () => {
  it("finds a page by lecture and page, in either order", () => {
    expect(ids("la2 exercises")[0]).toBe("lecture:1:exercises");
    expect(ids("exercises la2")[0]).toBe("lecture:1:exercises");
  });

  it("finds a page by keyword, with umlauts and separated words", () => {
    expect(ids("übungen la 2")[0]).toBe("lecture:1:exercises");
    expect(ids("ubungen la2")[0]).toBe("lecture:1:exercises");
  });

  it("does not offer pages of lectures outside the user's own", () => {
    expect(ids("algebra exercises")).not.toContain("lecture:4:exercises");
  });

  it("offers the page of the user's lectures for a bare page name", () => {
    const [first] = search("skript");
    expect(first.group).toBe("lecturePages");
    expect(first.id).toBe("lecture:1:script");
  });

  it("offers at most three lectures for a bare page name", () => {
    const pages = ids("exercises").filter(id => id.endsWith(":exercises"));
    expect(pages).toHaveLength(3);
  });
});

describe("rank misc", () => {
  it("finds pages outside of lectures", () => {
    expect(ids("profile")).toEqual(["global:profile"]);
  });

  it("returns every result at most once", () => {
    const found = ids("la2 exercises");
    expect(new Set(found).size).toBe(found.length);
  });

  it("suggests pinned lectures and recent results for an empty query", () => {
    expect(ids("")).toEqual(["lecture:1"]);
    expect(search("  ", ["global:profile", "lecture:1"]).map(result => result.id))
      .toEqual(["lecture:1", "global:profile"]);
  });

  it("ignores recent results that are no longer reachable", () => {
    expect(search("", ["lecture:99", "global:gone"])
      .map(result => result.id)).toEqual(["lecture:1"]);
  });
});
