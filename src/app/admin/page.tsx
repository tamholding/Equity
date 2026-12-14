import { redirect } from "next/navigation";
import { AdminApp } from "@/components/admin/AdminApp";
import { getAuth } from "@/lib/auth/session";
import { pageContext } from "@/lib/page-context";

export const metadata = { robots: { index: false, follow: false } };

export default async function AdminPage() {
  const [ctx, auth] = await Promise.all([pageContext(), getAuth()]);
  if (!auth) redirect("/login");
  if (auth.user.kind !== "STAFF") redirect("/dashboard");
  if (!auth.user.totpEnabled) redirect("/admin/setup-2fa");
  if (!auth.twoFactorPassed) redirect("/login");
  return (
    <AdminApp
      locale={ctx.locale} tz={ctx.tz} brand={ctx.brand} demoEnv={ctx.demo}
      me={{ name: auth.user.fullName, email: auth.user.email, roleAr: auth.user.roleNameAr, roleEn: auth.user.roleNameEn }}
      permissions={[...auth.permissions]} currencies={ctx.settings.system.currencies} defaultCurrency={ctx.settings.system.defaultCurrency}
    />
  );
}
