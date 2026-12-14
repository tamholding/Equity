"use client";
import { useState } from "react";
import { Search } from "lucide-react";
import { useI18n } from "@/components/ui/i18n";
import { Empty, Modal } from "@/components/ui/kit";
import { Loading, PageHead, Pager, useLoad } from "./AdminKit";

type A = { id: string; actorEmail: string | null; action: string; entityType: string; entityId: string | null; before: unknown; after: unknown; reason: string | null; ip: string | null; createdAt: string };
type S = { id: string; type: string; email: string | null; ip: string | null; userAgent: string | null; meta: unknown; createdAt: string };

function useSearchPaged<T>(base: string) {
  const [q, setQ] = useState("");
  const [query, setQuery] = useState("");
  const [page, setPage] = useState(1);
  const url = `${base}?page=${page}${query ? `&q=${encodeURIComponent(query)}` : ""}`;
  const { data } = useLoad<{ total: number; pageSize: number; items: T[] }>(url, [url]);
  const form = (placeholder: string) => (
    <form className="mb-4" onSubmit={(e) => { e.preventDefault(); setPage(1); setQuery(q); }}>
      <label className="relative block"><Search size={16} className="absolute inset-y-0 start-3 my-auto text-muted" />
        <input value={q} onChange={(e) => setQ(e.target.value)} placeholder={placeholder} aria-label={placeholder} className="input ps-9" /></label>
    </form>
  );
  return { data, page, setPage, form };
}

const pretty = (v: unknown) => (v === null || v === undefined ? "—" : JSON.stringify(v, null, 2));

export function AuditLog() {
  const { t, date } = useI18n();
  const { data, page, setPage, form } = useSearchPaged<A>("/api/v1/admin/audit");
  const [open, setOpen] = useState<A | null>(null);
  return (
    <div>
      <PageHead title={t("adm.audit")} sub={t("adm.auditNote")} />
      {form(`${t("adm.action")} / ${t("adm.actor")} / ID`)}
      {!data ? <Loading /> : data.items.length === 0 ? <Empty text={t("common.none")} /> : (
        <div className="overflow-x-auto rounded-[var(--radius)] border border-black/8 bg-white">
          <table className="table-x">
            <thead><tr><th>{t("common.date")}</th><th>{t("adm.actor")}</th><th>{t("adm.action")}</th><th>{t("adm.entity")}</th><th>{t("adm.reason")}</th><th>{t("adm.ip")}</th></tr></thead>
            <tbody>{data.items.map((a) => (
              <tr key={a.id} className="cursor-pointer hover:bg-surface" onClick={() => setOpen(a)}>
                <td className="text-xs">{date(a.createdAt)}</td><td className="text-xs">{a.actorEmail ?? "system"}</td><td className="font-mono text-xs">{a.action}</td>
                <td className="text-xs">{a.entityType}<span className="block font-mono text-muted">{a.entityId}</span></td><td className="max-w-56 truncate text-xs">{a.reason ?? ""}</td><td className="text-xs" dir="ltr">{a.ip}</td>
              </tr>
            ))}</tbody>
          </table>
        </div>
      )}
      {data && <Pager page={page} total={data.total} size={data.pageSize} onPage={setPage} />}
      <Modal open={!!open} onClose={() => setOpen(null)} title={open?.action ?? ""} wide labelClose={t("common.close")}>
        {open && (
          <div className="grid gap-4 text-xs md:grid-cols-2" dir="ltr">
            <div><p className="mb-1 font-bold">{t("adm.before")}</p><pre className="max-h-96 overflow-auto rounded-lg bg-surface p-3">{pretty(open.before)}</pre></div>
            <div><p className="mb-1 font-bold">{t("adm.after")}</p><pre className="max-h-96 overflow-auto rounded-lg bg-surface p-3">{pretty(open.after)}</pre></div>
          </div>
        )}
      </Modal>
    </div>
  );
}

export function SecurityLog() {
  const { t, date } = useI18n();
  const { data, page, setPage, form } = useSearchPaged<S>("/api/v1/admin/security-events");
  return (
    <div>
      <PageHead title={t("adm.security")} />
      {form(`${t("common.type")} / ${t("common.email")} / IP`)}
      {!data ? <Loading /> : data.items.length === 0 ? <Empty text={t("common.none")} /> : (
        <div className="overflow-x-auto rounded-[var(--radius)] border border-black/8 bg-white">
          <table className="table-x">
            <thead><tr><th>{t("common.date")}</th><th>{t("common.type")}</th><th>{t("common.email")}</th><th>{t("adm.ip")}</th><th>User agent</th></tr></thead>
            <tbody>{data.items.map((s) => (
              <tr key={s.id}><td className="text-xs">{date(s.createdAt)}</td>
                <td className={/FAILED|LOCKED|BLOCKED/.test(s.type) ? "font-mono text-xs font-bold text-loss" : "font-mono text-xs"}>{s.type}</td>
                <td className="text-xs">{s.email}</td><td className="text-xs" dir="ltr">{s.ip}</td><td className="max-w-72 truncate text-xs text-muted">{s.userAgent}</td></tr>
            ))}</tbody>
          </table>
        </div>
      )}
      {data && <Pager page={page} total={data.total} size={data.pageSize} onPage={setPage} />}
    </div>
  );
}
