import { NextRequest } from "next/server";
import { ApiError, json, readJson, route } from "@/lib/http";
import { can, requireStaff } from "@/lib/auth/guard";
import { audit } from "@/lib/audit";
import { COLLECTIONS, delegate, isCollection, PUBLISH_FIELDS } from "@/lib/cms-admin";

export const GET = route<{ collection: string }>(async (req: NextRequest, { collection }) => {
  await requireStaff(req, "cms.view");
  if (!isCollection(collection)) throw new ApiError(404, "not_found");
  const c = COLLECTIONS[collection];
  return json({ items: await delegate(c.model).findMany({ orderBy: c.order }) });
});

export const POST = route<{ collection: string }>(async (req: NextRequest, { collection }) => {
  const ctx = await requireStaff(req, "cms.edit");
  if (!isCollection(collection)) throw new ApiError(404, "not_found");
  const c = COLLECTIONS[collection];
  const data = (await readJson(req, c.schema as never)) as Record<string, unknown>;
  if (PUBLISH_FIELDS.some((f) => data[f] === true) && !can(ctx, "cms.publish")) throw new ApiError(403, "forbidden", { permission: "cms.publish" });
  const row = await delegate(c.model).create({ data });
  await audit(ctx, { action: `cms.${collection}.created`, entityType: c.model, entityId: row.id, after: row });
  return json(row, 201);
});
