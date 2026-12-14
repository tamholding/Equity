"use client";
import { useState } from "react";
import { Plus, Trash2 } from "lucide-react";
import clsx from "clsx";
import { api } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { Empty, Modal, Spinner } from "@/components/ui/kit";
import { ImageField, Loading, useAction, useLoad, usePerm } from "./AdminKit";

type Kind = "text" | "long" | "bool" | "image" | "url" | "num" | "date" | "list" | string[];
type F = [name: string, kind: Kind];
const AV = ["AVAILABLE", "COMING_SOON", "UNAVAILABLE"];

// Client-side mirror of the server's zod schemas (src/lib/cms-admin.ts); the server stays the authority.
const DEFS: Record<string, { title: [string, string]; label: (r: Row) => string; fields: F[] }> = {
  products: { title: ["Products", "المنتجات"], label: (r) => `${r.nameAr} · ${r.nameEn}`, fields: [["slug", "text"], ["icon", "text"], ["imageUrl", "image"], ["nameAr", "text"], ["nameEn", "text"], ["shortAr", "long"], ["shortEn", "long"], ["detailAr", "long"], ["detailEn", "long"], ["availability", AV], ["sortOrder", "num"], ["isActive", "bool"]] },
  platforms: { title: ["Platforms", "المنصات"], label: (r) => `${r.nameAr} · ${r.nameEn}`, fields: [["slug", "text"], ["nameAr", "text"], ["nameEn", "text"], ["descAr", "long"], ["descEn", "long"], ["featuresAr", "list"], ["featuresEn", "list"], ["imageUrl", "image"], ["url", "url"], ["availability", AV], ["isIntegrated", "bool"], ["sortOrder", "num"], ["isActive", "bool"]] },
  payments: { title: ["Payment methods", "طرق الدفع"], label: (r) => `${r.nameAr} · ${r.nameEn}`, fields: [["key", "text"], ["nameAr", "text"], ["nameEn", "text"], ["kind", ["CARD", "WALLET", "BANK", "CRYPTO", "OTHER"]], ["descAr", "long"], ["descEn", "long"], ["logoUrl", "image"], ["processingTimeAr", "text"], ["processingTimeEn", "text"], ["isIntegrated", "bool"], ["depositEnabled", "bool"], ["withdrawalEnabled", "bool"], ["sortOrder", "num"], ["isActive", "bool"]] },
  promotions: { title: ["Promotions", "العروض"], label: (r) => `${r.titleAr} · ${r.titleEn}`, fields: [["titleAr", "text"], ["titleEn", "text"], ["descAr", "long"], ["descEn", "long"], ["termsAr", "long"], ["termsEn", "long"], ["imageUrl", "image"], ["bonusPercent", "text"], ["ctaUrl", "url"], ["startsAt", "date"], ["endsAt", "date"], ["isAuthorized", "bool"], ["isActive", "bool"], ["sortOrder", "num"]] },
  articles: { title: ["News & education", "الأخبار والتعليم"], label: (r) => `${r.titleAr} · ${r.titleEn}`, fields: [["slug", "text"], ["kind", ["NEWS", "EDUCATION"]], ["category", "text"], ["titleAr", "text"], ["titleEn", "text"], ["excerptAr", "long"], ["excerptEn", "long"], ["bodyAr", "long"], ["bodyEn", "long"], ["imageUrl", "image"], ["videoUrl", "url"], ["sourceUrl", "url"], ["publishedAt", "date"], ["isPublished", "bool"], ["sortOrder", "num"]] },
  legal: { title: ["Legal pages", "الصفحات القانونية"], label: (r) => `${r.titleAr} · ${r.titleEn}`, fields: [["slug", "text"], ["titleAr", "text"], ["titleEn", "text"], ["bodyAr", "long"], ["bodyEn", "long"], ["version", "text"], ["isPublished", "bool"]] },
  faqs: { title: ["FAQ", "الأسئلة الشائعة"], label: (r) => String(r.questionAr), fields: [["questionAr", "text"], ["questionEn", "text"], ["answerAr", "long"], ["answerEn", "long"], ["category", "text"], ["sortOrder", "num"], ["isActive", "bool"]] },
  social: { title: ["Social links", "روابط التواصل"], label: (r) => `${r.platform} · ${r.url}`, fields: [["platform", "text"], ["url", "url"], ["sortOrder", "num"], ["isActive", "bool"]] },
};

type Row = Record<string, unknown> & { id: string };
const blank = (fields: F[]): Row => ({ id: "", ...Object.fromEntries(fields.map(([n, k]) => [n, k === "bool" ? false : k === "num" ? 0 : k === "list" ? [] : Array.isArray(k) ? k[0] : k === "date" && n === "publishedAt" ? new Date().toISOString() : ""])) });
const toLocal = (v: unknown) => { if (!v) return ""; const d = new Date(String(v)); if (Number.isNaN(+d)) return ""; d.setMinutes(d.getMinutes() - d.getTimezoneOffset()); return d.toISOString().slice(0, 16); };

export function Collections() {
  const { locale } = useI18n();
  const [col, setCol] = useState("products");
  return (
    <div className="grid gap-5 lg:grid-cols-[220px_1fr]">
      <nav className="flex flex-wrap gap-1 lg:flex-col">
        {Object.entries(DEFS).map(([k, d]) => (
          <button key={k} type="button" onClick={() => setCol(k)} className={clsx("rounded-lg px-3 py-2 text-start text-sm font-bold", col === k ? "bg-night text-brand" : "bg-white ring-1 ring-black/10 hover:bg-surface")}>{d.title[locale === "ar" ? 1 : 0]}</button>
        ))}
      </nav>
      <CollectionList key={col} col={col} />
    </div>
  );
}

