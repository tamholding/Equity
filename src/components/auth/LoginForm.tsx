"use client";
import { useState } from "react";
import { Eye, EyeOff, KeyRound, Lock, Mail } from "lucide-react";
import { api, ApiFailure } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { Spinner } from "@/components/ui/kit";

type Step = "password" | "2fa" | "forgot" | "forgot-sent";

export function PasswordInput(props: React.InputHTMLAttributes<HTMLInputElement>) {
  const { t } = useI18n();
  const [show, setShow] = useState(false);
  return (
    <div className="relative">
      <input {...props} type={show ? "text" : "password"} className="input pe-11" />
      <button type="button" onClick={() => setShow((v) => !v)} aria-label={show ? t("auth.hide") : t("auth.show")}
        className="absolute inset-y-0 end-0 grid w-11 place-items-center text-muted hover:text-ink">
        {show ? <EyeOff size={18} /> : <Eye size={18} />}
      </button>
    </div>
  );
}

export function LoginForm({ registrationOpen, onSwitchToRegister }: { registrationOpen: boolean; onSwitchToRegister?: () => void }) {
  const { t, err } = useI18n();
  const [step, setStep] = useState<Step>("password");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const [email, setEmail] = useState("");

  async function run(fn: () => Promise<void>) {
    setBusy(true);
    setError("");
    try {
      await fn();
    } catch (x) {
      setError(err(x instanceof ApiFailure ? x.code : ""));
    } finally {
      setBusy(false);
    }
  }

  const go = (next: string) => (next === "2fa" ? setStep("2fa") : window.location.assign(next));

  if (step === "2fa")
    return (
      <form className="space-y-4" onSubmit={(e) => {
        e.preventDefault();
        const code = String(new FormData(e.currentTarget).get("code") ?? "");
        run(async () => go((await api<{ next: string }>("/api/v1/auth/2fa", { body: { code } })).next));
      }}>
        <div className="flex items-center gap-3"><span className="grid size-11 place-items-center rounded-xl bg-brand/20 text-brand-deep"><KeyRound size={20} /></span>
          <div><h3 className="font-extrabold">{t("auth.twoFactorTitle")}</h3><p className="text-sm text-muted">{t("auth.twoFactorSub")}</p></div></div>
        <input name="code" required autoFocus inputMode="numeric" autoComplete="one-time-code" maxLength={12} placeholder="123456" aria-label={t("auth.code")}
          className="input text-center text-2xl font-extrabold tracking-[0.4em]" dir="ltr" />
        {error && <p role="alert" className="text-sm font-semibold text-loss">{error}</p>}
        <button disabled={busy} className="btn-primary w-full">{busy && <Spinner />}{t("auth.verify")}</button>
      </form>
    );

  if (step === "forgot" || step === "forgot-sent")
    return (
      <form className="space-y-4" onSubmit={(e) => {
        e.preventDefault();
        run(async () => {
          await api("/api/v1/auth/forgot", { body: { email } });
          setStep("forgot-sent");
        });
      }}>
        <h3 className="font-extrabold">{t("auth.forgotTitle")}</h3>
        <p className="text-sm text-muted">{t("auth.forgotSub")}</p>
        <input type="email" required value={email} onChange={(e) => setEmail(e.target.value)} placeholder={t("common.email")} aria-label={t("common.email")} className="input" dir="ltr" />
        {step === "forgot-sent" && <p className="rounded-lg bg-profit/10 p-3 text-sm font-semibold text-profit">{t("auth.forgotSent")}</p>}
        {error && <p role="alert" className="text-sm font-semibold text-loss">{error}</p>}
        <button disabled={busy} className="btn-primary w-full">{busy && <Spinner />}{t("auth.sendLink")}</button>
        <button type="button" className="link w-full text-center text-sm" onClick={() => setStep("password")}>{t("common.back")}</button>
      </form>
    );

  return (
    <form className="space-y-4" onSubmit={(e) => {
      e.preventDefault();
      const f = new FormData(e.currentTarget);
      run(async () => {
        const r = await api<{ next: string }>("/api/v1/auth/login", {
          body: { email, password: String(f.get("password") ?? ""), remember: f.get("remember") === "on" },
        });
        go(r.next);
      });
    }}>
      <label className="block">
        <span className="label">{t("common.email")}</span>
        <div className="relative"><Mail size={17} className="pointer-events-none absolute inset-y-0 start-3 my-auto text-muted" />
          <input type="email" name="email" required autoComplete="email" value={email} onChange={(e) => setEmail(e.target.value)} className="input ps-10" dir="ltr" /></div>
      </label>
      <label className="block">
        <span className="label">{t("auth.password")}</span>
        <PasswordInput name="password" required autoComplete="current-password" maxLength={200} />
      </label>
      <div className="flex items-center justify-between text-sm">
        <label className="flex items-center gap-2"><input type="checkbox" name="remember" className="size-4 accent-[var(--c-primary-deep)]" />{t("auth.remember")}</label>
        <button type="button" className="link" onClick={() => setStep("forgot")}>{t("auth.forgot")}</button>
      </div>
      {error && <p role="alert" className="text-sm font-semibold text-loss">{error}</p>}
      <button disabled={busy} className="btn-primary w-full">{busy ? <Spinner /> : <Lock size={16} />}{t("auth.signIn")}</button>
      {registrationOpen && (
        <p className="text-center text-sm text-muted">{t("auth.noAccount")}{" "}
          {onSwitchToRegister ? <button type="button" className="link" onClick={onSwitchToRegister}>{t("auth.create")}</button> : <a className="link" href="/register">{t("auth.create")}</a>}
        </p>
      )}
    </form>
  );
}
