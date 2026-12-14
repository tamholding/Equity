// Minimal typings for the Arabic PDF pipeline (these packages ship no types of their own).
declare module "arabic-persian-reshaper" {
  export const ArabicShaper: { convertArabic(input: string): string };
  export const PersianShaper: { convertArabic(input: string): string };
}
declare module "bidi-js" {
  interface EmbeddingLevels {
    levels: Uint8Array;
    paragraphs: { start: number; end: number; level: number }[];
  }
  interface Bidi {
    getEmbeddingLevels(text: string, baseDirection?: "ltr" | "rtl" | "auto"): EmbeddingLevels;
    getReorderedString(text: string, embeddingLevels: EmbeddingLevels, start?: number, end?: number): string;
    getReorderSegments(text: string, embeddingLevels: EmbeddingLevels, start?: number, end?: number): [number, number][];
  }
  export default function bidiFactory(): Bidi;
}
