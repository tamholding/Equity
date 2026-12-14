"use client";
import { useEffect, useState } from "react";
import { Laptop, ShieldCheck, ShieldOff } from "lucide-react";
import { api, ApiFailure } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { Modal, Spinner, useToast } from "@/components/ui/kit";
import { PasswordInput } from "@/components/auth/LoginForm";
import { TwoFactorSetup } from "@/components/auth/Forms";

type Profile = { email: string; fullName: string; createdAt: string; totpEnabledAt: string | null; profile: null | { phone: string | null; country: string | null; city: string | null; address: string | null; nationality: string | null; kycStatus: string } };
type Session = { id: string; ip: string | null; userAgent: string | null; lastSeenAt: string; current: boolean };
type Ev = { id: string; type: string; ip: string | null; userAgent: string | null; createdAt: string };

const device = (ua: string | null) => {
  if (!ua) return "—";
  const b = /Edg\//.test(ua) ? "Edge" : /Chrome\//.test(ua) ? "Chrome" : /Firefox\//.test(ua) ? "Firefox" : /Safari\//.test(ua) ? "Safari" : "Browser";
  const o = /Windows/.test(ua) ? "Windows" : /Android/.test(ua) ? "Android" : /iPhone|iPad/.test(ua) ? "iOS" : /Mac OS/.test(ua) ? "macOS" : /Linux/.test(ua) ? "Linux" : "";
  return `${b}${o ? ` · ${o}` : ""}`;
};

