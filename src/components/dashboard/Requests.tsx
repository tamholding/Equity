"use client";
import { useEffect, useMemo, useRef, useState } from "react";
import { ArrowDownToLine, ArrowUpFromLine, MailCheck, MessageSquareWarning, Paperclip, ShieldAlert } from "lucide-react";
import { api, ApiFailure } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { Empty, Modal, Spinner, StatusChip, useToast } from "@/components/ui/kit";
import { pick } from "@/lib/i18n";
import { lbl, REQ_STATUS_LABELS } from "@/lib/labels";

export type Method = {
  id: string; nameAr: string; nameEn: string; logoUrl: string | null; depositEnabled: boolean; withdrawalEnabled: boolean;
  processingTimeAr: string; processingTimeEn: string;
  minAmount: string | null; maxAmount: string | null; feeFixed: string | null; feePercent: string | null;
};
export type Review = { depositReviewMinHours: number; depositReviewMaxHours: number; withdrawalReviewMinHours: number; withdrawalReviewMaxHours: number };
export type Acct = {
  id: string; currency: string; status: string; available: string; balance: string;
  depositEnabled: boolean; withdrawalEnabled: boolean; securityReviewRequired: boolean;
  restrictionReason: string | null; restrictionUntil: string | null;
};
type Otp = { sent: boolean; length: number; maxAttempts: number; expiresAt: string; resendAfterSeconds: number };
type Req = {
  id: string; kind: "deposit" | "withdrawal"; reference: string; amount: string; currency: string; status: string; createdAt: string;
  clientNote: string | null; infoRequest: string | null; rejectionReason: string | null; destinationDetails: string | null;
  method: { nameAr: string; nameEn: string } | null; documents: { id: string; originalName: string }[];
  events: { id: string; toStatus: string; note: string | null; createdAt: string; actorRole: string }[];
};

export async function uploadDocs(files: FileList | null): Promise<string[]> {
  const ids: string[] = [];
  for (const f of Array.from(files ?? []).slice(0, 5)) {
    const fd = new FormData();
    fd.append("file", f);
    ids.push((await api<{ id: string }>("/api/v1/files", { form: fd })).id);
  }
  return ids;
}

/** Live countdown to a target ISO time, in whole seconds (0 once passed). */
function useCountdown(targetIso: string | null) {
  const [left, setLeft] = useState(0);
  useEffect(() => {
    if (!targetIso) return;
    const tick = () => setLeft(Math.max(0, Math.ceil((new Date(targetIso).getTime() - Date.now()) / 1000)));
    tick();
    const t = setInterval(tick, 1000);
    return () => clearInterval(t);
  }, [targetIso]);
  return left;
}

const dec = (s: string | null | undefined) => (s ? Number(s) : 0);

