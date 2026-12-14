"use client";
import { useEffect, useState } from "react";
import { ArrowDown, ArrowUp, Eye, EyeOff, ExternalLink, Plus, Trash2 } from "lucide-react";
import clsx from "clsx";
import { api } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { Modal, Spinner } from "@/components/ui/kit";
import type { TKey } from "@/lib/i18n";
import { ImageField, Loading, MediaPicker, PageHead, useAction, useLoad, usePerm } from "./AdminKit";
import { JsonForm } from "./JsonForm";
import { Collections } from "./Collections";

const TABS: [string, TKey][] = [["sections", "adm.sections"], ["brand", "adm.branding"], ["contact", "adm.contactSeo"], ["collections", "adm.collections"], ["media", "adm.media"]];

export function Content() {
  const { t } = useI18n();
  const [tab, setTab] = useState("sections");
  return (
    <div>
      <PageHead title={t("adm.content")}>
        <a href="/?preview=1" target="_blank" rel="noopener" className="btn-dark btn-sm"><ExternalLink size={15} />{t("adm.previewSite")}</a>
      </PageHead>
      <div className="mb-5 flex flex-wrap gap-1 border-b border-black/10" role="tablist">
        {TABS.map(([k, l]) => (
          <button key={k} role="tab" type="button" aria-selected={tab === k} onClick={() => setTab(k)}
            className={clsx("-mb-px border-b-2 px-4 py-2.5 text-sm font-bold", tab === k ? "border-brand-deep text-brand-deep" : "border-transparent text-muted hover:text-ink")}>{t(l)}</button>
        ))}
      </div>
      {tab === "sections" && <Sections />}
      {tab === "brand" && <SettingsEditor keys={["brand", "theme"]} />}
      {tab === "contact" && <SettingsEditor keys={["contact", "seo"]} />}
      {tab === "collections" && <Collections />}
      {tab === "media" && <MediaTab />}
    </div>
  );
}

type Sec = { key: string; type: string; sortOrder: number; enabled: boolean; content: { ar: object; en: object }; draft: null | { ar: object; en: object; enabled: boolean; sortOrder: number } };

function Sections() {
  const { t } = useI18n();
  const can = usePerm();
  const { data, reload } = useLoad<{ items: Sec[] }>("/api/v1/admin/cms/sections");
  const { busy, run } = useAction();
  const [edit, setEdit] = useState<Sec | null>(null);
  if (!data) return <Loading />;
  const view = data.items.map((s) => ({ ...s, eff: { enabled: s.draft?.enabled ?? s.enabled, order: s.draft?.sortOrder ?? s.sortOrder } })).sort((a, b) => a.eff.order - b.eff.order);
  const reorder = (i: number, d: number) => {
    const keys = view.map((s) => s.key);
    const [k] = keys.splice(i, 1);
    keys.splice(i + d, 0, k);
    run(async () => { await api("/api/v1/admin/cms/sections", { method: "PUT", body: { keys } }); reload(); });
  };
  const post = (key: string, action: string) => run(async () => { await api(`/api/v1/admin/cms/sections/${key}`, { body: { action } }); reload(); });
  return (
    <div>
      <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
        <p className="text-sm text-muted">{t("adm.hasDraft")} → {t("adm.previewSite")} → {t("adm.publish")}</p>
        {can("cms.edit") && <button type="button" className="btn-outline btn-sm text-ink" onClick={() => {
          const ar = window.prompt(`${t("adm.addSection")} — ${t("adm.arabic")}`); if (!ar) return;
          const en = window.prompt(`${t("adm.addSection")} — ${t("adm.english")}`); if (!en) return;
          run(async () => { await api("/api/v1/admin/cms/sections", { body: { titleAr: ar, titleEn: en } }); reload(); });
        }}><Plus size={15} />{t("adm.addSection")}</button>}
      </div>
      <ul className="space-y-2">
        {view.map((s, i) => (
          <li key={s.key} className={clsx("card flex flex-wrap items-center gap-3 p-3", !s.eff.enabled && "opacity-60")}>
            <span className="flex flex-col">
              <button type="button" disabled={i === 0 || busy || !can("cms.edit")} onClick={() => reorder(i, -1)} aria-label={t("adm.moveUp")} className="rounded p-0.5 hover:bg-black/5 disabled:opacity-25"><ArrowUp size={15} /></button>
              <button type="button" disabled={i === view.length - 1 || busy || !can("cms.edit")} onClick={() => reorder(i, 1)} aria-label={t("adm.moveDown")} className="rounded p-0.5 hover:bg-black/5 disabled:opacity-25"><ArrowDown size={15} /></button>
            </span>
            <span className="min-w-0 flex-1">
              <span className="block font-extrabold">{String((s.draft?.ar ?? s.content.ar as Record<string, unknown>) && ((s.draft?.ar ?? s.content.ar) as Record<string, unknown>).title || s.key)}</span>
              <span className="text-xs text-muted">{s.type} · {s.key}</span>
            </span>
            {s.draft && <span className="chip bg-amber-100 text-amber-800">{t("adm.hasDraft")}</span>}
            <span className={clsx("chip", s.eff.enabled ? "bg-profit/12 text-profit" : "bg-black/5 text-muted")}>{s.eff.enabled ? t("adm.visible") : t("adm.hidden")}</span>
            {can("cms.edit") && <>
              <button type="button" disabled={busy} className="btn-outline btn-sm text-ink" aria-label={s.eff.enabled ? t("adm.hidden") : t("adm.visible")}
                onClick={() => run(async () => { await api(`/api/v1/admin/cms/sections/${s.key}`, { method: "PUT", body: { enabled: !s.eff.enabled } }); reload(); })}>
                {s.eff.enabled ? <EyeOff size={15} /> : <Eye size={15} />}</button>
              <button type="button" className="btn-dark btn-sm" onClick={() => setEdit(s)}>{t("common.edit")}</button>
            </>}
            {s.draft && can("cms.publish") && <button type="button" disabled={busy} className="btn-primary btn-sm" onClick={() => post(s.key, "publish")}>{t("adm.publish")}</button>}
            {s.draft && can("cms.edit") && <button type="button" disabled={busy} className="btn-outline btn-sm text-ink" onClick={() => post(s.key, "discard")}>{t("adm.discard")}</button>}
            {s.type === "custom" && can("cms.publish") && <button type="button" disabled={busy} aria-label={t("common.delete")} className="btn-outline btn-sm text-loss"
              onClick={() => window.confirm(t("common.delete")) && run(async () => { await api(`/api/v1/admin/cms/sections/${s.key}`, { method: "DELETE" }); reload(); })}><Trash2 size={15} /></button>}
          </li>
        ))}
      </ul>
      {edit && <SectionEditor s={edit} onClose={() => setEdit(null)} onSaved={reload} />}
    </div>
  );
}