export function SecurityPanel() {
  const { t, date, err } = useI18n();
  const toast = useToast();
  const [me, setMe] = useState<Profile | null>(null);
  const [sessions, setSessions] = useState<Session[]>([]);
  const [events, setEvents] = useState<Ev[]>([]);
  const [modal, setModal] = useState<"" | "enable" | "disable">("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const load = () => {
    api<{ user: Profile }>("/api/v1/me/profile").then((r) => setMe(r.user));
    api<{ sessions: Session[] }>("/api/v1/me/sessions").then((r) => setSessions(r.sessions));
    api<{ events: Ev[] }>("/api/v1/me/login-history").then((r) => setEvents(r.events));
  };
  useEffect(load, []);
  async function run(fn: () => Promise<void>) {
    setBusy(true); setError("");
    try { await fn(); } catch (x) { setError(err(x instanceof ApiFailure ? x.code : "")); } finally { setBusy(false); }
  }
  if (!me) return <Spinner />;
  const p = me.profile;
  return (
    <div className="grid gap-6 lg:grid-cols-2">
      <section className="card p-5">
        <h3 className="mb-4 font-extrabold">{t("dash.profile")}</h3>
        <form className="space-y-3" onSubmit={(e) => {
          e.preventDefault();
          const f = Object.fromEntries(new FormData(e.currentTarget)) as Record<string, string>;
          run(async () => { await api("/api/v1/me/profile", { method: "PATCH", body: f }); toast("ok", t("common.saved")); });
        }}>
          <div className="grid gap-3 sm:grid-cols-2">
            <div><span className="label">{t("common.name")}</span><p className="input bg-surface">{me.fullName}</p></div>
            <div><span className="label">{t("common.email")}</span><p className="input truncate bg-surface" dir="ltr">{me.email}</p></div>
            <label><span className="label">{t("common.phone")}</span><input name="phone" defaultValue={p?.phone ?? ""} maxLength={40} className="input" dir="ltr" /></label>
            <label><span className="label">{t("dash.city")}</span><input name="city" defaultValue={p?.city ?? ""} maxLength={80} className="input" /></label>
          </div>
          <label className="block"><span className="label">{t("dash.address")}</span><input name="address" defaultValue={p?.address ?? ""} maxLength={240} className="input" /></label>
          <p className="text-xs text-muted">{t("dash.kyc")}: <strong>{p?.kycStatus ?? "—"}</strong> · {t("dash.opened")}: {date(me.createdAt, false)}</p>
          <button disabled={busy} className="btn-dark btn-sm">{t("common.save")}</button>
        </form>
      </section>

      <section className="card p-5">
        <h3 className="mb-4 font-extrabold">{t("dash.changePassword")}</h3>
        <form className="space-y-3" onSubmit={(e) => {
          e.preventDefault();
          const el = e.currentTarget;
          const f = Object.fromEntries(new FormData(el)) as Record<string, string>;
          run(async () => {
            if (f.next !== f.confirm) throw new ApiFailure(422, "password_mismatch");
            await api("/api/v1/me/password", { body: { current: f.current, next: f.next } });
            el.reset(); toast("ok", t("common.saved")); load();
          });
        }}>
          <label className="block"><span className="label">{t("auth.currentPassword")}</span><PasswordInput name="current" required autoComplete="current-password" /></label>
          <label className="block"><span className="label">{t("auth.newPassword")}</span><PasswordInput name="next" required minLength={10} autoComplete="new-password" /></label>
          <label className="block"><span className="label">{t("auth.confirmPassword")}</span><PasswordInput name="confirm" required autoComplete="new-password" /></label>
          <button disabled={busy} className="btn-dark btn-sm">{t("common.save")}</button>
        </form>
        <div className="mt-6 flex items-center justify-between rounded-xl bg-surface p-3">
          <span className="flex items-center gap-2 font-bold">{me.totpEnabledAt ? <ShieldCheck className="text-profit" /> : <ShieldOff className="text-muted" />}
            {t("dash.twoFactor")}: {me.totpEnabledAt ? t("dash.2faOn") : t("dash.2faOff")}</span>
          <button type="button" className={me.totpEnabledAt ? "btn-outline btn-sm text-loss" : "btn-primary btn-sm"} onClick={() => setModal(me.totpEnabledAt ? "disable" : "enable")}>
            {me.totpEnabledAt ? t("dash.disable2fa") : t("dash.enable2fa")}</button>
        </div>
        {error && <p role="alert" className="mt-3 text-sm font-semibold text-loss">{error}</p>}
      </section>

      <section className="card p-5">
        <h3 className="mb-3 font-extrabold">{t("dash.sessions")}</h3>
        <ul className="divide-y divide-black/5">
          {sessions.map((s) => (
            <li key={s.id} className="flex items-center gap-3 py-2.5 text-sm">
              <Laptop size={18} className="text-muted" />
              <span className="flex-1"><span className="font-bold">{device(s.userAgent)}</span>{s.current && <span className="chip ms-2 bg-brand/20 text-brand-deep">{t("dash.thisDevice")}</span>}
                <span className="block text-xs text-muted" dir="ltr">{s.ip} · {date(s.lastSeenAt)}</span></span>
              {!s.current && <button type="button" className="btn-outline btn-sm text-ink" onClick={() => run(async () => { await api(`/api/v1/me/sessions/${s.id}`, { method: "DELETE" }); load(); })}>{t("dash.revoke")}</button>}
            </li>
          ))}
        </ul>
      </section>

      <section className="card p-5">
        <h3 className="mb-3 font-extrabold">{t("dash.loginHistory")}</h3>
        <ul className="max-h-72 space-y-1.5 overflow-y-auto text-sm">
          {events.map((e) => (
            <li key={e.id} className="flex justify-between gap-3 rounded-lg px-2 py-1.5 odd:bg-surface">
              <span className={/FAILED|LOCKED/.test(e.type) ? "font-bold text-loss" : "font-bold"}>{e.type.replaceAll("_", " ").toLowerCase()}</span>
              <span className="text-xs text-muted" dir="ltr">{e.ip} · {device(e.userAgent)} · {date(e.createdAt)}</span>
            </li>
          ))}
        </ul>
      </section>

      <Modal open={modal === "enable"} onClose={() => { setModal(""); load(); }} title={t("auth.setup2faTitle")} labelClose={t("common.close")}>
        <TwoFactorSetup onDone={() => { setModal(""); load(); }} />
      </Modal>
      <Modal open={modal === "disable"} onClose={() => setModal("")} title={t("dash.disable2fa")} labelClose={t("common.close")}>
        <form className="space-y-3" onSubmit={(e) => {
          e.preventDefault();
          const f = Object.fromEntries(new FormData(e.currentTarget)) as Record<string, string>;
          run(async () => { await api("/api/v1/me/2fa/disable", { body: f }); setModal(""); load(); });
        }}>
          <label className="block"><span className="label">{t("auth.password")}</span><PasswordInput name="password" required /></label>
          <label className="block"><span className="label">{t("auth.code")}</span><input name="code" required inputMode="numeric" maxLength={6} className="input" dir="ltr" /></label>
          {error && <p className="text-sm text-loss">{error}</p>}
          <button disabled={busy} className="btn-dark w-full">{t("common.confirm")}</button>
        </form>
      </Modal>
    </div>
  );
}
