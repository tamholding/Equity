// Validation for CMS writes. Content is rendered as text by React; links and image paths
// are additionally restricted to safe schemes so stored content can never run script.
import { z } from "zod";
import { ApiError } from "./http";
import { prisma } from "./db";

const BAD_SCHEME = /^\s*(javascript|vbscript|data|file):/i;

/** Rejects unsafe URLs anywhere in a JSON tree and caps its size. */
export function assertSafeContent(v: unknown, maxBytes = 200_000) {
  if (JSON.stringify(v ?? null).length > maxBytes) throw new ApiError(413, "content_too_large");
  const walk = (x: unknown, depth: number): void => {
    if (depth > 12) throw new ApiError(422, "content_too_deep");
    if (typeof x === "string") { if (BAD_SCHEME.test(x)) throw new ApiError(422, "unsafe_url"); return; }
    if (Array.isArray(x)) { x.forEach((i) => walk(i, depth + 1)); return; }
    if (x && typeof x === "object") Object.values(x).forEach((i) => walk(i, depth + 1));
  };
  walk(v, 0);
}

/** http(s) URL, site-relative path, anchor, mailto/tel, or empty. */
export const safeUrl = z.string().trim().max(500).refine(
  (s) => s === "" || /^(https?:\/\/|\/(?!\/)|#|mailto:|tel:)/i.test(s), { message: "unsafe_url" },
);
const opt = safeUrl.optional().nullable().transform((v) => v || null);
const txt = (max: number) => z.string().trim().max(max);
const availability = z.enum(["AVAILABLE", "COMING_SOON", "UNAVAILABLE"]);
const sort = z.coerce.number().int().min(-9999).max(9999);
const date = z.string().max(40).nullable().optional().transform((v) => (v ? new Date(v) : null)).refine((d) => d === null || !Number.isNaN(+d), { message: "invalid_date" });
// A money amount as a string (stored into a Decimal column), or null when blank.
const money = z.string().regex(/^\d{0,16}(\.\d{1,4})?$/).nullable().optional().transform((v) => v || null);

export const COLLECTIONS = {
  products: {
    model: "product", order: { sortOrder: "asc" },
    schema: z.object({ slug: txt(60).regex(/^[a-z0-9-]+$/), icon: txt(300), imageUrl: opt, nameAr: txt(120).min(1), nameEn: txt(120).min(1), shortAr: txt(300), shortEn: txt(300), detailAr: txt(8000), detailEn: txt(8000), availability, sortOrder: sort, isActive: z.boolean() }),
  },
  platforms: {
    model: "platform", order: { sortOrder: "asc" },
    schema: z.object({ slug: txt(60).regex(/^[a-z0-9-]+$/), nameAr: txt(120).min(1), nameEn: txt(120).min(1), descAr: txt(2000), descEn: txt(2000), featuresAr: z.array(txt(160)).max(20), featuresEn: z.array(txt(160)).max(20), imageUrl: opt, url: opt, availability, isIntegrated: z.boolean(), sortOrder: sort, isActive: z.boolean() }),
  },
  payments: {
    model: "paymentMethod", order: { sortOrder: "asc" },
    schema: z.object({ key: txt(60).regex(/^[a-z0-9-]+$/), nameAr: txt(120).min(1), nameEn: txt(120).min(1), kind: z.enum(["CARD", "WALLET", "BANK", "CRYPTO", "OTHER"]), descAr: txt(1000), descEn: txt(1000), logoUrl: opt, processingTimeAr: txt(120), processingTimeEn: txt(120), isIntegrated: z.boolean(), depositEnabled: z.boolean(), withdrawalEnabled: z.boolean(), minAmount: money, maxAmount: money, feeFixed: money, feePercent: z.string().regex(/^\d{0,2}(\.\d{1,4})?$/).nullable().optional().transform((v) => v || null), sortOrder: sort, isActive: z.boolean() }),
  },
  promotions: {
    model: "promotion", order: { sortOrder: "asc" },
    schema: z.object({ titleAr: txt(160).min(1), titleEn: txt(160).min(1), descAr: txt(1000), descEn: txt(1000), termsAr: txt(8000), termsEn: txt(8000), imageUrl: opt, bonusPercent: z.string().regex(/^\d{0,3}(\.\d{1,2})?$/).nullable().optional().transform((v) => v || null), ctaUrl: opt, startsAt: date, endsAt: date, isActive: z.boolean(), isAuthorized: z.boolean(), sortOrder: sort }),
  },
  articles: {
    model: "article", order: { publishedAt: "desc" },
    schema: z.object({ slug: txt(80).regex(/^[a-z0-9-]+$/), kind: z.enum(["NEWS", "EDUCATION"]), category: txt(60), titleAr: txt(200).min(1), titleEn: txt(200).min(1), excerptAr: txt(500), excerptEn: txt(500), bodyAr: txt(20000), bodyEn: txt(20000), imageUrl: opt,
      videoUrl: z.string().trim().max(200).refine((s) => s === "" || /^https:\/\/www\.youtube-nocookie\.com\/embed\/[\w-]+$/.test(s), { message: "video_url_invalid" }).nullable().optional().transform((v) => v || null),
      sourceUrl: opt, publishedAt: z.string().max(40).transform((v) => new Date(v)), isPublished: z.boolean(), sortOrder: sort }),
  },
  legal: {
    model: "legalDocument", order: { slug: "asc" },
    schema: z.object({ slug: txt(60).regex(/^[a-z0-9-]+$/), titleAr: txt(200).min(1), titleEn: txt(200).min(1), bodyAr: txt(60000), bodyEn: txt(60000), version: txt(40), isPublished: z.boolean() }),
  },
  faqs: {
    model: "faq", order: { sortOrder: "asc" },
    schema: z.object({ questionAr: txt(300).min(1), questionEn: txt(300).min(1), answerAr: txt(4000), answerEn: txt(4000), category: txt(40), sortOrder: sort, isActive: z.boolean() }),
  },
  social: {
    model: "socialLink", order: { sortOrder: "asc" },
    schema: z.object({ platform: txt(40).min(1), url: safeUrl.refine((s) => /^https:\/\//.test(s), { message: "https_required" }), sortOrder: sort, isActive: z.boolean() }),
  },
} as const;

export type CollectionName = keyof typeof COLLECTIONS;
export const isCollection = (n: string): n is CollectionName => n in COLLECTIONS;

/** Fields whose change publishes something to the public site; they need cms.publish. */
export const PUBLISH_FIELDS = ["isActive", "isPublished", "isAuthorized"];

// Prisma delegates share the same method shapes; a narrow structural type keeps the generic routes typed.
type Delegate = {
  findMany(a: object): Promise<Record<string, unknown>[]>;
  findUnique(a: object): Promise<Record<string, unknown> | null>;
  create(a: object): Promise<{ id: string }>;
  update(a: object): Promise<Record<string, unknown>>;
  delete(a: object): Promise<unknown>;
};
export const delegate = (model: string) => (prisma as unknown as Record<string, Delegate>)[model];
