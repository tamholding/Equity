"use client";
import { motion } from "framer-motion";
import { CheckCircle2 } from "lucide-react";
import { Img } from "@/components/ui/kit";
import { arr, C, link, s } from "./shared";

export function Hero({ c }: { c: C }) {
  const p = link(c, "ctaPrimary");
  const sec = link(c, "ctaSecondary");
  return (
    <section id="top" className="relative overflow-hidden bg-night text-white">
      <div aria-hidden className="pointer-events-none absolute inset-0">
        <div className="absolute -top-40 end-[-10%] size-[640px] rounded-full bg-brand/20 blur-[120px]" />
        <div className="absolute -bottom-48 start-[-8%] size-[520px] rounded-full bg-copper/15 blur-[120px]" />
        <svg className="absolute inset-0 size-full opacity-[0.07]" aria-hidden>
          <defs><pattern id="grid" width="48" height="48" patternUnits="userSpaceOnUse"><path d="M48 0H0V48" fill="none" stroke="#fff" strokeWidth="1" /></pattern></defs>
          <rect width="100%" height="100%" fill="url(#grid)" />
        </svg>
      </div>
      <div className="container-x relative grid items-center gap-10 py-14 sm:py-20 lg:grid-cols-[1.05fr_1fr] lg:py-24">
        <div>
          <motion.p className="eyebrow-dark" initial={{ opacity: 0, y: 12 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.5 }}>{s(c, "eyebrow")}</motion.p>
          <motion.h1 className="mt-4 text-4xl font-extrabold leading-[1.1] tracking-tight sm:text-5xl lg:text-[3.6rem]"
            initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.7, delay: 0.05 }}>
            {s(c, "title")}
          </motion.h1>
          <motion.p className="mt-6 max-w-xl text-lg leading-relaxed text-white/75" initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.7, delay: 0.15 }}>
            {s(c, "subtitle")}
          </motion.p>
          <motion.div className="mt-8 flex flex-wrap gap-3" initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.7, delay: 0.25 }}>
            {p && <a href={p.href} className="btn-primary">{p.label}</a>}
            {sec && <a href={sec.href} className="btn-outline-light">{sec.label}</a>}
            {s(c, "ctaLogin") && (
              <button type="button" onClick={() => window.dispatchEvent(new Event("fcp:login"))} className="btn text-white/85 underline-offset-4 hover:underline">
                {s(c, "ctaLogin")}
              </button>
            )}
          </motion.div>
          <ul className="mt-10 grid gap-3 sm:grid-cols-3">
            {arr<string>(c, "badges").map((b, i) => (
              <motion.li key={b} className="flex items-center gap-2 text-sm text-white/80" initial={{ opacity: 0 }} animate={{ opacity: 1 }} transition={{ delay: 0.4 + i * 0.1 }}>
                <CheckCircle2 size={18} className="shrink-0 text-brand" />{b}
              </motion.li>
            ))}
          </ul>
        </div>
        <motion.div className="relative mx-auto w-full max-w-[560px]" initial={{ opacity: 0, scale: 0.94, y: 20 }} animate={{ opacity: 1, scale: 1, y: 0 }}
          transition={{ duration: 0.9, delay: 0.1, ease: [0.22, 1, 0.36, 1] }}>
          <motion.div animate={{ y: [0, -10, 0] }} transition={{ duration: 6, repeat: Infinity, ease: "easeInOut" }}>
            <Img src={s(c, "image")} alt={s(c, "imageAlt")} priority width={1200} height={1100} className="h-auto w-full drop-shadow-2xl" sizes="(max-width: 1024px) 90vw, 560px" />
          </motion.div>
        </motion.div>
      </div>
    </section>
  );
}
