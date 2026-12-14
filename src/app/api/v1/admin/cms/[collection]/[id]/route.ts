import { NextRequest } from "next/server";
import { z } from "zod";
import { ApiError, json, readJson, route } from "@/lib/http";
import { can, requireStaff } from "@/lib/auth/guard";
import { audit } from "@/lib/audit";
import { COLLECTIONS, delegate, isCollection, PUBLISH_FIELDS } from "@/lib/cms-admin";

export const PATCH = route<{ collection: string; id: string }>(async (req: NextRequest, { collection, id }) => {
  const ctx = await requireStaff(req, "cms.edit");
  if (!isCollection(collection)) throw new ApiError(404, "not_found");
  const c = COLLECTIONS[collection];
  const before = await delegate(c.model).findUnique({ where: { id } });
  if (!before) throw new ApiError(404, "not_found");
  const data = (await readJson(req, (c.schema as unknown as z.AnyZodObject).partial() as never)) as Record<string, unknown>;
  if (PUBLISH_FIELDS.some((f) => f in data && data[f] !== before[f]) && !can(ctx, "cms.publish")) throw new ApiError(403, "forbidden", { permission: "cms.publish" });
  const after = await delegate(c.model).update({ where: { id }, data });
  await audit(ctx, { action: `cms.${collection}.updated`, entityType: c.model, entityId: id, before, after });
  return json(after);
});

export const DELETE = route<{ collection: string; id: string }>(async (req: NextRequest, { collection, id }) => {
  const ctx = await requireStaff(req, "cms.publish");
  if (!isCollection(collection)) throw new ApiError(404, "not_found");
  const c = COLLECTIONS[collection];
  const before = await delegate(c.model).findUnique({ where: { id } });
  if (!before) throw new ApiError(404, "not_found");
  if (collection === "payments") throw new ApiError(409, "payment_method_in_use_disable_instead");
  await delegate(c.model).delete({ where: { id } });
  await audit(ctx, { action: `cms.${collection}.deleted`, entityType: c.model, entityId: id, before });
  return json({ ok: true });
});
