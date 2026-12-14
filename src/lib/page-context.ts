import { getSettings } from "./settings";
import { getLocale } from "./locale";
import { env } from "./env";

/** Common server-side data for the auth pages (brand, time zone, locale). */
export async function pageContext() {
  const [locale, s] = await Promise.all([getLocale(), getSettings()]);
  return { locale, settings: s, tz: s.system.timezone, brand: s.brand, demo: env.isDemo };
}
