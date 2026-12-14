"use client";
import { createContext, useContext } from "react";
import { fmtDate, fmtMoney, Locale, t, TKey } from "@/lib/i18n";
import { ERRORS } from "@/lib/i18n/errors";

type Ctx = { locale: Locale; tz: string };
const I18n = createContext<Ctx>({ locale: "ar", tz: "UTC" });

export function I18nProvider({ locale, tz, children }: Ctx & { children: React.ReactNode }) {
  return <I18n.Provider value={{ locale, tz }}>{children}</I18n.Provider>;
}

export function useI18n() {
  const { locale, tz } = useContext(I18n);
  return {
    locale,
    tz,
    t: (k: TKey) => t(locale, k),
    money: (v: string | number, cur: string) => fmtMoney(v, cur, locale),
    date: (v: string | Date, withTime = true) => fmtDate(v, locale, tz, withTime),
    /** Human message for an API error code. */
    err: (code: string) => {
      const e = ERRORS[code];
      return e ? (locale === "ar" ? e[1] : e[0]) : t(locale, "common.error");
    },
  };
}

export function switchLanguage(next: Locale) {
  document.cookie = `fcp_lang=${next}; path=/; max-age=31536000; samesite=lax`;
  window.location.reload();
}
