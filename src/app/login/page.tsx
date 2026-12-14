import { redirect } from "next/navigation";
import { AuthShell } from "@/components/auth/AuthShell";
import { LoginForm } from "@/components/auth/LoginForm";
import { getAuth } from "@/lib/auth/session";
import { t } from "@/lib/i18n";
import { pageContext } from "@/lib/page-context";

export default async function LoginPage() {
  const [ctx, auth] = await Promise.all([pageContext(), getAuth()]);
  if (auth && (!auth.user.totpEnabled || auth.twoFactorPassed)) {
    if (auth.user.kind === "STAFF") redirect(auth.user.totpEnabled ? "/admin" : "/admin/setup-2fa");
    redirect("/dashboard");
  }
  return (
    <AuthShell locale={ctx.locale} tz={ctx.tz} brand={ctx.brand} demo={ctx.demo} title={t(ctx.locale, "auth.loginTitle")} sub={t(ctx.locale, "auth.loginSub")}>
      <LoginForm registrationOpen={ctx.settings.system.publicRegistration} />
    </AuthShell>
  );
}
