"use client";
import { useState } from "react";
import { ArrowDownToLine, ArrowUpFromLine, MailCheck, MailX, Paperclip } from "lucide-react";
import clsx from "clsx";
import { api } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { Empty, Modal, Spinner, StatusChip } from "@/components/ui/kit";
import { uploadDocs } from "@/components/dashboard/Requests";
import { pick } from "@/lib/i18n";
import { lbl, REQ_STATUS_LABELS } from "@/lib/labels";
import { Loading, PageHead, useAction, useLoad, usePerm } from "./AdminKit";

type R = {
  id: string; kind: "deposit" | "withdrawal"; reference: string; amount: string; currency: string; status: string; createdAt: string;
  clientNote: string | null; infoRequest: string | null; rejectionReason: string | null; destinationDetails: string | null; completedTxId: string | null;
  method: { nameAr: string; nameEn: string } | null; documents: { id: string; originalName: string }[];
  events: { id: string; fromStatus: string | null; toStatus: string; note: string | null; createdAt: string; actorRole: string }[];
  account: { accountNumber: string; isDemo: boolean; user: { fullName: string; email: string } };
  otp: { verified: boolean; sendCount: number; attempts: number };
};
const FILTERS = ["", "PENDING", "UNDER_REVIEW", "ADDITIONAL_INFO", "SECURITY_REVIEW", "APPROVED", "COMPLETED", "REJECTED", "CANCELLED"];
const KINDS = ["", "deposit", "withdrawal"] as const;