export function Requests({ account, review, methods, onChanged }: {
  account: Acct; review: Review; methods: Method[]; onChanged: () => void;
}) {
  const { t, locale, money, date, err } = useI18n();
  const toast = useToast();
  const { id: accountId, currency } = account;
  const [items, setItems] = useState<Req[] | null>(null);
  const [form, setForm] = useState<"deposit" | "withdrawal" | null>(null);
  const [open, setOpen] = useState<Req | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  // live form fields for the summary
  const [amount, setAmount] = useState("");
  const [methodId, setMethodId] = useState("");
  // OTP verification step
  const [otp, setOtp] = useState<(Otp & { kind: "deposit" | "withdrawal"; id: string; reference: string; resendAt: string }) | null>(null);

  const load = () => api<{ items: Req[] }>("/api/v1/me/requests").then((r) => setItems(r.items)).catch(() => setItems([]));
  useEffect(() => { load(); }, []);
  const available = useMemo(() => methods.filter((m) => (form === "deposit" ? m.depositEnabled : m.withdrawalEnabled)), [methods, form]);
  useEffect(() => { if (form) { setMethodId(available[0]?.id ?? ""); setAmount(""); setError(""); } }, [form]); // eslint-disable-line react-hooks/exhaustive-deps

  const method = available.find((m) => m.id === methodId) ?? null;
  const amt = Number(amount) || 0;
  const fee = method ? dec(method.feeFixed) + (amt * dec(method.feePercent)) / 100 : 0;
  const net = Math.max(0, amt - fee);
  const reviewMin = form === "deposit" ? review.depositReviewMinHours : review.withdrawalReviewMinHours;
  const reviewMax = form === "deposit" ? review.depositReviewMaxHours : review.withdrawalReviewMaxHours;
  const canDeposit = account.depositEnabled && !account.securityReviewRequired;
  const canWithdraw = account.withdrawalEnabled && !account.securityReviewRequired;

  async function run(fn: () => Promise<void>) {
    setBusy(true); setError("");
    try { await fn(); } catch (x) { setError(err(x instanceof ApiFailure ? x.code : "")); } finally { setBusy(false); }
  }

  function startOtp(kind: "deposit" | "withdrawal", id: string, reference: string, o: Otp) {
    setForm(null);
    setOtp({ ...o, kind, id, reference, resendAt: new Date(Date.now() + o.resendAfterSeconds * 1000).toISOString() });
  }

  return (
    <div>
      <div className="mb-4 flex flex-wrap gap-2">
        <button type="button" disabled={!canDeposit} className="btn-primary btn-sm" onClick={() => setForm("deposit")}><ArrowDownToLine size={16} />{t("dash.deposit")}</button>
        <button type="button" disabled={!canWithdraw} className="btn-dark btn-sm" onClick={() => setForm("withdrawal")}><ArrowUpFromLine size={16} />{t("dash.withdraw")}</button>
      </div>
      {account.status === "RESTRICTED" && <p className="mb-3 flex items-start gap-2 rounded-lg bg-loss/10 p-3 text-xs text-loss"><ShieldAlert size={16} className="mt-0.5 shrink-0" />{account.restrictionReason || t("dash.restricted")}</p>}
      {account.securityReviewRequired && <p className="mb-3 rounded-lg bg-amber-50 p-3 text-xs text-amber-800">{t("dash.securityReview")}</p>}
      {account.status === "ACTIVE" && !canDeposit && <p className="mb-2 text-xs text-muted">{t("dash.depositOff")}</p>}
      {account.status === "ACTIVE" && !canWithdraw && <p className="mb-3 text-xs text-muted">{t("dash.withdrawOff")}</p>}
      <p className="mb-4 rounded-lg bg-brand/10 p-3 text-xs text-brand-deep">{t("dash.requestNote")}</p>

      {!items ? <Spinner /> : items.length === 0 ? <Empty text={t("common.none")} /> : (
        <ul className="divide-y divide-black/5 rounded-[var(--radius)] border border-black/8 bg-white">
          {items.map((r) => (
            <li key={r.id}>
              <button type="button" onClick={() => setOpen(r)} className="flex w-full items-center gap-3 p-3 text-start hover:bg-surface">
                <span className={r.kind === "deposit" ? "grid size-9 place-items-center rounded-full bg-profit/12 text-profit" : "grid size-9 place-items-center rounded-full bg-copper/15 text-copper"}>
                  {r.kind === "deposit" ? <ArrowDownToLine size={16} /> : <ArrowUpFromLine size={16} />}
                </span>
                <span className="min-w-0 flex-1">
                  <span className="block font-bold">{r.kind === "deposit" ? t("dash.deposit") : t("dash.withdraw")} · <span className="num">{money(r.amount, r.currency)}</span></span>
                  <span className="block text-xs text-muted"><span dir="ltr" className="font-mono">{r.reference}</span> · {date(r.createdAt)}</span>
                </span>
                {r.status === "AWAITING_VERIFICATION" && <MailCheck size={18} className="text-brand-deep" aria-label={t("otp.title")} />}
                {r.infoRequest && <MessageSquareWarning size={18} className="text-amber-600" aria-label={t("dash.infoRequested")} />}
                <StatusChip status={r.status} label={lbl(REQ_STATUS_LABELS, r.status, locale)} />
              </button>
            </li>
          ))}
        </ul>
      )}

      {/* Create request */}
      <Modal open={!!form} onClose={() => setForm(null)} title={form === "deposit" ? t("dash.deposit") : t("dash.withdraw")} labelClose={t("common.close")}>
        {available.length === 0 ? <p className="text-sm text-muted">{t("dash.noMethods")}</p> : (
          <form className="space-y-4" onSubmit={(e) => {
            e.preventDefault();
            const el = e.currentTarget;
            const fd = new FormData(el);
            run(async () => {
              const documentIds = await uploadDocs((el.elements.namedItem("proof") as HTMLInputElement | null)?.files ?? null);
              const r = await api<{ id: string; reference: string; status: string; otp: Otp }>("/api/v1/me/requests", {
                body: { kind: form, accountId, amount: String(fd.get("amount")), paymentMethodId: methodId, note: String(fd.get("note") ?? ""), destination: String(fd.get("destination") ?? ""), externalReference: String(fd.get("externalReference") ?? ""), documentIds },
              });
              startOtp(form!, r.id, r.reference, r.otp);
              load(); onChanged();
            });
          }}>
            <div className="rounded-xl bg-surface p-3 text-sm">
              <div className="flex justify-between"><span className="text-muted">{t("dash.currentBalance")}</span><span className="num font-bold">{money(account.balance, currency)}</span></div>
              {form === "withdrawal" && <div className="flex justify-between"><span className="text-muted">{t("dash.available")}</span><span className="num font-bold">{money(account.available, currency)}</span></div>}
            </div>
            <label className="block"><span className="label">{t("common.amount")} ({currency})</span>
              <input name="amount" required inputMode="decimal" pattern="\d{1,16}(\.\d{1,4})?" value={amount} onChange={(e) => setAmount(e.target.value)} className="input num" dir="ltr" placeholder="0.00" /></label>
            <fieldset><legend className="label">{t("dash.method")}</legend>
              <div className="grid gap-2 sm:grid-cols-2">
                {available.map((m) => (
                  <label key={m.id} className="flex cursor-pointer items-center gap-2 rounded-xl border border-black/10 p-2.5 has-[:checked]:border-brand-deep has-[:checked]:bg-brand/10">
                    <input type="radio" name="method" value={m.id} checked={methodId === m.id} onChange={() => setMethodId(m.id)} required className="accent-[var(--c-primary-deep)]" />
                    <span className="text-sm font-bold">{pick(m, "name", locale)}<span className="block text-xs font-normal text-muted">{pick(m, "processingTime", locale)}</span></span>
                  </label>
                ))}
              </div>
            </fieldset>
            {form === "withdrawal" && <label className="block"><span className="label">{t("dash.destination")}</span>
              <textarea name="destination" required maxLength={500} rows={2} placeholder={t("dash.destinationHint")} className="input" /></label>}
            <label className="block"><span className="label">{t("dash.extRef")}</span>
              <input name="externalReference" maxLength={120} className="input" dir="ltr" /></label>
            <label className="block"><span className="label">{t("dash.note")}</span><textarea name="note" maxLength={1000} rows={2} className="input" /></label>
            {form === "deposit" && <label className="block"><span className="label">{t("dash.proof")}</span>
              <input name="proof" type="file" multiple accept="application/pdf,image/png,image/jpeg,image/webp" className="block w-full text-sm" /></label>}

            {/* Request summary */}
            <div className="rounded-xl border border-black/10 p-3 text-sm">
              <p className="mb-2 text-xs font-bold uppercase text-muted">{t("dash.summary")}</p>
              <dl className="space-y-1">
                <div className="flex justify-between"><dt className="text-muted">{t("common.amount")}</dt><dd className="num font-bold">{money(amount || "0", currency)}</dd></div>
                {method?.minAmount && <div className="flex justify-between"><dt className="text-muted">{t("dash.min")}</dt><dd className="num">{money(method.minAmount, currency)}</dd></div>}
                {method?.maxAmount && <div className="flex justify-between"><dt className="text-muted">{t("dash.max")}</dt><dd className="num">{money(method.maxAmount, currency)}</dd></div>}
                <div className="flex justify-between"><dt className="text-muted">{t("dash.fee")}</dt><dd className="num">{money(fee.toFixed(2), currency)}</dd></div>
                <div className="flex justify-between border-t border-black/5 pt-1"><dt className="font-bold">{t("dash.net")}</dt><dd className="num font-bold">{money(net.toFixed(2), currency)}</dd></div>
                <div className="flex justify-between"><dt className="text-muted">{t("dash.reviewTime")}</dt><dd>{reviewMin}–{reviewMax} {t("dash.reviewHours")}</dd></div>
              </dl>
            </div>
            <p className="text-xs text-muted">{t("dash.requestNote")}</p>
            {error && <p role="alert" className="text-sm font-semibold text-loss">{error}</p>}
            <button disabled={busy} className="btn-primary w-full">{busy && <Spinner />}{t("dash.continue")}</button>
          </form>
        )}
      </Modal>

      {/* OTP verification step */}
      <OtpModal otp={otp} onClose={() => setOtp(null)} onVerified={() => { setOtp(null); load(); onChanged(); toast("ok", t("dash.reqCreated")); }} />

      {/* Request detail */}
      <Modal open={!!open} onClose={() => { setOpen(null); setError(""); }} title={open?.reference ?? ""} labelClose={t("common.close")}>
        {open && (
          <div className="space-y-4 text-sm">
            <div className="flex items-center justify-between">
              <p className="num text-2xl font-extrabold">{money(open.amount, open.currency)}</p>
              <StatusChip status={open.status} label={lbl(REQ_STATUS_LABELS, open.status, locale)} />
            </div>
            {open.status === "AWAITING_VERIFICATION" && (
              <button type="button" className="btn-primary btn-sm w-full" onClick={() => { setOpen(null); run(async () => {
                const r = await api<{ ok: boolean; otp: Otp }>(`/api/v1/me/requests/${open.kind}/${open.id}`, { body: { action: "resend" } });
                startOtp(open.kind, open.id, open.reference, r.otp);
              }); }}><MailCheck size={16} />{t("otp.verify")}</button>
            )}
            {open.method && <p><span className="text-muted">{t("dash.method")}: </span>{pick(open.method, "name", locale)}</p>}
            {open.destinationDetails && <p className="whitespace-pre-wrap"><span className="text-muted">{t("dash.destination")} </span>{open.destinationDetails}</p>}
            {open.rejectionReason && <p className="rounded-lg bg-loss/10 p-3 text-loss">{open.rejectionReason}</p>}
            {open.documents.length > 0 && <ul>{open.documents.map((d) => <li key={d.id}><a className="link inline-flex items-center gap-1" href={`/api/v1/files/${d.id}`} target="_blank" rel="noopener"><Paperclip size={14} />{d.originalName}</a></li>)}</ul>}
            <ol className="space-y-2 border-s-2 border-brand/40 ps-4">
              {open.events.map((e) => (
                <li key={e.id}><p className="font-bold">{lbl(REQ_STATUS_LABELS, e.toStatus, locale)} <span className="text-xs font-normal text-muted">· {date(e.createdAt)}</span></p>
                  {e.note && <p className="text-muted">{e.note}</p>}</li>
              ))}
            </ol>
            {(open.infoRequest || open.status === "ADDITIONAL_INFO") && (
              <form className="space-y-2 rounded-xl bg-amber-50 p-3" onSubmit={(e) => {
                e.preventDefault();
                const el = e.currentTarget;
                run(async () => {
                  const documentIds = await uploadDocs((el.elements.namedItem("files") as HTMLInputElement).files);
                  await api(`/api/v1/me/requests/${open.kind}/${open.id}`, { body: { action: "reply", note: String(new FormData(el).get("note")), documentIds } });
                  toast("ok", t("common.sent")); setOpen(null); load();
                });
              }}>
                <p className="font-bold text-amber-800">{t("dash.infoRequested")}: <span className="font-normal">{open.infoRequest}</span></p>
                <textarea name="note" maxLength={2000} rows={2} className="input" aria-label={t("common.message")} />
                <input name="files" type="file" multiple accept="application/pdf,image/png,image/jpeg,image/webp" className="block w-full text-xs" />
                <button disabled={busy} className="btn-dark btn-sm">{t("dash.reply")}</button>
              </form>
            )}
            {error && <p role="alert" className="text-sm font-semibold text-loss">{error}</p>}
            {["AWAITING_VERIFICATION", "PENDING", "UNDER_REVIEW", "ADDITIONAL_INFO"].includes(open.status) && (
              <button type="button" disabled={busy} className="btn-outline btn-sm text-loss" onClick={() => run(async () => {
                await api(`/api/v1/me/requests/${open.kind}/${open.id}`, { body: { action: "cancel" } });
                toast("ok", t("common.saved")); setOpen(null); load(); onChanged();
              })}>{t("dash.cancelReq")}</button>
            )}
          </div>
        )}
      </Modal>
    </div>
  );
}

