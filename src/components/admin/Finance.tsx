"use client";
import { useState } from "react";
import { Check, Paperclip, Plus, Search, Undo2, X } from "lucide-react";
import clsx from "clsx";
import { api } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { Empty, Modal, Spinner, StatusChip } from "@/components/ui/kit";
import { uploadDocs } from "@/components/dashboard/Requests";
import type { TxRow } from "@/components/dashboard/TxTable";
import { lbl, TX_LABELS, TX_SOURCE_LABELS, TX_STATUS_LABELS } from "@/lib/labels";
import { Loading, PageHead, Pager, useAction, useLoad, usePerm } from "./AdminKit";

const MANUAL = ["OPENING_BALANCE", "DEPOSIT", "WITHDRAWAL", "TRADING_PROFIT", "TRADING_LOSS", "BALANCE_CREDIT", "BALANCE_DEBIT", "BONUS", "COMMISSION", "FEE", "REFUND", "ADJUSTMENT"];
const EVIDENCE = ["DEPOSIT", "WITHDRAWAL", "TRADING_PROFIT", "TRADING_LOSS"];
export type AccLite = { id: string; accountNumber: string; currency: string; isDemo: boolean };

const localNow = () => { const d = new Date(); d.setMinutes(d.getMinutes() - d.getTimezoneOffset()); return d.toISOString().slice(0, 16); };

/** Records a documented ledger entry, or a correction linked to an existing one. */
export function RecordTx({ open, onClose, account, related, onDone }: {
  open: boolean; onClose: () => void; account: AccLite; related?: TxRow | null; onDone: () => void;
}) {
  const { t, locale, money } = useI18n();
  const { busy, run } = useAction();
  const [type, setType] = useState(related ? "ADJUSTMENT" : "DEPOSIT");
  const [key] = useState(() => crypto.randomUUID());
  const needsEvidence = !account.isDemo && EVIDENCE.includes(type);
  return (
    <Modal open={open} onClose={onClose} title={related ? `${t("adm.adjust")} · ${related.reference}` : `${t("adm.recordTx")} · ${account.accountNumber}`} wide labelClose={t("common.close")}>
      <form className="space-y-4" onSubmit={(e) => {
        e.preventDefault();
        const el = e.currentTarget;
        const f = Object.fromEntries(new FormData(el)) as Record<string, string>;
        run(async (code) => {
          const documentIds = await uploadDocs((el.elements.namedItem("docs") as HTMLInputElement).files);
          await api("/api/v1/admin/transactions", { body: {
            accountId: account.id, type, direction: type === "ADJUSTMENT" ? f.direction : undefined, amount: f.amount,
            occurredAt: new Date(f.occurredAt).toISOString(), description: f.description, externalReference: f.externalReference,
            relatedId: related?.id ?? "", reason: f.reason, adminNotes: f.adminNotes, documentIds, idempotencyKey: key, stepUpCode: code,
          } });
          onDone(); onClose();
        });
      }}>
        {related && <p className="rounded-lg bg-surface p-3 text-sm">{lbl(TX_LABELS, related.type, locale)} · <span className="num font-bold">{money(related.amount, account.currency)}</span> · {related.description}</p>}
        <div className="grid gap-4 sm:grid-cols-2">
          <label><span className="label">{t("common.type")}</span>
            <select value={type} onChange={(e) => setType(e.target.value)} className="input" disabled={!!related}>
              {MANUAL.map((k) => <option key={k} value={k}>{lbl(TX_LABELS, k, locale)}</option>)}
            </select></label>
          {type === "ADJUSTMENT" && <label><span className="label">{t("adm.direction")}</span>
            <select name="direction" className="input" required><option value="CREDIT">{t("adm.credit")}</option><option value="DEBIT">{t("adm.debit")}</option></select></label>}
          <label><span className="label">{t("common.amount")} ({account.currency})</span>
            <input name="amount" required inputMode="decimal" pattern="\d{1,16}(\.\d{1,4})?" className="input num" dir="ltr" placeholder="0.00" /></label>
          <label><span className="label">{t("adm.occurredAt")}</span><input name="occurredAt" type="datetime-local" required defaultValue={localNow()} max={localNow()} className="input" /></label>
          <label className="sm:col-span-2"><span className="label">{t("common.description")}</span><input name="description" required minLength={3} maxLength={500} className="input" /></label>
          <label><span className="label">{t("adm.externalRef")}</span><input name="externalReference" maxLength={120} required={needsEvidence && false} className="input" dir="ltr" /></label>
          <label><span className="label">{t("adm.evidence")}</span><input name="docs" type="file" multiple accept="application/pdf,image/png,image/jpeg,image/webp" className="block w-full text-sm" /></label>
          {(type === "ADJUSTMENT" || related) && <label className="sm:col-span-2"><span className="label">{t("adm.reason")}</span><input name="reason" required minLength={3} maxLength={1000} className="input" /></label>}
          <label className="sm:col-span-2"><span className="label">{t("adm.notes")}</span><textarea name="adminNotes" rows={2} maxLength={2000} className="input" /></label>
        </div>
        {needsEvidence && <p className="rounded-lg bg-amber-50 p-3 text-xs text-amber-900">{t("adm.evidenceRule")}</p>}
        <p className="text-xs text-muted">{t("adm.dualHint")} · {t("adm.stepUpHint")}</p>
        <button disabled={busy} className="btn-primary w-full">{busy && <Spinner />}{t("adm.recordTx")}</button>
      </form>
    </Modal>
  );
}

