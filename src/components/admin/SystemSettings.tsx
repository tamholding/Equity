"use client";
import { api } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { Spinner } from "@/components/ui/kit";
import { Loading, PageHead, useAction, useLoad } from "./AdminKit";

type Sys = { publicRegistration: boolean; timezone: string; defaultCurrency: string; currencies: string[]; accountPrefix: string; dualApprovalThreshold: string };
type Otp = { length: number; ttlMinutes: number; resendSeconds: number; maxAttempts: number; emailSubjectAr: string; emailSubjectEn: string };
type Req = { depositReviewMinHours: number; depositReviewMaxHours: number; withdrawalReviewMinHours: number; withdrawalReviewMaxHours: number };

export function SystemSettings() {
  const { t } = useI18n();
  const { data, reload } = useLoad<{ system: Sys }>("/api/v1/admin/system");
  const { busy, run } = useAction();
  if (!data) return <Loading />;
  const s = data.system;
  return (
    <div>
      <PageHead title={t("adm.settings")} sub={t("adm.stepUpHint")} />
      <form className="card grid max-w-3xl gap-5 p-6 sm:grid-cols-2" onSubmit={(e) => {
        e.preventDefault();
        const f = new FormData(e.currentTarget);
        const body = {
          publicRegistration: f.get("publicRegistration") === "on",
          timezone: String(f.get("timezone")).trim(), defaultCurrency: String(f.get("defaultCurrency")).trim().toUpperCase(),
          currencies: String(f.get("currencies")).split(/[\s,]+/).map((c) => c.trim().toUpperCase()).filter(Boolean),
          accountPrefix: String(f.get("accountPrefix")).trim().toUpperCase(), dualApprovalThreshold: String(f.get("dualApprovalThreshold")).trim(),
        };
        run(async (code) => { await api("/api/v1/admin/system", { method: "PUT", body: { ...body, stepUpCode: code } }); reload(); });
      }}>
        <label className="flex items-start gap-3 rounded-xl bg-surface p-4 sm:col-span-2">
          <input type="checkbox" name="publicRegistration" defaultChecked={s.publicRegistration} className="mt-1 size-5 accent-[var(--c-primary-deep)]" />
          <span><span className="font-bold">{t("adm.registration")}</span><span className="block text-sm text-muted">{t("adm.registrationHint")}</span></span>
        </label>
        <label><span className="label">{t("adm.timezone")}</span><input name="timezone" defaultValue={s.timezone} required className="input" dir="ltr" list="tz-list" />
          <datalist id="tz-list">{["Asia/Qatar", "Asia/Dubai", "Asia/Riyadh", "Asia/Amman", "Africa/Cairo", "Europe/London", "UTC"].map((z) => <option key={z} value={z} />)}</datalist></label>
        <label><span className="label">{t("adm.threshold")}</span><input name="dualApprovalThreshold" defaultValue={s.dualApprovalThreshold} required pattern="\d{1,16}(\.\d{1,4})?" className="input num" dir="ltr" /></label>
        <label><span className="label">{t("adm.currencies")}</span><input name="currencies" defaultValue={s.currencies.join(", ")} required className="input" dir="ltr" /></label>
        <label><span className="label">{t("adm.defaultCurrency")}</span><input name="defaultCurrency" defaultValue={s.defaultCurrency} required maxLength={3} className="input" dir="ltr" /></label>
        <label><span className="label">{t("adm.prefix")}</span><input name="accountPrefix" defaultValue={s.accountPrefix} required pattern="[A-Za-z0-9]{2,8}" className="input" dir="ltr" /></label>
        <div className="sm:col-span-2"><button disabled={busy} className="btn-primary">{busy && <Spinner />}{t("common.save")}</button></div>
      </form>
      <FinancialSettings />
    </div>
  );
}

