"use client";
import { AnimatePresence, motion } from "framer-motion";
import { X } from "lucide-react";
import Image from "next/image";
import { createContext, useCallback, useContext, useEffect, useId, useState } from "react";
import { clsx } from "clsx";

/** Accessible modal dialog with focus on open and Escape to close. */
export function Modal({ open, onClose, title, children, wide, labelClose = "Close" }: {
  open: boolean; onClose: () => void; title: string; children: React.ReactNode; wide?: boolean; labelClose?: string;
}) {
  const id = useId();
  useEffect(() => {
    if (!open) return;
    const k = (e: KeyboardEvent) => e.key === "Escape" && onClose();
    document.addEventListener("keydown", k);
    const prev = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    return () => {
      document.removeEventListener("keydown", k);
      document.body.style.overflow = prev;
    };
  }, [open, onClose]);
  return (
    <AnimatePresence>
      {open && (
        <motion.div className="fixed inset-0 z-[80] flex items-end justify-center bg-black/60 p-0 backdrop-blur-sm sm:items-center sm:p-4"
          initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} onMouseDown={(e) => e.target === e.currentTarget && onClose()}>
          <motion.div role="dialog" aria-modal="true" aria-labelledby={id}
            className={clsx("max-h-[92vh] w-full overflow-y-auto rounded-t-[var(--radius)] bg-white shadow-2xl sm:rounded-[var(--radius)]", wide ? "sm:max-w-3xl" : "sm:max-w-lg")}
            initial={{ y: 40, opacity: 0 }} animate={{ y: 0, opacity: 1 }} exit={{ y: 30, opacity: 0 }} transition={{ type: "spring", damping: 26, stiffness: 300 }}>
            <div className="sticky top-0 z-10 flex items-center justify-between border-b border-black/5 bg-white/95 px-5 py-4 backdrop-blur">
              <h2 id={id} className="text-lg font-extrabold">{title}</h2>
              <button type="button" onClick={onClose} aria-label={labelClose} className="rounded-full p-2 hover:bg-black/5"><X size={18} /></button>
            </div>
            <div className="p-5">{children}</div>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>
  );
}

type ToastT = { id: number; kind: "ok" | "err"; text: string };
const ToastCtx = createContext<(kind: ToastT["kind"], text: string) => void>(() => {});
export const useToast = () => useContext(ToastCtx);

export function ToastProvider({ children }: { children: React.ReactNode }) {
  const [items, setItems] = useState<ToastT[]>([]);
  const push = useCallback((kind: ToastT["kind"], text: string) => {
    const id = Date.now() + Math.random();
    setItems((x) => [...x, { id, kind, text }]);
    setTimeout(() => setItems((x) => x.filter((i) => i.id !== id)), 4200);
  }, []);
  return (
    <ToastCtx.Provider value={push}>
      {children}
      <div className="pointer-events-none fixed inset-x-0 bottom-4 z-[90] flex flex-col items-center gap-2 px-4" aria-live="polite">
        <AnimatePresence>
          {items.map((i) => (
            <motion.div key={i.id} initial={{ y: 20, opacity: 0 }} animate={{ y: 0, opacity: 1 }} exit={{ opacity: 0 }}
              className={clsx("pointer-events-auto rounded-full px-5 py-2.5 text-sm font-bold shadow-lg", i.kind === "ok" ? "bg-night text-white" : "bg-loss text-white")}>
              {i.text}
            </motion.div>
          ))}
        </AnimatePresence>
      </div>
    </ToastCtx.Provider>
  );
}

/** Optimised image: next/image for raster files, plain <img> for SVG art. */
export function Img({ src, alt, className, priority, sizes = "(max-width: 768px) 100vw, 50vw", width = 1200, height = 1000 }: {
  src: string; alt: string; className?: string; priority?: boolean; sizes?: string; width?: number; height?: number;
}) {
  if (!src) return null;
  if (src.endsWith(".svg") || src.startsWith("data:") || !src.startsWith("/")) {
    // eslint-disable-next-line @next/next/no-img-element
    return <img src={src} alt={alt} className={className} width={width} height={height} loading={priority ? "eager" : "lazy"} decoding="async" />;
  }
  return <Image src={src} alt={alt} className={className} width={width} height={height} sizes={sizes} priority={priority} />;
}

export function Field({ label, error, children, hint }: { label: string; error?: string; hint?: string; children: React.ReactNode }) {
  return (
    <label className="block">
      <span className="label">{label}</span>
      {children}
      {hint && !error && <span className="mt-1 block text-xs text-muted">{hint}</span>}
      {error && <span className="mt-1 block text-xs font-semibold text-loss">{error}</span>}
    </label>
  );
}

export function Spinner({ className }: { className?: string }) {
  return <span className={clsx("inline-block size-4 animate-spin rounded-full border-2 border-current border-t-transparent", className)} aria-hidden />;
}

export function Empty({ text }: { text: string }) {
  return <p className="rounded-[var(--radius)] border border-dashed border-black/15 p-6 text-center text-sm text-muted">{text}</p>;
}

const TONE: Record<string, string> = {
  POSTED: "bg-profit/12 text-profit", COMPLETED: "bg-profit/12 text-profit", ACTIVE: "bg-profit/12 text-profit", AVAILABLE: "bg-profit/12 text-profit",
  PENDING: "bg-amber-100 text-amber-800", PENDING_APPROVAL: "bg-amber-100 text-amber-800", UNDER_REVIEW: "bg-sky-100 text-sky-800",
  APPROVED: "bg-brand/20 text-brand-deep", COMING_SOON: "bg-sky-100 text-sky-800",
  AWAITING_VERIFICATION: "bg-violet-100 text-violet-800", ADDITIONAL_INFO: "bg-amber-100 text-amber-800", SECURITY_REVIEW: "bg-orange-100 text-orange-800",
  REJECTED: "bg-loss/12 text-loss", SUSPENDED: "bg-loss/12 text-loss", RESTRICTED: "bg-orange-100 text-orange-800", CANCELLED: "bg-black/5 text-muted", CLOSED: "bg-black/5 text-muted", UNAVAILABLE: "bg-black/5 text-muted",
};
export function StatusChip({ status, label }: { status: string; label: string }) {
  return <span className={clsx("chip", TONE[status] ?? "bg-black/5 text-muted")}>{label}</span>;
}
