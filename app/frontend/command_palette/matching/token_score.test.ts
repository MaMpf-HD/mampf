import { describe, expect, it } from "vitest";
import { itemText } from "./normalize";
import { scoreQuery, ScoreTier } from "./token_score";

function score(query: string[], ...texts: string[]): number {
  return scoreQuery(query, { texts: texts.map(itemText) });
}

describe("scoreQuery tiers", () => {
  const algebra = "Lineare Algebra 2";

  it.each([
    ["linearealgebra2", ScoreTier.EXACT],
    ["line", ScoreTier.PREFIX],
    ["alg", ScoreTier.WORD_START],
    ["la2", ScoreTier.ACRONYM],
    ["neare", ScoreTier.SUBSTRING],
    ["lnalg", ScoreTier.SUBSEQUENCE],
    ["xyz", ScoreTier.NONE],
  ])("scores %s for %s", (token, tier) => {
    expect(score([token], algebra)).toBe(tier);
  });

  it("finds umlauts written as ae, oe, ue, and ß as ss", () => {
    expect(score(["uebungen"], "Übungen")).toBe(ScoreTier.EXACT);
    expect(score(["ubungen"], "Übungen")).toBe(ScoreTier.EXACT);
    expect(score(["blaetter"], "Übungsblätter")).toBe(ScoreTier.SUBSTRING);
    expect(score(["groesse"], "Größe")).toBe(ScoreTier.EXACT);
    expect(score(["strasse"], "Straße")).toBe(ScoreTier.EXACT);
  });

  it("matches a spaced text by its compact form", () => {
    expect(score(["la2"], "LA 2")).toBe(ScoreTier.EXACT);
  });

  it("ignores umlauts and ß in text and query", () => {
    expect(score(["ubungen"], "Übungen")).toBe(ScoreTier.EXACT);
    expect(score(["strasse"], "Straße")).toBe(ScoreTier.EXACT);
    expect(score(["blat"], "Übungsblätter")).toBe(ScoreTier.SUBSTRING);
  });

  it("does not try subsequences for very short words", () => {
    expect(score(["exc"], "Exercises")).toBe(ScoreTier.SUBSEQUENCE);
    expect(score(["ec"], "Exercises")).toBe(ScoreTier.NONE);
  });
});

describe("scoreQuery numbers", () => {
  it("matches a number only as a whole word", () => {
    expect(score(["2"], "LA 2")).toBe(ScoreTier.EXACT);
    expect(score(["2"], "WS 24/25")).toBe(ScoreTier.NONE);
    expect(score(["24"], "WS 24/25")).toBe(ScoreTier.EXACT);
  });

  it("does not match a number inside a longer one", () => {
    expect(score(["25"], "WS 2025")).toBe(ScoreTier.NONE);
  });
});

describe("scoreQuery with several words", () => {
  it("requires every word to match", () => {
    expect(score(["la", "xyz"], "LA 2", "WS 24/25")).toBe(ScoreTier.NONE);
  });

  it("averages the words and may use different texts", () => {
    const result = score(["la2", "ws"], "LA 2", "WS 24/25");
    expect(result).toBe((ScoreTier.EXACT + ScoreTier.EXACT) / 2);
  });

  it("scores nothing for an empty query", () => {
    expect(score([], "LA 2")).toBe(ScoreTier.NONE);
  });

  it("weighs keywords a bit lower than labels", () => {
    const label = scoreQuery(["exercises"], { texts: [itemText("Exercises")] });
    const keyword = scoreQuery(["exercises"], {
      texts: [itemText("Tasks")],
      keywords: [itemText("Exercises")],
    });
    expect(keyword).toBeGreaterThan(ScoreTier.NONE);
    expect(keyword).toBeLessThan(label);
  });
});
