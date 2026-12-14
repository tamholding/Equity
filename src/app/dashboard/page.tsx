import { redirect } from "next/navigation";
import { Dashboard } from "@/components/dashboard/Dashboard";
import { getAuth } from "@/lib/auth/session";
import { pageContext } from "@/lib/page-context";

export const metadata = { robots: { index: false, follow: false } };

export default async function DashboardPage() {
  const [ctx, auth] = await Promise.all([pageContext(), getAuth()]);
  if (!auth || (auth.user.totpEnabled && !auth.twoFactorPassed)) redirect("/login");
  if (auth.user.kind === "STAFF") redirect("/admin");
  return (
    <Dashboard
      locale={ctx.locale} tz={ctx.tz} brand={ctx.brand} demoEnv={ctx.demo}
      user={{ name: auth.user.fullName, email: auth.user.email, isDemo: auth.user.isDemo, totp: auth.user.totpEnabled }}
    />
  );
}
