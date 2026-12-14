"use client";
import { useCallback, useEffect, useRef, useState } from "react";
import { Bell } from "lucide-react";
import clsx from "clsx";
import { AnimatePresence, motion } from "framer-motion";
import { api } from "@/components/ui/api";
import { useI18n } from "@/components/ui/i18n";
import { pick } from "@/lib/i18n";

type N = { id: string; type: string; titleAr: string; titleEn: string; bodyAr: string; bodyEn: string; readAt: string | null; createdAt: string };

/** Bell with unread badge; polls every 60 s. `pulse` changes force a refresh. */
export function Notifications({ pulse = 0, dark }: { pulse?: number; dark?: boolean }) {
  const { t, locale, date } = useI18n();
  const [open, setOpen] = useState(false);
  const [data, setData] = useState<{ items: N[]; unread: number }>({ items: [], unread: 0 });
  const ref = useRef<HTMLDivElement>(null);
  const load = useCallback(() => api<{ items: N[]; unread: number }>("/api/v1/me/notifications").then(setData).catch(() => {}), []);
  useEffect(() => { load(); const h = setInterval(load, 60_000); return () => clearInterval(h); }, [load, pulse]);
  useEffect(() => {
    const close = (e: MouseEvent) => { if (ref.current && !ref.current.contains(e.target as Node)) setOpen(false); };
    document.addEventListener("mousedown", close);
    return () => document.removeEventListener("mousedown", close);
  }, []);
  const markAll = () => api("/api/v1/me/notifications", { body: {} }).then(load);
  return (
    <div ref={ref} className="relative">
      <button type="button" onClick={() => setOpen((v) => !v)} aria-label={t("dash.notifications")} aria-expanded={open}
        className={clsx("relative grid size-10 place-items-center rounded-full", dark ? "text-white hover:bg-white/10" : "hover:bg-black/5")}>
        <Bell size={20} />
        {data.unread > 0 && <span className="absolute -top-0.5 end-0 grid min-w-5 place-items-center rounded-full bg-loss px-1 text-[10px] font-bold text-white">{data.unread > 99 ? "99+" : data.unread}</span>}
      </button>
      <AnimatePresence>
        {open && (
          <motion.div initial={{ opacity: 0, y: -6 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0 }}
            className="absolute end-0 top-12 z-50 w-[min(92vw,380px)] overflow-hidden rounded-[var(--radius)] border border-black/10 bg-white text-ink shadow-2xl">
            <div className="flex items-center justify-between border-b border-black/5 p-3">
              <p className="font-extrabold">{t("dash.notifications")}</p>
              {data.unread > 0 && <button type="button" className="link text-xs" onClick={markAll}>{t("dash.markAll")}</button>}
            </div>
            <ul className="max-h-96 overflow-y-auto">
              {data.items.length === 0 && <li className="p-6 text-center text-sm text-muted">{t("common.none")}</li>}
              {data.items.map((n) => (
                <li key={n.id}>
                  <button type="button" onClick={() => !n.readAt && api("/api/v1/me/notifications", { body: { id: n.id } }).then(load)}
                    className={clsx("block w-full border-b border-black/5 p-3 text-start text-sm hover:bg-surface", !n.readAt && "bg-brand/[0.07]")}>
                    <span className="flex items-center gap-2 font-bold">{!n.readAt && <span className="size-2 rounded-full bg-brand-deep" />}{pick(n, "title", locale)}</span>
                    <span className="mt-0.5 block text-muted">{pick(n, "body", locale)}</span>
                    <span className="mt-1 block text-xs text-muted">{date(n.createdAt)}</span>
                  </button>
                </li>
              ))}
            </ul>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}
