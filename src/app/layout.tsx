import type { Metadata, Viewport } from "next";
import { headers } from "next/headers";
import "./globals.css";
import { fontVars } from "./fonts";
import { getLocale } from "@/lib/locale";
import { dirOf } from "@/lib/i18n";
import { getSettings } from "@/lib/settings";
import { themeCss } from "@/lib/theme";
import { env } from "@/lib/env";

export const dynamic = "force-dynamic";

export async function generateMetadata(): Promise<Metadata> {
  const [locale, s] = await Promise.all([getLocale(), getSettings()]);
  const ar = locale === "ar";
  const title = ar ? s.seo.titleAr : s.seo.titleEn;
  const description = ar ? s.seo.descAr : s.seo.descEn;
  return {
    metadataBase: new URL(env.appUrl),
    title: { default: title, template: `%s · ${ar ? s.brand.siteNameAr : s.brand.siteNameEn}` },
    description,
    icons: { icon: s.brand.faviconUrl || s.brand.logoUrl || "/assets/brand/logo-mark.svg" },
    openGraph: { title, description, images: s.seo.ogImageUrl ? [s.seo.ogImageUrl] : ["/assets/hero/hero-markets.svg"] },
    robots: env.appEnv === "production" ? undefined : { index: false, follow: false },
  };
}

export const viewport: Viewport = { width: "device-width", initialScale: 1, themeColor: "#1f1f1f" };

export default async function RootLayout({ children }: { children: React.ReactNode }) {
  const [locale, settings, h] = await Promise.all([getLocale(), getSettings(), headers()]);
  const nonce = h.get("x-nonce") ?? undefined;
  return (
    <html lang={locale} dir={dirOf(locale)} className={fontVars} suppressHydrationWarning>
      <head>
        <style nonce={nonce} dangerouslySetInnerHTML={{ __html: themeCss(settings.theme) }} />
      </head>
      <body>{children}</body>
    </html>
  );
}
