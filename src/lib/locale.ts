import { cookies } from "next/headers";
import { LANG_COOKIE, Locale, normalizeLocale } from "./i18n";

export async function getLocale(): Promise<Locale> {
  const jar = await cookies();
  return normalizeLocale(jar.get(LANG_COOKIE)?.value);
}
