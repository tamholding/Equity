import { COMMON } from "./common";
import { APP } from "./app";
import { ADMIN } from "./admin";

export type Locale = "ar" | "en";
export const LOCALES: Locale[] = ["ar", "en"];
export const LANG_COOKIE = "fcp_lang";

const ALL = { ...COMMON, ...APP, ...ADMIN };
export type TKey = keyof typeof ALL;

export function normalizeLocale(v: string | undefined | null): Locale {
  return v === "en" ? "en" : "ar";
}

export function t(locale: Locale, key: TKey): string {
  const e = ALL[key];
  return e ? (locale === "ar" ? e[1] : e[0]) : key;
}

export const dirOf = (l: Locale) => (l === "ar" ? "rtl" : "ltr");

/** Picks the field for the locale from a bilingual record (`titleAr` / `titleEn`). */
export function pick<T extends Record<string, unknown>>(obj: T, base: string, locale: Locale): string {
  const v = obj[`${base}${locale === "ar" ? "Ar" : "En"}`];
  return typeof v === "string" ? v : "";
}

export function fmtMoney(v: string | number, currency: string, locale: Locale) {
  const n = typeof v === "string" ? Number(v) : v;
  try {
    return new Intl.NumberFormat(locale === "ar" ? "ar-EG-u-nu-latn" : "en-US", {
      style: "currency", currency, currencyDisplay: locale === "ar" ? "narrowSymbol" : "symbol", minimumFractionDigits: 2, maximumFractionDigits: 2,
    }).format(n);
  } catch {
    return `${n.toFixed(2)} ${currency}`;
  }
}

export function fmtDate(v: string | Date, locale: Locale, tz: string, withTime = true) {
  const d = typeof v === "string" ? new Date(v) : v;
  return new Intl.DateTimeFormat(locale === "ar" ? "ar-EG-u-nu-latn" : "en-GB", {
    timeZone: tz, year: "numeric", month: "short", day: "2-digit",
    ...(withTime ? { hour: "2-digit", minute: "2-digit" } : {}),
  }).format(d);
}