export function RequestsAdmin() {
  const { t, locale, money, date } = useI18n();
  const can = usePerm();
  const [status, setStatus] = useState("PENDING");
  const [kind, setKind] = useState<(typeof KINDS)[number]>("");
  const [demo, setDemo] = useState(false);
  const url = `/api/v1/admin/requests?${status ? `status=${status}&` : ""}${kind ? `kind=${kind}&` : ""}${demo ? "demo=1" : ""}`;
  const { data, reload } = useLoad<{ items: R[] }>(url, [url]);
  const [openId, setOpenId] = useState<string | null>(null);
  const open = data?.items.find((r) => r.id === openId) ?? null;
  const { busy, run } = useAction();
  const act = (r: R, action: string, extra: object = {}) =>
    run(async (code) => { await api(`/api/v1/admin/requests/${r.kind}/${r.id}`, { body: { action, ...extra, stepUpCode: code } }); reload(); });

  return (
    <div>
      <PageHead title={t("adm.requests")} sub={t("dash.requestNote")} />
      <div className="mb-3 flex flex-wrap items-center gap-1.5">
        {KINDS.map((k) => (
          <button key={k || "all"} type="button" onClick={() => setKind(k)} className={clsx("inline-flex items-center gap-1 rounded-full px-3 py-1.5 text-xs font-bold", kind === k ? "bg-brand-deep text-white" : "bg-white ring-1 ring-black/10")}>
            {k === "deposit" ? <><ArrowDownToLine size={13} />{t("dash.deposit")}</> : k === "withdrawal" ? <><ArrowUpFromLine size={13} />{t("dash.withdraw")}</> : t("common.all")}
          </button>
        ))}
      </div>
      <div className="mb-4 flex flex-wrap items-center gap-1.5">
        {FILTERS.map((f) => (
          <button key={f} type="button" onClick={() => setStatus(f)} className={clsx("rounded-full px-3 py-1.5 text-xs font-bold", status === f ? "bg-night text-brand" : "bg-white ring-1 ring-black/10")}>
            {f ? lbl(REQ_STATUS_LABELS, f, locale) : t("common.all")}
          </button>
        ))}
        <label className="ms-auto flex items-center gap-2 text-sm font-semibold"><input type="checkbox" checked={demo} onChange={(e) => setDemo(e.target.checked)} className="size-4" />{t("adm.includeDemo")}</label>
      </div>
      {!data ? <Loading /> : data.items.length === 0 ? <Empty text={t("common.none")} /> : (
        <div className="overflow-x-auto rounded-[var(--radius)] border border-black/8 bg-white">
          <table className="table-x">
            <thead><tr><th>{t("common.date")}</th><th>{t("common.reference")}</th><th>{t("adm.client")}</th><th>{t("common.type")}</th><th className="text-end">{t("common.amount")}</th><th>{t("dash.method")}</th><th>{t("otp.title")}</th><th>{t("common.status")}</th></tr></thead>
            <tbody>{data.items.map((r) => (
              <tr key={r.id} className="cursor-pointer hover:bg-surface" onClick={() => setOpenId(r.id)}>
                <td className="text-xs">{date(r.createdAt)}</td><td className="font-mono text-xs" dir="ltr">{r.reference}</td>
                <td>{r.account.user.fullName}{r.account.isDemo && <span className="chip ms-1 bg-amber-100 text-amber-800">{t("demo.badge")}</span>}<span className="block text-xs text-muted" dir="ltr">{r.account.accountNumber}</span></td>
                <td>{r.kind === "deposit" ? <span className="inline-flex items-center gap-1 text-profit"><ArrowDownToLine size={14} />{t("dash.deposit")}</span> : <span className="inline-flex items-center gap-1 text-copper"><ArrowUpFromLine size={14} />{t("dash.withdraw")}</span>}</td>
                <td className="num text-end font-bold">{money(r.amount, r.currency)}</td>
                <td className="text-xs">{r.method ? pick(r.method, "name", locale) : "—"}</td>
                <td>{r.otp.verified
                  ? <span className="inline-flex items-center gap-1 text-profit" title={t("adm.otpVerified")}><MailCheck size={15} /></span>
                  : <span className="inline-flex items-center gap-1 text-muted" title={t("adm.otpPending")}><MailX size={15} /></span>}</td>
                <td><StatusChip status={r.status} label={lbl(REQ_STATUS_LABELS, r.status, locale)} /></td>
              </tr>
            ))}</tbody>
          </table>
        </div>
      )}
      <Modal open={!!open} onClose={() => setOpenId(null)} title={open ? `${open.reference} · ${open.account.user.fullName}` : ""} wide labelClose={t("common.close")}>
        {open && (
          <div className="grid gap-6 text-sm md:grid-cols-[1fr_1fr]">
            <div className="space-y-3">
              <div className="flex items-center justify-between"><p className="num text-2xl font-extrabold">{money(open.amount, open.currency)}</p><StatusChip status={open.status} label={lbl(REQ_STATUS_LABELS, open.status, locale)} /></div>
              <p><span className="text-muted">{t("dash.method")}: </span>{open.method ? pick(open.method, "name", locale) : "—"}</p>
              <p className="text-muted">{open.account.user.email} · <span dir="ltr">{open.account.accountNumber}</span></p>
              <p className={clsx("inline-flex items-center gap-1.5 rounded-lg px-3 py-1.5 text-xs font-bold", open.otp.verified ? "bg-profit/10 text-profit" : "bg-black/5 text-muted")}>
                {open.otp.verified ? <MailCheck size={14} /> : <MailX size={14} />}
                {t("otp.title")}: {open.otp.verified ? t("adm.otpVerified") : t("adm.otpPending")} · {open.otp.sendCount} {t("adm.otpSends")} · {open.otp.attempts} {t("adm.otpAttempts")}
              </p>
              {open.destinationDetails && <p className="whitespace-pre-wrap rounded-lg bg-surface p-3"><span className="block text-xs text-muted">{t("dash.destination")}</span>{open.destinationDetails}</p>}
              {open.clientNote && <p className="rounded-lg bg-surface p-3"><span className="block text-xs text-muted">{t("dash.note")}</span>{open.clientNote}</p>}
              {open.infoRequest && <p className="rounded-lg bg-amber-50 p-3 text-amber-900">{t("dash.infoRequested")}: {open.infoRequest}</p>}
              {open.rejectionReason && <p className="rounded-lg bg-loss/10 p-3 text-loss">{open.rejectionReason}</p>}
              {open.documents.map((d) => <a key={d.id} className="link flex items-center gap-1" href={`/api/v1/files/${d.id}`} target="_blank" rel="noopener"><Paperclip size={14} />{d.originalName}</a>)}
              <div>
                <p className="mb-2 text-xs font-bold uppercase text-muted">{t("adm.timeline")}</p>
                <ol className="space-y-2 border-s-2 border-brand/40 ps-4">{open.events.map((e) => (
                  <li key={e.id}><p className="font-bold">{lbl(REQ_STATUS_LABELS, e.toStatus, locale)} <span className="text-xs font-normal text-muted">· {e.actorRole} · {date(e.createdAt)}</span></p>{e.note && <p className="text-muted">{e.note}</p>}</li>
                ))}</ol>
              </div>
            </div>
            <div className="space-y-3">
              {["PENDING", "ADDITIONAL_INFO", "SECURITY_REVIEW"].includes(open.status) && can("requests.review") && <button type="button" disabled={busy} className="btn-dark w-full" onClick={() => act(open, "review")}>{t("adm.review")}</button>}
              {["UNDER_REVIEW", "SECURITY_REVIEW"].includes(open.status) && can("requests.complete") && <button type="button" disabled={busy} className="btn-primary w-full" onClick={() => act(open, "approve")}>{t("adm.approve")}</button>}
              {["PENDING", "UNDER_REVIEW", "ADDITIONAL_INFO"].includes(open.status) && can("requests.review") && (
                <button type="button" disabled={busy} className="btn-outline btn-sm w-full text-amber-700" onClick={() => {
                  const note = window.prompt(t("adm.reason"));
                  if (note !== null) act(open, "security", { note });
                }}>{t("adm.toSecurity")}</button>
              )}
              {["PENDING", "UNDER_REVIEW", "ADDITIONAL_INFO", "SECURITY_REVIEW", "APPROVED"].includes(open.status) && can("requests.review") && (
                <form className="space-y-2 rounded-xl border border-black/10 p-3" onSubmit={(e) => {
                  e.preventDefault();
                  const fd = new FormData(e.currentTarget);
                  const action = (e.nativeEvent as SubmitEvent).submitter?.getAttribute("value") ?? "reject";
                  act(open, action, { note: String(fd.get("note") ?? "") });
                }}>
                  <textarea name="note" required rows={2} maxLength={2000} className="input" placeholder={`${t("adm.requestInfo")} / ${t("adm.reason")}`} aria-label={t("adm.reason")} />
                  <div className="flex gap-2">
                    {["PENDING", "UNDER_REVIEW", "ADDITIONAL_INFO"].includes(open.status) && <button value="info" disabled={busy} className="btn-outline btn-sm flex-1 text-ink">{t("adm.requestInfo")}</button>}
                    <button value="reject" disabled={busy} className="btn-outline btn-sm flex-1 text-loss">{t("adm.reject")}</button>
                  </div>
                </form>
              )}
              {open.status === "APPROVED" && !open.completedTxId && can("requests.complete") && (
                <form className="space-y-2 rounded-xl border-2 border-brand-deep/40 bg-brand/5 p-3" onSubmit={(e) => {
                  e.preventDefault();
                  const el = e.currentTarget;
                  const fd = new FormData(el);
                  run(async (code) => {
                    const documentIds = await uploadDocs((el.elements.namedItem("docs") as HTMLInputElement).files);
                    await api(`/api/v1/admin/requests/${open.kind}/${open.id}`, { body: { action: "execute", externalReference: fd.get("ext"), note: fd.get("note"), documentIds, stepUpCode: code } });
                    reload();
                  });
                }}>
                  <p className="font-extrabold">{t("adm.execute")}</p>
                  <p className="text-xs text-muted">{t("adm.executeHint")}</p>
                  <input name="ext" maxLength={120} className="input" dir="ltr" placeholder={t("adm.externalRef")} aria-label={t("adm.externalRef")} />
                  <input name="docs" type="file" multiple accept="application/pdf,image/png,image/jpeg,image/webp" className="block w-full text-xs" />
                  <input name="note" maxLength={2000} className="input" placeholder={t("adm.notes")} aria-label={t("adm.notes")} />
                  <button disabled={busy} className="btn-primary w-full">{busy && <Spinner />}{t("adm.execute")}</button>
                </form>
              )}
              {open.completedTxId && open.status !== "COMPLETED" && <p className="rounded-lg bg-amber-50 p-3 text-xs text-amber-900">{t("adm.pendingApproval")} → <a className="link" href="#approvals">{t("adm.approvals")}</a></p>}
            </div>
          </div>
        )}
      </Modal>
    </div>
  );
}
