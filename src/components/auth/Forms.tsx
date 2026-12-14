"use client";
import { useEffect, useRef, useState } from "react";
import { CheckCircle2, XCircle } from "lucide-react";
import { api, ApiFailure } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { Spinner } from "@/components/ui/kit";
import { PasswordInput } from "./LoginForm";

function useRunner() {
  const { err } = useI18n();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const run = async (fn: () => Promise<void>) => {
    setBusy(true);
    setError("");
    try {
      await fn();
    } catch (x) {
      setError(err(x instanceof ApiFailure ? x.code : ""));
    } finally {
      setBusy(false);
    }
  };
  return { busy, error, run };
}

export function RegisterForm({ open, countries }: { open: boolean; countries: string[] }) {
  const { t } = useI18n();
  const { busy, error, run } = useRunner();
  const [done, setDone] = useState(false);
  if (!open) return <p className="rounded-lg bg-surface p-4 text-sm">{t("auth.registerClosed")}</p>;
  if (done) return <p className="flex gap-2 rounded-lg bg-profit/10 p-4 text-sm font-semibold text-profit"><CheckCircle2 className="shrink-0" size={18} />{t("auth.registered")}</p>;
  return (
    <form className="space-y-4" onSubmit={(e) => {
      e.preventDefault();
      const f = Object.fromEntries(new FormData(e.currentTarget)) as Record<string, string>;
      run(async () => {
        if (f.password !== f.confirm) throw new ApiFailure(422, "password_mismatch");
        await api("/api/v1/auth/register", { body: { fullName: f.fullName, email: f.email, phone: f.phone, country: f.country, password: f.password, accept: f.accept === "on", website: f.website } });
        setDone(true);
      });
    }}>
      <label className="block"><span className="label">{t("common.name")}</span><input name="fullName" required minLength={2} maxLength={120} autoComplete="name" className="input" /></label>
      <label className="block"><span className="label">{t("common.email")}</span><input name="email" type="email" required maxLength={200} autoComplete="email" className="input" dir="ltr" /></label>
      <div className="grid gap-4 sm:grid-cols-2">
        <label className="block"><span className="label">{t("common.phone")}</span><input name="phone" maxLength={40} autoComplete="tel" className="input" dir="ltr" /></label>
        <label className="block"><span className="label">{t("auth.country")}</span>
          {countries.length ? <select name="country" className="input"><option value="">—</option>{countries.map((c) => <option key={c}>{c}</option>)}</select>
            : <input name="country" maxLength={60} autoComplete="country-name" className="input" />}
        </label>
      </div>
      <label className="block"><span className="label">{t("auth.password")}</span><PasswordInput name="password" required minLength={10} maxLength={128} autoComplete="new-password" />
        <span className="mt-1 block text-xs text-muted">{t("auth.pwRule")}</span></label>
      <label className="block"><span className="label">{t("auth.confirmPassword")}</span><PasswordInput name="confirm" required maxLength={128} autoComplete="new-password" /></label>
      <input name="website" tabIndex={-1} autoComplete="off" className="hidden" aria-hidden />
      <label className="flex items-start gap-2 text-sm"><input type="checkbox" name="accept" required className="mt-0.5 size-4 accent-[var(--c-primary-deep)]" />{t("auth.accept")}</label>
      {error && <p role="alert" className="text-sm font-semibold text-loss">{error}</p>}
      <button disabled={busy} className="btn-primary w-full">{busy && <Spinner />}{t("auth.registerTitle")}</button>
      <p className="text-center text-sm text-muted">{t("auth.haveAccount")} <a className="link" href="/login">{t("auth.signIn")}</a></p>
    </form>
  );
}

export function VerifyEmail({ token }: { token: string }) {
  const { t } = useI18n();
  const [state, setState] = useState<"busy" | "ok" | "bad">("busy");
  const once = useRef(false);
  const { busy, error, run } = useRunner();
  const [sent, setSent] = useState(false);
  useEffect(() => {
    if (once.current) return;
    once.current = true;
    api("/api/v1/auth/verify-email", { body: { token } }).then(() => setState("ok")).catch(() => setState("bad"));
  }, [token]);
  if (state === "busy") return <Spinner />;
  if (state === "ok") return <div className="space-y-4"><p className="flex gap-2 font-semibold text-profit"><CheckCircle2 size={20} />{t("auth.verifyOk")}</p><a href="/login" className="btn-primary w-full">{t("auth.signIn")}</a></div>;
  return (
    <form className="space-y-4" onSubmit={(e) => {
      e.preventDefault();
      const email = String(new FormData(e.currentTarget).get("email"));
      run(async () => { await api("/api/v1/auth/resend-verification", { body: { email } }); setSent(true); });
    }}>
      <p className="flex gap-2 font-semibold text-loss"><XCircle size={20} />{t("auth.verifyBad")}</p>
      <input name="email" type="email" required placeholder={t("common.email")} aria-label={t("common.email")} className="input" dir="ltr" />
      {sent && <p className="text-sm text-profit">{t("common.sent")}</p>}
      {error && <p className="text-sm text-loss">{error}</p>}
      <button disabled={busy} className="btn-dark w-full">{t("auth.resend")}</button>
    </form>
  );
}

