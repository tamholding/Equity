import { AuthShell } from "@/components/auth/AuthShell";
import { ResetPassword } from "@/components/auth/Forms";
import { t } from "@/lib/i18n";
import { pageContext } from "@/lib/page-context";

export default async function ResetPage({ searchParams }: { searchParams: Promise<{ token?: string }> }) {
  const [ctx, sp] = await Promise.all([pageContext(), searchParams]);
  return (
    <AuthShell locale={ctx.locale} tz={ctx.tz} brand={ctx.brand} demo={ctx.demo} title={t(ctx.locale, "auth.forgotTitle")}>
      <ResetPassword token={String(sp.token ?? "")} />
    </AuthShell>
  );
}