/** Approve / reject / reverse / correct buttons shown in a transaction's detail view. */
export function TxActions({ tx, account, onDone, close }: { tx: TxRow; account: AccLite; onDone: () => void; close: () => void }) {
  const { t } = useI18n();
  const can = usePerm();
  const { busy, run } = useAction();
  const [adjust, setAdjust] = useState(false);
  const act = (action: string, needReason: boolean) => {
    const reason = needReason ? window.prompt(t("adm.reasonRequired")) : "";
    if (needReason && !reason?.trim()) return;
    run(async (code) => { await api(`/api/v1/admin/transactions/${tx.id}`, { body: { action, reason, stepUpCode: code } }); onDone(); close(); });
  };
  return (
    <div className="flex flex-wrap gap-2 border-t border-black/5 pt-4">
      {tx.status === "PENDING_APPROVAL" && can("transactions.approve") && <>
        <button type="button" disabled={busy} className="btn-primary btn-sm" onClick={() => act("approve", false)}><Check size={15} />{t("adm.approve")}</button>
        <button type="button" disabled={busy} className="btn-outline btn-sm text-loss" onClick={() => act("reject", true)}><X size={15} />{t("adm.reject")}</button>
      </>}
      {tx.status === "POSTED" && tx.type !== "REVERSAL" && can("transactions.reverse") && <button type="button" disabled={busy} className="btn-outline btn-sm text-ink" onClick={() => act("reverse", true)}><Undo2 size={15} />{t("adm.reverse")}</button>}
      {tx.status === "POSTED" && can("transactions.create") && <button type="button" className="btn-outline btn-sm text-ink" onClick={() => setAdjust(true)}><Plus size={15} />{t("adm.adjust")}</button>}
      {adjust && <RecordTx open onClose={() => setAdjust(false)} account={account} related={tx} onDone={() => { onDone(); close(); }} />}
    </div>
  );
}

type GTx = TxRow & { account: { id: string; accountNumber: string; user: { id: string; fullName: string } }; createdBy: string | null; approvedBy: string | null; createdById: string | null };