export function ResetPassword({ token }: { token: string }) {
  const { t } = useI18n();
  const { busy, error, run } = useRunner();
  const [done, setDone] = useState(false);
  if (done) return <div className="space-y-4"><p className="font-semibold text-profit">{t("auth.resetDone")}</p><a href="/login" className="btn-primary w-full">{t("auth.signIn")}</a></div>;
  return (
    <form className="space-y-4" onSubmit={(e) => {
      e.preventDefault();
      const f = Object.fromEntries(new FormData(e.currentTarget)) as Record<string, string>;
      run(async () => {
        if (f.password !== f.confirm) throw new ApiFailure(422, "password_mismatch");
        await api("/api/v1/auth/reset", { body: { token, password: f.password } });
        setDone(true);
      });
    }}>
      <label className="block"><span className="label">{t("auth.newPassword")}</span><PasswordInput name="password" required minLength={10} maxLength={128} autoComplete="new-password" />
        <span className="mt-1 block text-xs text-muted">{t("auth.pwRule")}</span></label>
      <label className="block"><span className="label">{t("auth.confirmPassword")}</span><PasswordInput name="confirm" required maxLength={128} autoComplete="new-password" /></label>
      {error && <p role="alert" className="text-sm font-semibold text-loss">{error}</p>}
      <button disabled={busy} className="btn-primary w-full">{busy && <Spinner />}{t("common.save")}</button>
    </form>
  );
}

/** Two-factor enrolment (mandatory for staff, optional for clients). */
export function TwoFactorSetup({ onDone }: { onDone?: (next: string) => void }) {
  const { t } = useI18n();
  const { busy, error, run } = useRunner();
  const [qr, setQr] = useState<{ qrDataUrl: string; secret: string } | null>(null);
  const [codes, setCodes] = useState<{ list: string[]; next: string } | null>(null);
  useEffect(() => {
    api<{ qrDataUrl: string; secret: string }>("/api/v1/me/2fa/setup", { method: "POST" }).then(setQr).catch(() => setQr(null));
  }, []);
  if (codes)
    return (
      <div className="space-y-4">
        <p className="text-sm font-semibold">{t("auth.recoveryCodes")}</p>
        <ul className="grid grid-cols-2 gap-2 rounded-xl bg-night p-4 font-mono text-sm text-brand" dir="ltr">{codes.list.map((c) => <li key={c}>{c}</li>)}</ul>
        <button type="button" className="btn-primary w-full" onClick={() => (onDone ? onDone(codes.next) : window.location.assign(codes.next))}>{t("auth.continue")}</button>
      </div>
    );
  return (
    <form className="space-y-4" onSubmit={(e) => {
      e.preventDefault();
      const code = String(new FormData(e.currentTarget).get("code"));
      run(async () => {
        const r = await api<{ recoveryCodes: string[]; next: string }>("/api/v1/me/2fa/enable", { body: { code } });
        setCodes({ list: r.recoveryCodes, next: r.next });
      });
    }}>
      {qr ? (
        <div className="flex flex-col items-center gap-3">
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={qr.qrDataUrl} alt="QR" width={200} height={200} className="rounded-xl border border-black/10" />
          <p className="text-center text-xs text-muted">{t("auth.secretKey")}: <code className="select-all break-all font-mono text-ink" dir="ltr">{qr.secret}</code></p>
        </div>
      ) : <Spinner />}
      <input name="code" required inputMode="numeric" autoComplete="one-time-code" maxLength={6} placeholder="123456" aria-label={t("auth.code")}
        className="input text-center text-2xl font-extrabold tracking-[0.4em]" dir="ltr" />
      {error && <p role="alert" className="text-sm font-semibold text-loss">{error}</p>}
      <button disabled={busy || !qr} className="btn-primary w-full">{busy && <Spinner />}{t("auth.verify")}</button>
    </form>
  );
}
