"use client";
import { createContext, useCallback, useContext, useEffect, useRef, useState } from "react";
import { ImagePlus, KeyRound, Upload } from "lucide-react";
import { api, ApiFailure } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { Img, Modal, Spinner, useToast } from "@/components/ui/kit";

/* ---------- permissions ---------- */
export const PermCtx = createContext<Set<string>>(new Set());
export const usePerm = () => {
  const p = useContext(PermCtx);
  return (k: string) => p.has(k);
};

/* ---------- data loading ---------- */
export function useLoad<T>(url: string | null, deps: unknown[] = []) {
  const [data, setData] = useState<T | null>(null);
  const [error, setError] = useState("");
  const reload = useCallback(() => {
    if (!url) return;
    setError("");
    api<T>(url).then(setData).catch((x) => setError(x instanceof ApiFailure ? x.code : "error"));
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [url, ...deps]);
  useEffect(reload, [reload]);
  return { data, error, reload, setData };
}

/* ---------- step-up (fresh authenticator code for sensitive actions) ---------- */
type StepFn = <T>(fn: (code?: string) => Promise<T>) => Promise<T>;
const StepCtx = createContext<StepFn>((fn) => fn());
export const useStepUp = () => useContext(StepCtx);

export function StepUpProvider({ children }: { children: React.ReactNode }) {
  const { t } = useI18n();
  const [ask, setAsk] = useState(false);
  const waiter = useRef<((code: string | null) => void) | null>(null);
  const run: StepFn = useCallback(async (fn) => {
    try {
      return await fn();
    } catch (x) {
      if (!(x instanceof ApiFailure && x.code === "step_up_required")) throw x;
      const code = await new Promise<string | null>((res) => { waiter.current = res; setAsk(true); });
      if (!code) throw new ApiFailure(403, "step_up_required");
      return fn(code);
    }
  }, []);
  const done = (code: string | null) => { setAsk(false); waiter.current?.(code); waiter.current = null; };
  return (
    <StepCtx.Provider value={run}>
      {children}
      <Modal open={ask} onClose={() => done(null)} title={t("adm.stepUp")} labelClose={t("common.close")}>
        <form className="space-y-4" onSubmit={(e) => { e.preventDefault(); done(String(new FormData(e.currentTarget).get("code") ?? "")); }}>
          <p className="flex gap-2 text-sm text-muted"><KeyRound size={18} className="shrink-0 text-brand-deep" />{t("adm.stepUpHint")}</p>
          <input name="code" autoFocus required inputMode="numeric" autoComplete="one-time-code" maxLength={6} placeholder="123456"
            className="input text-center text-2xl font-extrabold tracking-[0.4em]" dir="ltr" aria-label={t("auth.code")} />
          <button className="btn-primary w-full">{t("common.confirm")}</button>
        </form>
      </Modal>
    </StepCtx.Provider>
  );
}

/** Runs an action with busy state, error toast and success toast. */
export function useAction() {
  const { t, err } = useI18n();
  const toast = useToast();
  const step = useStepUp();
  const [busy, setBusy] = useState(false);
  const run = useCallback(async <T,>(fn: (code?: string) => Promise<T>, ok: string | false = t("common.saved")) => {
    setBusy(true);
    try {
      const r = await step(fn);
      if (ok) toast("ok", ok);
      return r;
    } catch (x) {
      toast("err", err(x instanceof ApiFailure ? x.code : ""));
      return undefined;
    } finally {
      setBusy(false);
    }
  }, [step, toast, err, t]);
  return { busy, run };
}

/* ---------- layout bits ---------- */
export function PageHead({ title, children, sub }: { title: string; sub?: string; children?: React.ReactNode }) {
  return (
    <div className="mb-5 flex flex-wrap items-end justify-between gap-3">
      <div><h1 className="text-2xl font-extrabold">{title}</h1>{sub && <p className="mt-1 text-sm text-muted">{sub}</p>}</div>
      {children && <div className="flex flex-wrap gap-2">{children}</div>}
    </div>
  );
}

export function Pager({ page, total, size, onPage }: { page: number; total: number; size: number; onPage: (p: number) => void }) {
  const { t } = useI18n();
  const pages = Math.max(1, Math.ceil(total / size));
  if (pages <= 1) return null;
  return (
    <div className="mt-3 flex items-center justify-between text-sm">
      <span className="text-muted">{t("common.page")} {page} {t("common.of")} {pages} · {total}</span>
      <div className="flex gap-2">
        <button type="button" className="btn-outline btn-sm text-ink" disabled={page <= 1} onClick={() => onPage(page - 1)}>{t("common.prev")}</button>
        <button type="button" className="btn-outline btn-sm text-ink" disabled={page >= pages} onClick={() => onPage(page + 1)}>{t("common.next")}</button>
      </div>
    </div>
  );
}

export const Loading = () => <div className="grid h-40 place-items-center"><Spinner /></div>;

/* ---------- media ---------- */
type Media = { id: string; url: string; originalName: string };

export function MediaPicker({ open, onClose, onPick }: { open: boolean; onClose: () => void; onPick: (url: string) => void }) {
  const { t, err } = useI18n();
  const toast = useToast();
  const { data, reload } = useLoad<{ items: Media[] }>(open ? "/api/v1/media" : null, [open]);
  const [busy, setBusy] = useState(false);
  async function upload(files: FileList | null) {
    if (!files?.length) return;
    setBusy(true);
    try {
      for (const f of Array.from(files)) {
        const fd = new FormData();
        fd.append("file", f);
        await api("/api/v1/media", { form: fd });
      }
      reload();
    } catch (x) {
      toast("err", err(x instanceof ApiFailure ? x.code : ""));
    } finally {
      setBusy(false);
    }
  }
  return (
    <Modal open={open} onClose={onClose} title={t("adm.media")} wide labelClose={t("common.close")}>
      <label className="btn-primary btn-sm mb-4 cursor-pointer">{busy ? <Spinner /> : <Upload size={15} />}{t("common.upload")} (PNG / JPG / WEBP)
        <input type="file" multiple accept="image/png,image/jpeg,image/webp" className="hidden" onChange={(e) => upload(e.target.files)} />
      </label>
      {!data ? <Loading /> : (
        <ul className="grid grid-cols-3 gap-3 sm:grid-cols-4">
          {data.items.map((m) => (
            <li key={m.id}>
              <button type="button" onClick={() => { onPick(m.url); onClose(); }} className="group block w-full overflow-hidden rounded-xl border border-black/10 hover:border-brand-deep">
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img src={m.url} alt={m.originalName} className="aspect-square w-full bg-surface object-contain" loading="lazy" />
                <span className="block truncate px-2 py-1 text-xs">{m.originalName}</span>
              </button>
            </li>
          ))}
        </ul>
      )}
    </Modal>
  );
}

/** Image path field: built-in /assets/… art, uploaded media, or an https URL. */
export function ImageField({ value, onChange, label }: { value: string; onChange: (v: string) => void; label: string }) {
  const { t } = useI18n();
  const [open, setOpen] = useState(false);
  return (
    <div>
      <span className="label">{label}</span>
      <div className="flex items-center gap-3">
        <span className="grid size-16 shrink-0 place-items-center overflow-hidden rounded-xl border border-black/10 bg-night">
          {value ? <Img src={value} alt="" width={64} height={64} className="size-full object-contain" /> : <ImagePlus size={20} className="text-white/40" />}
        </span>
        <input value={value} onChange={(e) => onChange(e.target.value)} className="input flex-1 font-mono text-xs" dir="ltr" placeholder="/assets/… or /api/v1/media/…" />
        <button type="button" className="btn-outline btn-sm shrink-0 text-ink" onClick={() => setOpen(true)}>{t("adm.chooseImage")}</button>
      </div>
      <MediaPicker open={open} onClose={() => setOpen(false)} onPick={onChange} />
    </div>
  );
}