function GlobalTxList({ status }: { status?: string }) {
  const { t, locale, money, date } = useI18n();
  const [q, setQ] = useState("");
  const [query, setQuery] = useState("");
  const [page, setPage] = useState(1);
  const [demo, setDemo] = useState(false);
  const [open, setOpen] = useState<GTx | null>(null);
  const url = `/api/v1/admin/transactions?page=${page}${status ? `&status=${status}` : ""}${query ? `&q=${encodeURIComponent(query)}` : ""}${demo ? "&demo=1" : ""}`;
  const { data, reload } = useLoad<{ total: number; pageSize: number; items: GTx[] }>(url, [url]);
  return (
    <div>
      <form className="mb-4 flex flex-wrap gap-2" onSubmit={(e) => { e.preventDefault(); setPage(1); setQuery(q); }}>
        <label className="relative min-w-60 flex-1"><Search size={16} className="absolute inset-y-0 start-3 my-auto text-muted" />
          <input value={q} onChange={(e) => setQ(e.target.value)} className="input ps-9" placeholder={t("common.search")} aria-label={t("common.search")} /></label>
        <label className="flex items-center gap-2 text-sm font-semibold"><input type="checkbox" checked={demo} onChange={(e) => setDemo(e.target.checked)} className="size-4" />{t("adm.includeDemo")}</label>
      </form>
      {!data ? <Loading /> : data.items.length === 0 ? <Empty text={t("common.none")} /> : (
        <div className="overflow-x-auto rounded-[var(--radius)] border border-black/8 bg-white">
          <table className="table-x">
            <thead><tr><th>{t("common.date")}</th><th>{t("common.reference")}</th><th>{t("adm.client")}</th><th>{t("common.type")}</th><th className="text-end">{t("common.amount")}</th><th>{t("adm.createdBy")}</th><th>{t("common.status")}</th></tr></thead>
            <tbody>{data.items.map((r) => (
              <tr key={r.id} className="cursor-pointer hover:bg-surface" onClick={() => setOpen(r)}>
                <td className="text-xs">{date(r.occurredAt)}</td><td className="font-mono text-xs" dir="ltr">{r.reference}</td>
                <td><a className="link" href={`#client/${r.account.user.id}`} onClick={(e) => e.stopPropagation()}>{r.account.user.fullName}</a> <span className="text-xs text-muted" dir="ltr">{r.account.accountNumber}</span></td>
                <td>{lbl(TX_LABELS, r.type, locale)}{r.isDemo && <span className="chip ms-1 bg-amber-100 text-amber-800">{t("demo.badge")}</span>}</td>
                <td className={clsx("num text-end font-bold", r.direction === "CREDIT" ? "text-profit" : "text-loss")}>{r.direction === "CREDIT" ? "+" : "−"}{money(r.amount, r.currency)}</td>
                <td className="text-xs">{r.createdBy ?? lbl(TX_SOURCE_LABELS, r.source, locale)}</td>
                <td><StatusChip status={r.status} label={lbl(TX_STATUS_LABELS, r.status, locale)} /></td>
              </tr>
            ))}</tbody>
          </table>
        </div>
      )}
      {data && <Pager page={page} total={data.total} size={data.pageSize} onPage={setPage} />}
      <Modal open={!!open} onClose={() => setOpen(null)} title={open?.reference ?? ""} labelClose={t("common.close")}>
        {open && (
          <div className="space-y-3 text-sm">
            <p className={clsx("num text-2xl font-extrabold", open.direction === "CREDIT" ? "text-profit" : "text-loss")}>{open.direction === "CREDIT" ? "+" : "−"}{money(open.amount, open.currency)}</p>
            <p>{lbl(TX_LABELS, open.type, locale)} · {open.description}</p>
            <p className="text-muted">{t("adm.createdBy")}: {open.createdBy ?? "—"} · {t("adm.approvedBy")}: {open.approvedBy ?? "—"}</p>
            {open.externalReference && <p className="font-mono text-xs" dir="ltr">{open.externalReference}</p>}
            {open.adminNotes && <p className="rounded-lg bg-surface p-2">{open.adminNotes}</p>}
            {open.documents.map((d) => <a key={d.id} className="link flex items-center gap-1" href={`/api/v1/files/${d.id}`} target="_blank" rel="noopener"><Paperclip size={14} />{d.originalName}</a>)}
            <TxActions tx={open} account={{ id: open.account.id, accountNumber: open.account.accountNumber, currency: open.currency, isDemo: open.isDemo }} onDone={reload} close={() => setOpen(null)} />
          </div>
        )}
      </Modal>
    </div>
  );
}

export function Transactions() {
  const { t } = useI18n();
  return <div><PageHead title={t("adm.transactions")} sub={t("adm.dualHint")} /><GlobalTxList /></div>;
}

export function Approvals() {
  const { t } = useI18n();
  return <div><PageHead title={t("adm.approvals")} sub={t("adm.dualHint")} /><GlobalTxList status="PENDING_APPROVAL" /></div>;
}
