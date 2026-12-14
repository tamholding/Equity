import { NextRequest } from "next/server";
import { z } from "zod";
import { Prisma } from "@prisma/client";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";
import { audit } from "@/lib/audit";
import { assertSafeContent } from "@/lib/cms-admin";

type Draft = { ar: object; en: object; enabled: boolean; sortOrder: number };

async function section(key: string) {
  const s = await prisma.websiteSection.findUnique({ where: { key } });
  if (!s) throw new ApiError(404, "not_found");
  return s;
}
const currentDraft = (s: Awaited<ReturnType<typeof section>>): Draft =>
  ({ ...(s.content as { ar: object; en: object }), enabled: s.enabled, sortOrder: s.sortOrder, ...((s.draft as object | null) ?? {}) }) as Draft;

/** Saves a draft (content per language, visibility). The public site is unchanged until publish. */
export const PUT = route<{ key: string }>(async (req: NextRequest, { key }) => {
  const ctx = await requireStaff(req, "cms.edit");
  const b = await readJson(req, z.object({ ar: z.record(z.unknown()).optional(), en: z.record(z.unknown()).optional(), enabled: z.boolean().optional() }));
  assertSafeContent(b);
  const s = await section(key);
  const d = currentDraft(s);
  const draft = { ...d, ...(b.ar ? { ar: b.ar } : {}), ...(b.en ? { en: b.en } : {}), ...(b.enabled !== undefined ? { enabled: b.enabled } : {}) };
  await prisma.websiteSection.update({ where: { key }, data: { draft: draft as Prisma.InputJsonValue } });
  await audit(ctx, { action: "cms.section.draft_saved", entityType: "WebsiteSection", entityId: s.id, before: s.draft, after: draft });
  return json({ ok: true });
});

/** publish | discard */
export const POST = route<{ key: string }>(async (req: NextRequest, { key }) => {
  const { action } = await readJson(req, z.object({ action: z.enum(["publish", "discard"]) }));
  const ctx = await requireStaff(req, action === "publish" ? "cms.publish" : "cms.edit");
  const s = await section(key);
  if (!s.draft) return json({ ok: true, unchanged: true });
  if (action === "discard") {
    await prisma.websiteSection.update({ where: { key }, data: { draft: Prisma.DbNull } });
    await audit(ctx, { action: "cms.section.draft_discarded", entityType: "WebsiteSection", entityId: s.id, before: s.draft });
    return json({ ok: true });
  }
  const d = currentDraft(s);
  const after = await prisma.websiteSection.update({
    where: { key }, data: { content: { ar: d.ar, en: d.en } as Prisma.InputJsonValue, enabled: d.enabled, sortOrder: d.sortOrder, draft: Prisma.DbNull, publishedAt: new Date() },
  });
  await audit(ctx, { action: "cms.section.published", entityType: "WebsiteSection", entityId: s.id, before: { content: s.content, enabled: s.enabled, sortOrder: s.sortOrder }, after: { content: after.content, enabled: after.enabled, sortOrder: after.sortOrder } });
  return json({ ok: true });
});

export const DELETE = route<{ key: string }>(async (req: NextRequest, { key }) => {
  const ctx = await requireStaff(req, "cms.publish");
  const s = await section(key);
  if (s.type !== "custom") throw new ApiError(409, "builtin_section_hide_instead");
  await prisma.websiteSection.delete({ where: { key } });
  await audit(ctx, { action: "cms.section.deleted", entityType: "WebsiteSection", entityId: s.id, before: s });
  return json({ ok: true });
});