function SectionEditor({ s, onClose, onSaved }: { s: Sec; onClose: () => void; onSaved: () => void }) {
  const { t } = useI18n();
  const { busy, run } = useAction();
  const [lang, setLang] = useState<"ar" | "en">("ar");
  const [val, setVal] = useState({ ar: s.draft?.ar ?? s.content.ar, en: s.draft?.en ?? s.content.en });
  return (
    <Modal open onClose={onClose} title={`${t("common.edit")} · ${s.key}`} wide labelClose={t("common.close")}>
      <div className="mb-4 flex gap-1">
        {(["ar", "en"] as const).map((l) => <button key={l} type="button" onClick={() => setLang(l)} className={clsx("rounded-lg px-4 py-1.5 text-sm font-bold", lang === l ? "bg-night text-brand" : "bg-surface")}>{l === "ar" ? t("adm.arabic") : t("adm.english")}</button>)}
      </div>
      <div className="max-h-[60vh] overflow-y-auto pe-1" dir={lang === "ar" ? "rtl" : "ltr"}>
        <JsonForm key={lang} value={val[lang]} dir={lang === "ar" ? "rtl" : "ltr"} onChange={(v) => setVal((x) => ({ ...x, [lang]: v as object }))} />
      </div>
      <div className="mt-5 flex flex-wrap gap-2 border-t border-black/5 pt-4">
        <button type="button" disabled={busy} className="btn-primary" onClick={() => run(async () => { await api(`/api/v1/admin/cms/sections/${s.key}`, { method: "PUT", body: val }); onSaved(); onClose(); })}>{busy && <Spinner />}{t("adm.saveDraft")}</button>
        <a href="/?preview=1" target="_blank" rel="noopener" className="btn-outline text-ink">{t("adm.previewSite")}</a>
      </div>
    </Modal>
  );
}

type SetRow = { value: Record<string, unknown>; draft: Record<string, unknown> | null };
const COLOR_KEYS = /^(primary|accent|navy|surface|text|muted|profit|loss)/;

