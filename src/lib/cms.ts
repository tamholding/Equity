import { prisma } from "./db";
import { getSettings } from "./settings";
import type { Locale } from "./i18n";

export type SectionView = { key: string; type: string; content: Record<string, unknown> };

type SectionContent = { ar: Record<string, unknown>; en: Record<string, unknown> };
type SectionDraft = SectionContent & { enabled?: boolean; sortOrder?: number };

/** Everything the landing page renders. `preview` shows drafts (staff with cms.view only). */
export async function loadSite(locale: Locale, preview = false) {
  const now = new Date();
  const [settings, sectionRows, products, platforms, payments, promotions, news, education, faqs, legal, social] =
    await Promise.all([
      getSettings({ draft: preview }),
      prisma.websiteSection.findMany(),
      prisma.product.findMany({ where: { isActive: true }, orderBy: { sortOrder: "asc" } }),
      prisma.platform.findMany({ where: { isActive: true }, orderBy: { sortOrder: "asc" } }),
      prisma.paymentMethod.findMany({ where: { isActive: true }, orderBy: { sortOrder: "asc" } }),
      prisma.promotion.findMany({
        where: {
          isActive: true, isAuthorized: true,
          AND: [{ OR: [{ startsAt: null }, { startsAt: { lte: now } }] }, { OR: [{ endsAt: null }, { endsAt: { gt: now } }] }],
        },
        orderBy: { sortOrder: "asc" },
      }),
      prisma.article.findMany({ where: { kind: "NEWS", isPublished: true }, orderBy: { publishedAt: "desc" }, take: 6 }),
      prisma.article.findMany({ where: { kind: "EDUCATION", isPublished: true }, orderBy: { sortOrder: "asc" }, take: 8 }),
      prisma.faq.findMany({ where: { isActive: true }, orderBy: { sortOrder: "asc" } }),
      prisma.legalDocument.findMany({ where: { isPublished: true }, select: { slug: true, titleAr: true, titleEn: true } }),
      prisma.socialLink.findMany({ where: { isActive: true }, orderBy: { sortOrder: "asc" } }),
    ]);

  const sections: SectionView[] = sectionRows
    .map((s) => {
      const draft = preview ? (s.draft as SectionDraft | null) : null;
      const enabled = draft?.enabled ?? s.enabled;
      const order = draft?.sortOrder ?? s.sortOrder;
      const content = (draft ?? (s.content as SectionContent))[locale] ?? {};
      return { key: s.key, type: s.type, enabled, order, content };
    })
    .filter((s) => s.enabled)
    .sort((a, b) => a.order - b.order)
    .map(({ key, type, content }) => ({ key, type, content }));

  const ser = <T,>(v: T) => JSON.parse(JSON.stringify(v)) as T;
  return ser({ settings, sections, products, platforms, payments, promotions, news, education, faqs, legal, social });
}

export type SiteData = Awaited<ReturnType<typeof loadSite>>;
