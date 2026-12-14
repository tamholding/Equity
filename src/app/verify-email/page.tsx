import { AuthShell } from "@/components/auth/AuthShell";
import { VerifyEmail } from "@/components/auth/Forms";
import { t } from "@/lib/i18n";
import { pageContext } from "@/lib/page-context";

export default async function VerifyPage({ searchParams }: { searchParams: Promise<{ token?: string }> }) {
  const [ctx, sp] = await Promise.all([pageContext(), searchParams]);
  return (
    <AuthShell locale={ctx.locale} tz={ctx.tz} brand={ctx.brand} demo={ctx.demo} title={t(ctx.locale, "auth.verifyTitle")}>
      <VerifyEmail token={String(sp.token ?? "")} />
    </AuthShell>
  );
}