function SettingsEditor({ keys }: { keys: string[] }) {
  const { t } = useI18n();
  const can = usePerm();
  const { data, reload } = useLoad<{ settings: Record<string, SetRow>; fonts: { latin: string[]; arabic: string[] } }>("/api/v1/admin/cms/settings");
  const { busy, run } = useAction();
  const [vals, setVals] = useState<Record<string, Record<string, unknown>>>({});
  useEffect(() => { if (data) setVals(Object.fromEntries(keys.map((k) => [k, { ...(data.settings[k].draft ?? data.settings[k].value) }]))); }, [data]); // eslint-disable-line react-hooks/exhaustive-deps
  if (!data || !Object.keys(vals).length) return <Loading />;
  const save = (key: string, action: "draft" | "publish" | "discard") => run(async () => { await api("/api/v1/admin/cms/settings", { method: "PUT", body: { key, action, value: action === "draft" ? vals[key] : undefined } }); reload(); });
  return (
    <div className="space-y-6">
      {keys.map((key) => {
        const v = vals[key];
        const set = (k: string, x: unknown) => setVals((s) => ({ ...s, [key]: { ...s[key], [k]: x } }));
        return (
          <section key={key} className="card p-5">
            <div className="mb-4 flex flex-wrap items-center justify-between gap-2">
              <h2 className="text-lg font-extrabold capitalize">{key}{data.settings[key].draft && <span className="chip ms-2 bg-amber-100 text-amber-800">{t("adm.hasDraft")}</span>}</h2>
              <div className="flex gap-2">
                {can("cms.edit") && <button type="button" disabled={busy} className="btn-dark btn-sm" onClick={() => save(key, "draft")}>{t("adm.saveDraft")}</button>}
                {data.settings[key].draft && can("cms.publish") && <button type="button" disabled={busy} className="btn-primary btn-sm" onClick={() => save(key, "publish")}>{t("adm.publish")}</button>}
                {data.settings[key].draft && can("cms.edit") && <button type="button" disabled={busy} className="btn-outline btn-sm text-ink" onClick={() => save(key, "discard")}>{t("adm.discard")}</button>}
              </div>
            </div>
            <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
              {Object.entries(v).map(([k, x]) => {
                if (key === "theme" && COLOR_KEYS.test(k)) return (
                  <label key={k} className="flex items-center gap-3"><input type="color" value={String(x)} onChange={(e) => set(k, e.target.value)} className="h-10 w-14 cursor-pointer rounded border border-black/10" />
                    <span><span className="block text-sm font-bold">{k}</span><span className="font-mono text-xs text-muted">{String(x)}</span></span></label>
                );
                if (k === "fontLatin" || k === "fontArabic") return (
                  <label key={k}><span className="label">{k}</span><select value={String(x)} onChange={(e) => set(k, e.target.value)} className="input">{(k === "fontLatin" ? data.fonts.latin : data.fonts.arabic).map((f) => <option key={f}>{f}</option>)}</select></label>
                );
                if (/Url$/.test(k)) return <div key={k} className="sm:col-span-2 lg:col-span-3"><ImageField label={k} value={String(x ?? "")} onChange={(nv) => set(k, nv)} /></div>;
                if (Array.isArray(x)) return <label key={k} className="sm:col-span-2"><span className="label">{k} (,)</span><input value={x.join(", ")} onChange={(e) => set(k, e.target.value.split(",").map((s) => s.trim()).filter(Boolean))} className="input" dir="ltr" /></label>;
                const long = /(legal|risk|copyright|desc|address)/i.test(k);
                const dir = /Ar$/.test(k) ? "rtl" : "ltr";
                return (
                  <label key={k} className={long ? "sm:col-span-2 lg:col-span-3" : ""}><span className="label">{k}</span>
                    {long ? <textarea value={String(x ?? "")} onChange={(e) => set(k, e.target.value)} rows={3} className="input" dir={dir} />
                      : <input value={String(x ?? "")} onChange={(e) => set(k, e.target.value)} className="input" dir={dir} />}
                  </label>
                );
              })}
            </div>
          </section>
        );
      })}
    </div>
  );
}

function MediaTab() {
  const { t } = useI18n();
  const [open, setOpen] = useState(false);
  return (
    <div className="card p-6 text-center">
      <p className="mb-4 text-sm text-muted">PNG · JPG · WEBP — ≤ 8 MB. {t("adm.chooseImage")}</p>
      <button type="button" className="btn-primary" onClick={() => setOpen(true)}>{t("adm.media")}</button>
      <MediaPicker open={open} onClose={() => setOpen(false)} onPick={(url) => navigator.clipboard?.writeText(url)} />
    </div>
  );
}
