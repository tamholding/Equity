"use client";
// Generic editor for section content: renders fields from the shape of the stored JSON,
// so every text, link, image and list of every section is editable without per-section code.
import { ArrowDown, ArrowUp, Plus, Trash2 } from "lucide-react";
import { useI18n } from "@/components/ui/i18n";
import { ImageField } from "./AdminKit";

type V = unknown;
const IMAGE_KEYS = /^(image|img|logo|icon|photo|avatar|ogImage)/i;
const LONG_KEYS = /^(body|desc|detail|answer|text|vision|mission|note|subtitle)/i;
const label = (k: string) => k.replace(/([A-Z])/g, " $1").replace(/^./, (c) => c.toUpperCase());

function blankLike(v: V): V {
  if (typeof v === "string") return "";
  if (typeof v === "number") return 0;
  if (typeof v === "boolean") return false;
  if (Array.isArray(v)) return [];
  if (v && typeof v === "object") return Object.fromEntries(Object.entries(v).map(([k, x]) => [k, blankLike(x)]));
  return "";
}

export function JsonForm({ value, onChange, dir, path = "" }: { value: V; onChange: (v: V) => void; dir: "rtl" | "ltr"; path?: string }) {
  const { t } = useI18n();
  if (Array.isArray(value)) {
    const move = (i: number, d: number) => { const n = [...value]; const [x] = n.splice(i, 1); n.splice(i + d, 0, x); onChange(n); };
    return (
      <div className="space-y-2">
        {value.map((item, i) => (
          <div key={i} className="rounded-xl border border-black/10 bg-surface/60 p-3">
            <div className="mb-2 flex items-center justify-between text-xs font-bold text-muted">
              <span>#{i + 1}</span>
              <span className="flex gap-1">
                <button type="button" disabled={i === 0} onClick={() => move(i, -1)} aria-label={t("adm.moveUp")} className="rounded p-1 hover:bg-black/5 disabled:opacity-30"><ArrowUp size={14} /></button>
                <button type="button" disabled={i === value.length - 1} onClick={() => move(i, 1)} aria-label={t("adm.moveDown")} className="rounded p-1 hover:bg-black/5 disabled:opacity-30"><ArrowDown size={14} /></button>
                <button type="button" onClick={() => onChange(value.filter((_, j) => j !== i))} aria-label={t("common.delete")} className="rounded p-1 text-loss hover:bg-loss/10"><Trash2 size={14} /></button>
              </span>
            </div>
            <JsonForm value={item} dir={dir} path={`${path}[${i}]`} onChange={(nv) => onChange(value.map((x, j) => (j === i ? nv : x)))} />
          </div>
        ))}
        <button type="button" className="btn-outline btn-sm text-ink" onClick={() => onChange([...value, value.length ? blankLike(value[0]) : ""])}><Plus size={14} />{t("common.add")}</button>
      </div>
    );
  }
  if (value && typeof value === "object") {
    return (
      <div className="grid gap-3 sm:grid-cols-2">
        {Object.entries(value as Record<string, V>).map(([k, v]) => {
          const set = (nv: V) => onChange({ ...(value as object), [k]: nv });
          const wide = typeof v !== "string" || LONG_KEYS.test(k) || IMAGE_KEYS.test(k) || String(v).length > 60;
          return (
            <div key={k} className={wide ? "sm:col-span-2" : ""}>
              {typeof v === "string" && IMAGE_KEYS.test(k) && (v === "" || v.startsWith("/")) && !/^icon$/i.test(k) ? (
                <ImageField label={label(k)} value={v} onChange={set} />
              ) : typeof v === "string" ? (
                <label className="block"><span className="label">{label(k)}</span>
                  {LONG_KEYS.test(k) || v.length > 90
                    ? <textarea value={v} onChange={(e) => set(e.target.value)} rows={Math.min(10, Math.max(3, Math.ceil(v.length / 70)))} className="input" dir={/href|url|link/i.test(k) ? "ltr" : dir} />
                    : <input value={v} onChange={(e) => set(e.target.value)} className="input" dir={/href|url|link|icon/i.test(k) ? "ltr" : dir} />}
                </label>
              ) : typeof v === "boolean" ? (
                <label className="flex items-center gap-2 text-sm font-semibold"><input type="checkbox" checked={v} onChange={(e) => set(e.target.checked)} className="size-4" />{label(k)}</label>
              ) : typeof v === "number" ? (
                <label className="block"><span className="label">{label(k)}</span><input type="number" value={v} onChange={(e) => set(Number(e.target.value))} className="input" /></label>
              ) : (
                <fieldset className="rounded-xl border border-black/10 p-3"><legend className="px-1 text-xs font-extrabold uppercase text-brand-deep">{label(k)}</legend>
                  <JsonForm value={v} dir={dir} path={`${path}.${k}`} onChange={set} /></fieldset>
              )}
            </div>
          );
        })}
      </div>
    );
  }
  return <input value={String(value ?? "")} onChange={(e) => onChange(e.target.value)} className="input" dir={dir} aria-label={path} />;
}