function CollectionList({ col }: { col: string }) {
  const { t } = useI18n();
  const can = usePerm();
  const def = DEFS[col];
  const { data, reload } = useLoad<{ items: Row[] }>(`/api/v1/admin/cms/${col}`, [col]);
  const { busy, run } = useAction();
  const [edit, setEdit] = useState<Row | null>(null);
  if (!data) return <Loading />;
  return (
    <div>
      {can("cms.edit") && col !== "payments" && <button type="button" className="btn-primary btn-sm mb-3" onClick={() => setEdit(blank(def.fields))}><Plus size={15} />{t("common.add")}</button>}
      {data.items.length === 0 ? <Empty text={t("common.none")} /> : (
        <ul className="space-y-2">
          {data.items.map((r) => {
            const on = (r.isActive ?? r.isPublished) as boolean | undefined;
            return (
              <li key={r.id} className={clsx("card flex flex-wrap items-center gap-3 p-3", on === false && "opacity-60")}>
                <span className="min-w-0 flex-1 truncate font-bold">{def.label(r)}</span>
                {on !== undefined && <span className={clsx("chip", on ? "bg-profit/12 text-profit" : "bg-black/5 text-muted")}>{on ? t("adm.visible") : t("adm.hidden")}</span>}
                {col === "payments" && <span className="chip bg-black/5 text-muted">{r.isIntegrated ? "API ✓" : "manual"}</span>}
                {can("cms.edit") && <button type="button" className="btn-dark btn-sm" onClick={() => setEdit(r)}>{t("common.edit")}</button>}
                {can("cms.publish") && col !== "payments" && <button type="button" disabled={busy} aria-label={t("common.delete")} className="btn-outline btn-sm text-loss"
                  onClick={() => window.confirm(t("common.delete")) && run(async () => { await api(`/api/v1/admin/cms/${col}/${r.id}`, { method: "DELETE" }); reload(); })}><Trash2 size={15} /></button>}
              </li>
            );
          })}
        </ul>
      )}
      {edit && <ItemEditor col={col} row={edit} onClose={() => setEdit(null)} onSaved={reload} />}
    </div>
  );
}

function ItemEditor({ col, row, onClose, onSaved }: { col: string; row: Row; onClose: () => void; onSaved: () => void }) {
  const { t } = useI18n();
  const can = usePerm();
  const { busy, run } = useAction();
  const def = DEFS[col];
  const [v, setV] = useState<Row>(row);
  const set = (k: string, x: unknown) => setV((s) => ({ ...s, [k]: x }));
  return (
    <Modal open onClose={onClose} title={row.id ? def.label(row) : t("common.add")} wide labelClose={t("common.close")}>
      <form className="grid max-h-[65vh] gap-4 overflow-y-auto pe-1 sm:grid-cols-2" onSubmit={(e) => {
        e.preventDefault();
        const body = Object.fromEntries(def.fields.map(([n, k]) => [n, k === "date" ? (v[n] ? new Date(String(v[n])).toISOString() : null) : k === "num" ? Number(v[n] ?? 0) : v[n] ?? (k === "bool" ? false : "")]));
        run(async () => {
          await api(row.id ? `/api/v1/admin/cms/${col}/${row.id}` : `/api/v1/admin/cms/${col}`, { method: row.id ? "PATCH" : "POST", body });
          onSaved(); onClose();
        });
      }}>
        {def.fields.map(([n, k]) => {
          const dir = /Ar$/.test(n) ? "rtl" : /En$/.test(n) || k === "url" || k === "text" && /slug|key|icon/.test(n) ? "ltr" : undefined;
          const val = v[n];
          if (k === "image") return <div key={n} className="sm:col-span-2"><ImageField label={n} value={String(val ?? "")} onChange={(x) => set(n, x)} /></div>;
          if (k === "bool") return <label key={n} className="flex items-center gap-2 text-sm font-semibold"><input type="checkbox" checked={!!val} disabled={["isActive", "isPublished", "isAuthorized"].includes(n) && !can("cms.publish")} onChange={(e) => set(n, e.target.checked)} className="size-4" />{n}</label>;
          if (Array.isArray(k)) return <label key={n}><span className="label">{n}</span><select value={String(val)} onChange={(e) => set(n, e.target.value)} className="input">{k.map((o) => <option key={o}>{o}</option>)}</select></label>;
          if (k === "list") return <label key={n} className="sm:col-span-2"><span className="label">{n} ({t("adm.onePerLine")})</span><textarea value={((val as string[]) ?? []).join("\n")} onChange={(e) => set(n, e.target.value.split("\n").map((s) => s.trim()).filter(Boolean))} rows={4} className="input" dir={dir} /></label>;
          if (k === "long") return <label key={n} className="sm:col-span-2"><span className="label">{n}</span><textarea value={String(val ?? "")} onChange={(e) => set(n, e.target.value)} rows={/body|terms|detail/.test(n) ? 8 : 3} className="input" dir={dir} /></label>;
          if (k === "date") return <label key={n}><span className="label">{n}</span><input type="datetime-local" value={toLocal(val)} onChange={(e) => set(n, e.target.value)} className="input" /></label>;
          if (k === "num") return <label key={n}><span className="label">{n}</span><input type="number" value={Number(val ?? 0)} onChange={(e) => set(n, e.target.value)} className="input" /></label>;
          return <label key={n}><span className="label">{n}</span><input value={String(val ?? "")} onChange={(e) => set(n, e.target.value)} className="input" dir={dir} /></label>;
        })}
        <div className="sm:col-span-2"><button disabled={busy} className="btn-primary">{busy && <Spinner />}{t("common.save")}</button></div>
      </form>
    </Modal>
  );
}
