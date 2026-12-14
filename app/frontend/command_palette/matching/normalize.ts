import type { ItemForm, ItemText } from "../types";

const UMLAUT_EXPANSIONS: Record<string, string> = {
  ä: "ae", ö: "oe", ü: "ue",
};

/**
 * Lowercase, "ß" as "ss" and without accents ("Übungen" → "ubungen"). With
 * `expandUmlauts`, "ä", "ö" and "ü" become "ae", "oe" and "ue" instead
 * ("Übungen" → "uebungen"), as people without a German keyboard write them.
 */
function fold(text: string, expandUmlauts = false): string {
  let lowercase = text.normalize("NFC").toLowerCase().replaceAll("ß", "ss");
  if (expandUmlauts) {
    lowercase = lowercase.replace(/[äöü]/g, umlaut => UMLAUT_EXPANSIONS[umlaut]);
  }
  return lowercase.normalize("NFD").replace(/\p{Diacritic}/gu, "");
}

/**
 * Brings text into the form in which the palette compares it: folded (see
 * above) and with any punctuation as a space ("WS 24/25" → "ws 24 25").
 */
function normalize(text: string, expandUmlauts = false): string {
  return fold(text, expandUmlauts).replace(/[^\p{Letter}\p{Number}]+/gu, " ").trim();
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

export function compactWithOffsets(
  text: string, expandUmlauts = false,
): CompactOffsets {
  const result: CompactOffsets = { compact: "", starts: [], ends: [] };
  let offset = 0;
  for (const character of text) {
    const end = offset + character.length;
    const kept = fold(character, expandUmlauts).replace(/[^\p{Letter}\p{Number}]+/gu, "");
    for (let i = 0; i < kept.length; i++) {
      result.starts.push(offset);
      result.ends.push(end);
    }
    result.compact += kept;
    offset = end;
  }
  return result;
}

export function tokenize(text: string, expandUmlauts = false): string[] {
  const normalized = normalize(text, expandUmlauts);
  if (normalized === "") {
    return [];
  }
  return normalized.split(" ");
}

function itemForm(words: string[]): ItemForm {
  return { words: words, compact: words.join("") };
}

/**
 * Prepares a text an item is found by for matching. The compact form lets
 * "la2" match "LA 2". If the text has umlauts, it is also prepared with them
 * written out, so that "uebungen" finds "Übungen" (and "ubungen" does too).
 */
export function itemText(text: string): ItemText {
  const result: ItemText = itemForm(tokenize(text));
  const expanded = itemForm(tokenize(text, true));
  if (expanded.compact !== result.compact) {
    result.expanded = expanded;
  }
  return result;
}
