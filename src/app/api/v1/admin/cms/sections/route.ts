import { NextRequest } from "next/server";
import { z } from "zod";
import { prisma } from "@/lib/db";
import { json, readJson, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";
import { audit } from "@/lib/audit";

export const GET = route(async (req: NextRequest) => {
  await requireStaff(req, "cms.view");
  return json({ items: await prisma.websiteSection.findMany({ orderBy: { sortOrder: "asc" } }) });
});

/** Adds a custom section (as a hidden draft until published). */
export const POST = route(async (req: NextRequest) => {
  const ctx = await requireStaff(req, "cms.edit");
  const { titleAr, titleEn } = await readJson(req, z.object({ titleAr: z.string().trim().min(1).max(160), titleEn: z.string().trim().min(1).max(160) }));
  const max = await prisma.websiteSection.aggregate({ _max: { sortOrder: true } });
  const content = { ar: { title: titleAr, body: "", eyebrow: "", image: "" }, en: { title: titleEn, body: "", eyebrow: "", image: "" } };
  const s = await prisma.websiteSection.create({
    data: { key: `custom-${Date.now().toString(36)}`, type: "custom", sortOrder: (max._max.sortOrder ?? 0) + 10, enabled: false, content, draft: { ...content, enabled: true, sortOrder: (max._max.sortOrder ?? 0) + 10 } },
  });
  await audit(ctx, { action: "cms.section.created", entityType: "WebsiteSection", entityId: s.id, after: s });
  return json(s, 201);
});

/** Reorders sections: stored in each draft until publish. */
export const PUT = route(async (req: NextRequest) => {
  const ctx = await requireStaff(req, "cms.edit");
  const { keys } = await readJson(req, z.object({ keys: z.array(z.string().max(80)).max(60) }));
  const rows = await prisma.websiteSection.findMany();
  await prisma.$transaction(keys.map((k, i) => {
    const r = rows.find((x) => x.key === k);
    const draft = (r?.draft as Record<string, unknown> | null) ?? { ...(r?.content as object), enabled: r?.enabled };
    return prisma.websiteSection.update({ where: { key: k }, data: { draft: { ...draft, sortOrder: (i + 1) * 10 } } });
  }));
  await audit(ctx, { action: "cms.sections.reordered_draft", entityType: "WebsiteSection", after: { keys } });
  return json({ ok: true });
});
