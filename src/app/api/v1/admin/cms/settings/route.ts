import { NextRequest } from "next/server";
import { z } from "zod";
import { Prisma } from "@prisma/client";
import { prisma } from "@/lib/db";
import { ApiError, json, readJson, route } from "@/lib/http";
import { requireStaff } from "@/lib/auth/guard";
import { audit } from "@/lib/audit";
import { assertSafeContent } from "@/lib/cms-admin";
import { DEFAULTS, DRAFTABLE, getSetting } from "@/lib/settings";
import { ARABIC_FONTS, LATIN_FONTS } from "@/lib/theme";

const hex = z.string().regex(/^#[0-9a-fA-F]{6}$/);

/** Brand, theme, contact and SEO settings, with a draft for preview before publishing. */
export const GET = route(async (req: NextRequest) => {
  await requireStaff(req, "cms.view");
  const rows = await prisma.websiteSetting.findMany({ where: { key: { in: DRAFTABLE } } });
  const out: Record<string, { value: unknown; draft: unknown }> = {};
  for (const k of DRAFTABLE) {
    const r = rows.find((x) => x.key === k);
    out[k] = { value: await getSetting(k), draft: r?.draft ? { ...DEFAULTS[k], ...(r.draft as object) } : null };
  }
  return json({ settings: out, fonts: { latin: LATIN_FONTS, arabic: ARABIC_FONTS } });
});

export const PUT = route(async (req: NextRequest) => {
  const b = await readJson(req, z.object({ key: z.enum(DRAFTABLE as [string, ...string[]]), value: z.record(z.unknown()).optional(), action: z.enum(["draft", "publish", "discard"]) }));
  const ctx = await requireStaff(req, b.action === "publish" ? "cms.publish" : "cms.edit");
  const key = b.key as (typeof DRAFTABLE)[number];
  const row = await prisma.websiteSetting.findUnique({ where: { key } });
  if (b.action === "draft") {
    if (!b.value) throw new ApiError(422, "value_required");
    assertSafeContent(b.value);
    const allowed = Object.keys(DEFAULTS[key]);
    const value = Object.fromEntries(Object.entries(b.value).filter(([k]) => allowed.includes(k)));
    if (key === "theme") {
      for (const [k, v] of Object.entries(value)) if (/^(primary|accent|navy|surface|text|muted|profit|loss)/.test(k) && !hex.safeParse(v).success) throw new ApiError(422, "invalid_color", { field: k });
      if (value.fontLatin && !(LATIN_FONTS as readonly string[]).includes(String(value.fontLatin))) throw new ApiError(422, "invalid_font");
      if (value.fontArabic && !(ARABIC_FONTS as readonly string[]).includes(String(value.fontArabic))) throw new ApiError(422, "invalid_font");
      if (value.radius && !/^\d{1,2}$/.test(String(value.radius))) throw new ApiError(422, "invalid_radius");
    }
    const draft = { ...((row?.draft as object) ?? (row?.value as object) ?? {}), ...value };
    await prisma.websiteSetting.upsert({ where: { key }, update: { draft: draft as Prisma.InputJsonValue }, create: { key, value: DEFAULTS[key] as Prisma.InputJsonValue, draft: draft as Prisma.InputJsonValue } });
    await audit(ctx, { action: `settings.${key}.draft_saved`, entityType: "WebsiteSetting", entityId: key, before: row?.draft, after: draft });
    return json({ ok: true });
  }
  if (!row?.draft) return json({ ok: true, unchanged: true });
  if (b.action === "discard") {
    await prisma.websiteSetting.update({ where: { key }, data: { draft: Prisma.DbNull } });
    await audit(ctx, { action: `settings.${key}.draft_discarded`, entityType: "WebsiteSetting", entityId: key, before: row.draft });
    return json({ ok: true });
  }
  await prisma.websiteSetting.update({ where: { key }, data: { value: row.draft as Prisma.InputJsonValue, draft: Prisma.DbNull } });
  await audit(ctx, { action: `settings.${key}.published`, entityType: "WebsiteSetting", entityId: key, before: row.value, after: row.draft });
  return json({ ok: true });
});
