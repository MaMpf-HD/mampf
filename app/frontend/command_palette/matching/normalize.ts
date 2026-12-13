import type { ItemText } from "../types";

/** Lowercase, "ß" as "ss" and without accents ("Übungen" → "ubungen"). */
function fold(text: string): string {
  const lowercase = text.toLowerCase().replaceAll("ß", "ss");
  return lowercase.normalize("NFD").replace(/\p{Diacritic}/gu, "");
}

/**
 * Brings text into the form in which the palette compares it: folded (see
 * above) and with any punctuation as a space ("WS 24/25" → "ws 24 25").
 */
function normalize(text: string): string {
  return fold(text).replace(/[^\p{Letter}\p{Number}]+/gu, " ").trim();
}

/**
 * The letters and digits of a text in folded form, without any spaces or
 * punctuation ("LA 2" → "la2"). For each character of `compact`, `starts` and
 * `ends` hold the [start, end) offsets of the original character it came from.
 */
export type CompactOffsets = {
  compact: string;
  starts: number[];
  ends: number[];
};

export function compactWithOffsets(text: string): CompactOffsets {
  const result: CompactOffsets = { compact: "", starts: [], ends: [] };
  let offset = 0;
  for (const character of text) {
    const end = offset + character.length;
    const kept = fold(character).replace(/[^\p{Letter}\p{Number}]+/gu, "");
    for (let i = 0; i < kept.length; i++) {
      result.starts.push(offset);
      result.ends.push(end);
    }
    result.compact += kept;
    offset = end;
  }
  return result;
}

export function tokenize(text: string): string[] {
  const normalized = normalize(text);
  if (normalized === "") {
    return [];
  }
  return normalized.split(" ");
}

/**
 * Prepares a text an item is found by for matching. The compact form lets
 * "la2" match "LA 2".
 */
export function itemText(text: string): ItemText {
  const words = tokenize(text);
  return { words: words, compact: words.join("") };
}
