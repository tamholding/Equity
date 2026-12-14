// Turns logical Arabic (or mixed) text into the visual order a plain PDF renderer needs:
// 1) Arabic letters are reshaped into their correct joined (positional) forms;
// 2) the Unicode bidi algorithm reorders runs so right-to-left text reads correctly
//    while embedded Latin/numbers keep their order.
// pdf-lib draws glyphs left to right with no shaping of its own, so this is done here.
import { ArabicShaper } from "arabic-persian-reshaper";
import bidiFactory from "bidi-js";

const bidi = bidiFactory();
const ARABIC = /[؀-ۿݐ-ݿࢠ-ࣿﭐ-﷿ﹰ-﻿]/;

export const hasArabic = (s: string): boolean => ARABIC.test(s);

/** Visual-order string with joined Arabic forms. Latin-only text is returned unchanged. */
export function shapeText(s: string): string {
  if (!s || !hasArabic(s)) return s;
  const reshaped = ArabicShaper.convertArabic(s);
  const embedding = bidi.getEmbeddingLevels(reshaped, "rtl");
  return bidi.getReorderedString(reshaped, embedding);
}
