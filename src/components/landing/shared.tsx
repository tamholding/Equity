"use client";
import { motion } from "framer-motion";
import * as Icons from "lucide-react";
import { clsx } from "clsx";
import type { SiteData } from "@/lib/cms";

export type Site = SiteData;
export type C = Record<string, unknown>;

export const s = (c: C, k: string) => (typeof c[k] === "string" ? (c[k] as string) : "");
export const arr = <T,>(c: C, k: string) => (Array.isArray(c[k]) ? (c[k] as T[]) : []);
export const link = (c: C, k: string) => (c[k] && typeof c[k] === "object" ? (c[k] as { label: string; href: string }) : null);

/** Fade/slide-in when scrolled into view. */
export function Reveal({ children, delay = 0, className }: { children: React.ReactNode; delay?: number; className?: string }) {
  return (
    <motion.div className={className} initial={{ opacity: 0, y: 28 }} whileInView={{ opacity: 1, y: 0 }}
      viewport={{ once: true, margin: "-60px" }} transition={{ duration: 0.6, delay, ease: [0.22, 1, 0.36, 1] }}>
      {children}
    </motion.div>
  );
}

export function SectionHead({ c, dark, center = true }: { c: C; dark?: boolean; center?: boolean }) {
  return (
    <Reveal className={clsx("mb-10 max-w-3xl", center && "mx-auto text-center")}>
      {s(c, "eyebrow") && <p className={dark ? "eyebrow-dark" : "eyebrow"}>{s(c, "eyebrow")}</p>}
      <h2 className={clsx("h-section mt-3", dark ? "text-white" : "text-ink")}>{s(c, "title")}</h2>
      {s(c, "subtitle") && <p className={clsx("mt-4 text-base leading-relaxed sm:text-lg", dark ? "text-white/70" : "text-muted")}>{s(c, "subtitle")}</p>}
    </Reveal>
  );
}

/** Renders a lucide icon by kebab-case name (content-editable), or an image path. */
export function DynIcon({ name, className, size = 22 }: { name: string; className?: string; size?: number }) {
  if (name.startsWith("/") || name.startsWith("data:")) {
    // eslint-disable-next-line @next/next/no-img-element
    return <img src={name} alt="" className={className} width={size * 2} height={size * 2} loading="lazy" />;
  }
  const key = name.split("-").map((p) => p[0]?.toUpperCase() + p.slice(1)).join("") as keyof typeof Icons;
  const Cmp = (Icons[key] ?? Icons.Circle) as React.ComponentType<{ size?: number; className?: string }>;
  return <Cmp size={size} className={className} />;
}

/** Tiny safe text renderer: "## heading", "- item", paragraphs. No HTML is ever injected. */
export function RichText({ text, className }: { text: string; className?: string }) {
  const blocks = text.split(/\n{2,}/);
  return (
    <div className={clsx("space-y-3 leading-relaxed", className)}>
      {blocks.map((b, i) => {
        const lines = b.split("\n");
        if (lines.every((l) => l.startsWith("- ")))
          return <ul key={i} className="list-disc space-y-1 ps-5">{lines.map((l, j) => <li key={j}>{l.slice(2)}</li>)}</ul>;
        if (b.startsWith("## ")) {
          const [h, ...rest] = lines;
          return (
            <div key={i}>
              <h4 className="mb-1 text-base font-extrabold text-ink">{h.slice(3)}</h4>
              {rest.length > 0 && <RichText text={rest.join("\n")} />}
            </div>
          );
        }
        return <p key={i}>{b}</p>;
      })}
    </div>
  );
}
