import { NotificationType } from "@prisma/client";
import { prisma, Tx } from "./db";

export type Bilingual = { ar: string; en: string };

export async function notify(
  userId: string, type: NotificationType, title: Bilingual, body: Bilingual, db: Tx | typeof prisma = prisma,
) {
  await db.notification.create({
    data: { userId, type, titleAr: title.ar, titleEn: title.en, bodyAr: body.ar, bodyEn: body.en },
  });
}