function OtpModal({ otp, onClose, onVerified }: {
  otp: (Otp & { kind: "deposit" | "withdrawal"; id: string; reference: string; resendAt: string }) | null;
  onClose: () => void; onVerified: () => void;
}) {
  const { t, err } = useI18n();
  const toast = useToast();
  const [code, setCode] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const [info, setInfo] = useState("");
  const [state, setState] = useState(otp);
  const inputRef = useRef<HTMLInputElement>(null);
  useEffect(() => { setState(otp); setCode(""); setError(""); setInfo(otp ? (otp.sent ? t("otp.sent") : t("otp.notSent")) : ""); }, [otp]); // eslint-disable-line react-hooks/exhaustive-deps
  const expiresLeft = useCountdown(state?.expiresAt ?? null);
  const resendLeft = useCountdown(state?.resendAt ?? null);

  if (!state) return null;
  const expired = expiresLeft <= 0;

  async function verify() {
    setBusy(true); setError("");
    try {
      await api(`/api/v1/me/requests/${state!.kind}/${state!.id}`, { body: { action: "verify", code } });
      onVerified();
    } catch (x) {
      const f = x instanceof ApiFailure ? x : null;
      const left = f?.details && typeof (f.details as { attemptsLeft?: number }).attemptsLeft === "number" ? (f.details as { attemptsLeft: number }).attemptsLeft : null;
      setError(err(f?.code ?? "") + (left !== null ? ` — ${left} ${t("otp.attemptsLeft")}` : ""));
    } finally { setBusy(false); }
  }
  async function resend() {
    setBusy(true); setError("");
    try {
      const r = await api<{ ok: boolean; otp: Otp }>(`/api/v1/me/requests/${state!.kind}/${state!.id}`, { body: { action: "resend" } });
      setState({ ...state!, ...r.otp, resendAt: new Date(Date.now() + r.otp.resendAfterSeconds * 1000).toISOString() });
      setCode(""); setInfo(r.otp.sent ? t("otp.resent") : t("otp.notSent"));
      toast("ok", t("otp.resent")); inputRef.current?.focus();
    } catch (x) { setError(err(x instanceof ApiFailure ? x.code : "")); } finally { setBusy(false); }
  }

  return (
    <Modal open={!!otp} onClose={onClose} title={t("otp.title")} labelClose={t("common.close")}>
      <div className="space-y-4">
        <p className="text-sm text-muted">{t("otp.sub")}</p>
        {info && <p className="rounded-lg bg-brand/10 p-2.5 text-xs text-brand-deep">{info}</p>}
        <p className="text-xs text-muted"><span dir="ltr" className="font-mono">{state.reference}</span></p>
        <label className="block"><span className="label">{t("otp.code")}</span>
          <input ref={inputRef} autoFocus inputMode="numeric" pattern="\d*" maxLength={state.length} value={code} dir="ltr"
            onChange={(e) => setCode(e.target.value.replace(/\D/g, "").slice(0, state.length))}
            className="input num text-center text-2xl tracking-[0.5em]" placeholder={"•".repeat(state.length)} /></label>
        <div className="flex items-center justify-between text-xs text-muted">
          <span>{expired ? t("otp.expired") : `${t("otp.expiresIn")} ${expiresLeft}${t("otp.seconds")}`}</span>
          <button type="button" disabled={busy || resendLeft > 0} className="link disabled:opacity-50" onClick={resend}>
            {resendLeft > 0 ? `${t("otp.resendIn")} ${resendLeft}${t("otp.seconds")}` : t("otp.resend")}
          </button>
        </div>
        {error && <p role="alert" className="text-sm font-semibold text-loss">{error}</p>}
        <button type="button" disabled={busy || code.length !== state.length || expired} className="btn-primary w-full" onClick={verify}>{busy && <Spinner />}{t("otp.verify")}</button>
      </div>
    </Modal>
  );
}
