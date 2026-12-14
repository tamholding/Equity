import { headers } from "next/headers";
import { Landing } from "@/components/landing/Landing";
import { getAuth } from "@/lib/auth/session";
import { loadSite } from "@/lib/cms";
import { env } from "@/lib/env";
import { getLocale } from "@/lib/locale";
import { themeCss } from "@/lib/theme";

export default async function Home({ searchParams }: { searchParams: Promise<{ preview?: string }> }) {
  const [locale, auth, sp, h] = await Promise.all([getLocale(), getAuth(), searchParams, headers()]);
  // Draft preview: staff with cms.view only (2FA passed).
  const preview = sp.preview === "1" && !!auth && auth.user.kind === "STAFF" && auth.twoFactorPassed && auth.permissions.has("cms.view");
  const site = await loadSite(locale, preview);
  const me = auth && (!auth.user.totpEnabled || auth.twoFactorPassed) ? { name: auth.user.fullName, kind: auth.user.kind } : null;
  return (
    <>
      {preview && <style nonce={h.get("x-nonce") ?? undefined} dangerouslySetInnerHTML={{ __html: themeCss(site.settings.theme) }} />}
      <Landing site={site} me={me} demo={env.isDemo} preview={preview} locale={locale} />
    </>
  );
}
