import { AuthShell } from "@/components/auth/AuthShell";
import { RegisterForm } from "@/components/auth/Forms";
import { t } from "@/lib/i18n";
import { pageContext } from "@/lib/page-context";

export default async function RegisterPage() {
  const ctx = await pageContext();
  return (
    <AuthShell locale={ctx.locale} tz={ctx.tz} brand={ctx.brand} demo={ctx.demo} title={t(ctx.locale, "auth.registerTitle")} sub={t(ctx.locale, "auth.registerSub")}>
      <RegisterForm open={ctx.settings.system.publicRegistration} countries={ctx.settings.contact.countries} />
    </AuthShell>
  );
}
