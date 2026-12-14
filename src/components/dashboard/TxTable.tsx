"use client";
import { useEffect, useMemo, useState } from "react";
import { FileSpreadsheet, FileText, Paperclip, Printer, Search } from "lucide-react";
import clsx from "clsx";
import { api } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { Empty, Modal, Spinner, StatusChip } from "@/components/ui/kit";
import { lbl, TX_LABELS, TX_SOURCE_LABELS, TX_STATUS_LABELS } from "@/lib/labels";

export type TxRow = {
  id: string; reference: string; type: string; direction: "CREDIT" | "DEBIT"; amount: string; currency: string; status: string;
  occurredAt: string; postedAt: string | null; description: string; source: string; externalReference: string | null;
  relatedReference: string | null; balanceBefore: string | null; balanceAfter: string | null; isDemo: boolean;
  documents: { id: string; originalName: string; mimeType: string }[];
  adminNotes?: string | null; rejectionReason?: string | null;
};

type F = { q: string; type: string; direction: string; from: string; to: string; sort: string };
const EMPTY: F = { q: "", type: "", direction: "", from: "", to: "", sort: "newest" };

/** Transaction history with search, filters, sort, pagination, details and exports. `base` is the account API root. */
export function TxTable({ base, currency, refreshKey = 0, actions }: {
  base: string; currency: string; refreshKey?: number; actions?: (tx: TxRow, close: () => void) => React.ReactNode;
}) {
  const { t, locale, money, date } = useI18n();
  const [f, setF] = useState<F>(EMPTY);
  const [q, setQ] = useState("");
  const [page, setPage] = useState(1);
  const [data, setData] = useState<{ total: number; pageSize: number; items: TxRow[] } | null>(null);
  const [open, setOpen] = useState<TxRow | null>(null);
  const qs = useMemo(() => new URLSearchParams(Object.entries(f).filter(([, v]) => v)).toString(), [f]);

  useEffect(() => {
    const h = setTimeout(() => setF((x) => (x.q === q ? x : { ...x, q })), 350);
    return () => clearTimeout(h);
  }, [q]);
  useEffect(() => setPage(1), [qs]);
  useEffect(() => {
    let live = true;
    setData(null);
    api<{ total: number; pageSize: number; items: TxRow[] }>(`${base}/transactions?${qs}&page=${page}&pageSize=15`)
      .then((r) => live && setData(r)).catch(() => live && setData({ total: 0, pageSize: 15, items: [] }));
    return () => { live = false; };
  }, [base, qs, page, refreshKey]);

  const pages = data ? Math.max(1, Math.ceil(data.total / data.pageSize)) : 1;
  const set = (k: keyof F) => (e: React.ChangeEvent<HTMLInputElement | HTMLSelectElement>) => setF((x) => ({ ...x, [k]: e.target.value }));
  return (
    <div className="print-area">
      <div className="no-print mb-4 flex flex-wrap items-end gap-2">
        <label className="relative min-w-52 flex-1">
          <Search size={16} className="pointer-events-none absolute inset-y-0 start-3 my-auto text-muted" />
          <input value={q} onChange={(e) => setQ(e.target.value)} placeholder={t("dash.searchTx")} aria-label={t("dash.searchTx")} className="input ps-9" />
        </label>
        <select value={f.type} onChange={set("type")} aria-label={t("common.type")} className="input w-auto">
          <option value="">{t("common.type")}: {t("common.all")}</option>
          {Object.keys(TX_LABELS).map((k) => <option key={k} value={k}>{lbl(TX_LABELS, k, locale)}</option>)}
        </select>
        <select value={f.direction} onChange={set("direction")} aria-label="+/−" className="input w-auto">
          <option value="">+ / −</option><option value="CREDIT">+</option><option value="DEBIT">−</option>
        </select>
        <input type="date" value={f.from} onChange={set("from")} aria-label={t("common.from")} className="input w-auto" />
        <input type="date" value={f.to} onChange={set("to")} aria-label={t("common.to")} className="input w-auto" />
        <select value={f.sort} onChange={set("sort")} aria-label="sort" className="input w-auto">
          <option value="newest">{t("dash.sortNewest")}</option><option value="oldest">{t("dash.sortOldest")}</option>
          <option value="amount_desc">{t("dash.sortAmountDesc")}</option><option value="amount_asc">{t("dash.sortAmountAsc")}</option>
        </select>
        <div className="flex gap-1.5">
          <a className="btn-outline btn-sm text-ink" href={`${base}/statement?format=pdf&${qs}`}><FileText size={15} />PDF</a>
          <a className="btn-outline btn-sm text-ink" href={`${base}/statement?format=xlsx&${qs}`}><FileSpreadsheet size={15} />Excel</a>
          <button type="button" className="btn-outline btn-sm text-ink" onClick={() => { const h = document.documentElement; h.classList.add("print-tx"); window.print(); setTimeout(() => h.classList.remove("print-tx"), 500); }}><Printer size={15} />{t("common.print")}</button>
        </div>
      </div>
      {!data ? <div className="grid h-40 place-items-center"><Spinner /></div> : data.items.length === 0 ? <Empty text={t("common.none")} /> : (
        <div className="overflow-x-auto rounded-[var(--radius)] border border-black/8 bg-white">
          <table className="table-x">
            <thead>
              <tr>
                <th>{t("common.date")}</th><th>{t("common.reference")}</th><th>{t("common.type")}</th><th>{t("common.description")}</th>
                <th className="text-end">{t("common.amount")}</th><th className="text-end">{t("dash.balanceAfter")}</th><th>{t("common.status")}</th>
              </tr>
            </thead>
            <tbody>
              {data.items.map((r) => (
                <tr key={r.id} className="cursor-pointer hover:bg-surface" onClick={() => setOpen(r)} tabIndex={0} onKeyDown={(e) => e.key === "Enter" && setOpen(r)}>
                  <td className="whitespace-nowrap text-xs">{date(r.occurredAt)}</td>
                  <td className="font-mono text-xs" dir="ltr">{r.reference}</td>
                  <td className="whitespace-nowrap">{lbl(TX_LABELS, r.type, locale)}</td>
                  <td className="max-w-64 truncate text-muted">{r.description}{r.documents.length > 0 && <Paperclip size={12} className="ms-1 inline" />}</td>
                  <td className={clsx("num whitespace-nowrap text-end font-bold", r.direction === "CREDIT" ? "text-profit" : "text-loss")}>
                    {r.direction === "CREDIT" ? "+" : "−"}{money(r.amount, currency)}
                  </td>
                  <td className="num whitespace-nowrap text-end">{r.balanceAfter ? money(r.balanceAfter, currency) : "—"}</td>
                  <td><StatusChip status={r.status} label={lbl(TX_STATUS_LABELS, r.status, locale)} /></td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
      {data && data.total > data.pageSize && (
        <div className="no-print mt-3 flex items-center justify-between text-sm">
          <span className="text-muted">{t("common.page")} {page} {t("common.of")} {pages} · {data.total}</span>
          <div className="flex gap-2">
            <button type="button" className="btn-outline btn-sm text-ink" disabled={page <= 1} onClick={() => setPage((p) => p - 1)}>{t("common.prev")}</button>
            <button type="button" className="btn-outline btn-sm text-ink" disabled={page >= pages} onClick={() => setPage((p) => p + 1)}>{t("common.next")}</button>
          </div>
        </div>
      )}
      <Modal open={!!open} onClose={() => setOpen(null)} title={open ? `${lbl(TX_LABELS, open.type, locale)} · ${open.reference}` : ""} labelClose={t("common.close")}>
        {open && (
          <div className="space-y-4 text-sm">
            <p className={clsx("num text-3xl font-extrabold", open.direction === "CREDIT" ? "text-profit" : "text-loss")}>
              {open.direction === "CREDIT" ? "+" : "−"}{money(open.amount, currency)}
            </p>
            <dl className="grid grid-cols-2 gap-x-4 gap-y-3">
              {([
                [t("common.status"), <StatusChip key="s" status={open.status} label={lbl(TX_STATUS_LABELS, open.status, locale)} />],
                [t("common.date"), date(open.occurredAt)],
                [t("dash.balanceBefore"), open.balanceBefore ? money(open.balanceBefore, currency) : "—"],
                [t("dash.balanceAfter"), open.balanceAfter ? money(open.balanceAfter, currency) : "—"],
                [t("dash.source"), lbl(TX_SOURCE_LABELS, open.source, locale)],
                [t("common.reference"), <span key="r" className="font-mono" dir="ltr">{open.reference}</span>],
                ...(open.externalReference ? [["Ext. ref", <span key="e" className="font-mono" dir="ltr">{open.externalReference}</span>]] : []),
                ...(open.relatedReference ? [[t("dash.relatedTo"), <span key="rel" className="font-mono" dir="ltr">{open.relatedReference}</span>]] : []),
              ] as [string, React.ReactNode][]).map(([k, v]) => (
                <div key={k}><dt className="text-xs text-muted">{k}</dt><dd className="mt-0.5 font-semibold">{v}</dd></div>
              ))}
            </dl>
            <div><p className="text-xs text-muted">{t("common.description")}</p><p className="mt-0.5">{open.description}</p></div>
            {open.adminNotes && <div><p className="text-xs text-muted">{t("adm.notes")}</p><p className="mt-0.5">{open.adminNotes}</p></div>}
            {open.rejectionReason && <p className="rounded-lg bg-loss/10 p-3 text-loss">{open.rejectionReason}</p>}
            {open.documents.length > 0 && (
              <ul className="space-y-1">{open.documents.map((d) => (
                <li key={d.id}><a className="link inline-flex items-center gap-1" href={`/api/v1/files/${d.id}`} target="_blank" rel="noopener"><Paperclip size={14} />{d.originalName}</a></li>
              ))}</ul>
            )}
            {actions?.(open, () => setOpen(null))}
          </div>
        )}
      </Modal>
    </div>
  );
}
