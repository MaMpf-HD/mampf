import { describe, expect, it } from "vitest";
import { compactWithOffsets, itemText, tokenize } from "./normalize";

describe("tokenize", () => {
  it("lowercases and splits at punctuation", () => {
    expect(tokenize("WS 24/25")).toEqual(["ws", "24", "25"]);
  });

  it("removes accents and umlauts", () => {
    expect(tokenize("Übungen")).toEqual(["ubungen"]);
    expect(tokenize("Blätter")).toEqual(["blatter"]);
  });

  it("writes ß as ss", () => {
    expect(tokenize("Straße")).toEqual(["strasse"]);
  });

  it("writes umlauts as ae, oe, ue when asked to", () => {
    expect(tokenize("Übungsblätter Größe", true))
      .toEqual(["uebungsblaetter", "groesse"]);
    expect(tokenize("Café", true)).toEqual(["cafe"]);
  });

  it("returns no tokens for blank or punctuation-only input", () => {
    expect(tokenize("")).toEqual([]);
    expect(tokenize("  - / ")).toEqual([]);
  });
});

describe("itemText", () => {
  it("joins the words without spaces for the compact form", () => {
    expect(itemText("LA 2")).toEqual({ words: ["la", "2"], compact: "la2" });
  });

  it("adds a form with written-out umlauts only if there are any", () => {
    expect(itemText("Übungen").expanded)
      .toEqual({ words: ["uebungen"], compact: "uebungen" });
    expect(itemText("Straße").expanded).toBeUndefined();
  });
});

describe("compactWithOffsets", () => {
  it("maps each compact character back to the original text", () => {
    const { compact, starts, ends } = compactWithOffsets("LA 2");
    expect(compact).toBe("la2");
    expect(starts).toEqual([0, 1, 3]);
    expect(ends).toEqual([1, 2, 4]);
  });

  it("repeats the offsets of a character that expands, like ß", () => {
    const { compact, starts, ends } = compactWithOffsets("aßb");
    expect(compact).toBe("assb");
    expect(starts).toEqual([0, 1, 1, 2]);
    expect(ends).toEqual([1, 2, 2, 3]);
  });

  it("can write umlauts as ae, oe, ue", () => {
    const { compact, starts, ends } = compactWithOffsets("aüb", true);
    expect(compact).toBe("aueb");
    expect(starts).toEqual([0, 1, 1, 2]);
    expect(ends).toEqual([1, 2, 2, 3]);
  });
});
