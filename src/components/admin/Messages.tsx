"use client";
import { useState } from "react";
import { Mail } from "lucide-react";
import clsx from "clsx";
import { api } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { Empty } from "@/components/ui/kit";
import { Loading, PageHead, useAction, useLoad, usePerm } from "./AdminKit";

type M = { id: string; kind: string; name: string; email: string; phone: string | null; company: string | null; subject: string; message: string; status: string; createdAt: string };

export function Messages() {
  const { t, date } = useI18n();
  const can = usePerm();
  const [kind, setKind] = useState("");
  const { data, reload } = useLoad<{ items: M[] }>(`/api/v1/admin/messages${kind ? `?kind=${kind}` : ""}`, [kind]);
  const { busy, run } = useAction();
  const st = { NEW: t("adm.statusNew"), IN_PROGRESS: t("adm.statusProgress"), CLOSED: t("adm.statusClosed") } as Record<string, string>;
  return (
    <div>
      <PageHead title={t("adm.messages")}>
        {["", "SUPPORT", "PARTNER"].map((k) => (
          <button key={k} type="button" onClick={() => setKind(k)} className={clsx("rounded-full px-3 py-1.5 text-xs font-bold", kind === k ? "bg-night text-brand" : "bg-white ring-1 ring-black/10")}>
            {k === "" ? t("common.all") : k === "SUPPORT" ? t("nav.support") : t("nav.partners")}
          </button>
        ))}
      </PageHead>
      {!data ? <Loading /> : data.items.length === 0 ? <Empty text={t("common.none")} /> : (
        <ul className="space-y-3">
          {data.items.map((m) => (
            <li key={m.id} className={clsx("card p-4", m.status === "NEW" && "ring-2 ring-brand/60")}>
              <div className="flex flex-wrap items-start justify-between gap-2">
                <div>
                  <p className="font-extrabold">{m.subject} <span className="chip ms-1 bg-black/5 text-muted">{m.kind === "PARTNER" ? t("nav.partners") : t("nav.support")}</span></p>
                  <p className="text-sm text-muted">{m.name}{m.company ? ` · ${m.company}` : ""} · <a className="link" href={`mailto:${m.email}`}>{m.email}</a>{m.phone ? <span dir="ltr"> · {m.phone}</span> : null} · {date(m.createdAt)}</p>
                </div>
                <div className="flex items-center gap-2">
                  <a className="btn-outline btn-sm text-ink" href={`mailto:${m.email}?subject=${encodeURIComponent(`Re: ${m.subject}`)}`}><Mail size={14} /></a>
                  <select value={m.status} disabled={!can("messages.manage") || busy} aria-label={t("common.status")} className="input w-auto py-1.5 text-xs"
                    onChange={(e) => { const status = e.target.value; run(async () => { await api(`/api/v1/admin/messages/${m.id}`, { method: "PATCH", body: { status } }); reload(); }); }}>
                    {Object.entries(st).map(([k, v]) => <option key={k} value={k}>{v}</option>)}
                  </select>
                </div>
              </div>
              <p className="mt-3 whitespace-pre-wrap text-sm">{m.message}</p>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
