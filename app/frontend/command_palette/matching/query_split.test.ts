import { describe, expect, it } from "vitest";
import { splitQuery } from "./query_split";

describe("splitQuery", () => {
  it("cannot split a single word", () => {
    expect(splitQuery(["la2"])).toEqual([]);
    expect(splitQuery([])).toEqual([]);
  });

  it("offers both roles for two words", () => {
    expect(splitQuery(["la2", "exercises"])).toEqual([
      { lectureTokens: ["la2"], destinationTokens: ["exercises"] },
      { lectureTokens: ["exercises"], destinationTokens: ["la2"] },
    ]);
  });

  it("tries every split point for more words", () => {
    expect(splitQuery(["la", "2", "exercises"])).toEqual([
      { lectureTokens: ["la"], destinationTokens: ["2", "exercises"] },
      { lectureTokens: ["2", "exercises"], destinationTokens: ["la"] },
      { lectureTokens: ["la", "2"], destinationTokens: ["exercises"] },
      { lectureTokens: ["exercises"], destinationTokens: ["la", "2"] },
    ]);
  });
});
