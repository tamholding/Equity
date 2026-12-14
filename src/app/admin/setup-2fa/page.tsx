import { redirect } from "next/navigation";
import { AuthShell } from "@/components/auth/AuthShell";
import { TwoFactorSetup } from "@/components/auth/Forms";
import { getAuth } from "@/lib/auth/session";
import { t } from "@/lib/i18n";
import { pageContext } from "@/lib/page-context";

export default async function Setup2faPage() {
  const [ctx, auth] = await Promise.all([pageContext(), getAuth()]);
  if (!auth) redirect("/login");
  if (auth.user.totpEnabled) redirect(auth.twoFactorPassed ? (auth.user.kind === "STAFF" ? "/admin" : "/dashboard") : "/login");
  return (
    <AuthShell locale={ctx.locale} tz={ctx.tz} brand={ctx.brand} demo={ctx.demo} title={t(ctx.locale, "auth.setup2faTitle")} sub={t(ctx.locale, "auth.setup2faSub")}>
      <TwoFactorSetup />
    </AuthShell>
  );
}