function FinancialSettings() {
  const { t } = useI18n();
  const { data, reload } = useLoad<{ otp: Otp; requests: Req; smtp: { configured: boolean; host: string | null } }>("/api/v1/admin/financial-settings");
  const { busy, run } = useAction();
  if (!data) return null;
  const { otp, requests, smtp } = data;
  const num = (f: FormData, k: string) => Number(f.get(k));
  return (
    <form className="card mt-6 grid max-w-3xl gap-5 p-6 sm:grid-cols-2" onSubmit={(e) => {
      e.preventDefault();
      const f = new FormData(e.currentTarget);
      const body = {
        otp: { length: num(f, "length"), ttlMinutes: num(f, "ttlMinutes"), resendSeconds: num(f, "resendSeconds"), maxAttempts: num(f, "maxAttempts"), emailSubjectAr: String(f.get("emailSubjectAr")), emailSubjectEn: String(f.get("emailSubjectEn")) },
        requests: { depositReviewMinHours: num(f, "dMin"), depositReviewMaxHours: num(f, "dMax"), withdrawalReviewMinHours: num(f, "wMin"), withdrawalReviewMaxHours: num(f, "wMax") },
      };
      run(async (code) => { await api("/api/v1/admin/financial-settings", { method: "PUT", body: { ...body, stepUpCode: code } }); reload(); });
    }}>
      <h2 className="font-extrabold sm:col-span-2">{t("adm.reviewDurations")}</h2>
      <label><span className="label">{t("adm.depositReview")} · {t("dash.min")} ({t("dash.reviewHours")})</span><input name="dMin" type="number" min={0} max={336} defaultValue={requests.depositReviewMinHours} className="input num" dir="ltr" /></label>
      <label><span className="label">{t("adm.depositReview")} · {t("dash.max")} ({t("dash.reviewHours")})</span><input name="dMax" type="number" min={1} max={336} defaultValue={requests.depositReviewMaxHours} className="input num" dir="ltr" /></label>
      <label><span className="label">{t("adm.withdrawalReview")} · {t("dash.min")} ({t("dash.reviewHours")})</span><input name="wMin" type="number" min={0} max={336} defaultValue={requests.withdrawalReviewMinHours} className="input num" dir="ltr" /></label>
      <label><span className="label">{t("adm.withdrawalReview")} · {t("dash.max")} ({t("dash.reviewHours")})</span><input name="wMax" type="number" min={1} max={336} defaultValue={requests.withdrawalReviewMaxHours} className="input num" dir="ltr" /></label>

      <h2 className="mt-2 font-extrabold sm:col-span-2">{t("adm.otpSettings")}</h2>
      <label><span className="label">{t("adm.otpLength")}</span><input name="length" type="number" min={4} max={8} defaultValue={otp.length} className="input num" dir="ltr" /></label>
      <label><span className="label">{t("adm.otpTtl")}</span><input name="ttlMinutes" type="number" min={1} max={30} defaultValue={otp.ttlMinutes} className="input num" dir="ltr" /></label>
      <label><span className="label">{t("adm.otpResend")}</span><input name="resendSeconds" type="number" min={30} max={600} defaultValue={otp.resendSeconds} className="input num" dir="ltr" /></label>
      <label><span className="label">{t("adm.otpMaxAttempts")}</span><input name="maxAttempts" type="number" min={3} max={10} defaultValue={otp.maxAttempts} className="input num" dir="ltr" /></label>
      <label className="sm:col-span-2"><span className="label">{t("adm.otpSubjectAr")}</span><input name="emailSubjectAr" required maxLength={160} defaultValue={otp.emailSubjectAr} className="input" dir="rtl" /></label>
      <label className="sm:col-span-2"><span className="label">{t("adm.otpSubjectEn")}</span><input name="emailSubjectEn" required maxLength={160} defaultValue={otp.emailSubjectEn} className="input" dir="ltr" /></label>
      <p className="text-sm sm:col-span-2"><span className="text-muted">{t("adm.smtp")}: </span><span className={smtp.configured ? "font-bold text-profit" : "font-bold text-loss"}>{smtp.configured ? `${t("adm.configured")}${smtp.host ? ` (${smtp.host})` : ""}` : t("adm.notConfigured")}</span></p>
      <div className="sm:col-span-2"><button disabled={busy} className="btn-primary">{busy && <Spinner />}{t("common.save")}</button></div>
    </form>
  );
}
