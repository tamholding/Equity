// Bootstrap seed — idempotent, safe in every environment.
// Creates permissions, roles, default settings and website content (only when
// missing) and the first Super Admin (only when no staff exists).
import { PrismaClient, Prisma } from "@prisma/client";
import { hash } from "@node-rs/argon2";
import { ALL_PERMISSIONS, PERMISSION_GROUP, ROLES } from "../src/lib/permissions";
import { DEFAULTS } from "../src/lib/settings";
import { DEFAULT_SECTIONS } from "../src/lib/cms-sections";
import { FAQS, LEGAL, PAYMENT_METHODS, PLATFORMS, PRODUCTS } from "./seed-data";

const prisma = new PrismaClient();

async function main() {
  for (const key of ALL_PERMISSIONS) {
    await prisma.permission.upsert({ where: { key }, update: {}, create: { key, group: PERMISSION_GROUP[key] } });
  }
  const perms = await prisma.permission.findMany();
  for (const [key, r] of Object.entries(ROLES)) {
    const existing = await prisma.role.findUnique({ where: { key } });
    if (existing) {
      if (key === "SUPER_ADMIN") {
        // Super Admin always holds every permission.
        await prisma.rolePermission.createMany({
          data: perms.map((p) => ({ roleId: existing.id, permissionId: p.id })), skipDuplicates: true,
        });
      }
      continue;
    }
    await prisma.role.create({
      data: {
        key, nameEn: r.nameEn, nameAr: r.nameAr, isSystem: true, isStaff: r.isStaff,
        permissions: { create: perms.filter((p) => r.grants.includes(p.key)).map((p) => ({ permissionId: p.id })) },
      },
    });
  }

  for (const [key, value] of Object.entries(DEFAULTS)) {
    await prisma.websiteSetting.upsert({ where: { key }, update: {}, create: { key, value: value as Prisma.InputJsonValue } });
  }
  let order = 10;
  for (const s of DEFAULT_SECTIONS) {
    await prisma.websiteSection.upsert({
      where: { key: s.key }, update: {},
      create: { key: s.key, type: s.type, sortOrder: order, enabled: true, content: { ar: s.ar, en: s.en } as Prisma.InputJsonValue, publishedAt: new Date() },
    });
    order += 10;
  }

  if ((await prisma.product.count()) === 0) {
    await prisma.product.createMany({ data: PRODUCTS.map((p, i) => ({ ...p, sortOrder: i, availability: "COMING_SOON" as const })) });
  }
  if ((await prisma.platform.count()) === 0) {
    await prisma.platform.createMany({ data: PLATFORMS.map((p, i) => ({ ...p, sortOrder: i })) });
  }
  if ((await prisma.paymentMethod.count()) === 0) {
    await prisma.paymentMethod.createMany({ data: PAYMENT_METHODS.map((p, i) => ({ ...p, sortOrder: i })) });
  }
  for (const d of LEGAL) {
    await prisma.legalDocument.upsert({ where: { slug: d.slug }, update: {}, create: d });
  }
  if ((await prisma.faq.count()) === 0) {
    await prisma.faq.createMany({ data: FAQS.map((f, i) => ({ ...f, sortOrder: i })) });
  }

  const staffCount = await prisma.user.count({ where: { kind: "STAFF" } });
  if (staffCount === 0) {
    const email = (process.env.BOOTSTRAP_ADMIN_EMAIL ?? "").trim().toLowerCase();
    const password = process.env.BOOTSTRAP_ADMIN_PASSWORD ?? "";
    if (!email || password.length < 10 || password === "change-me") {
      throw new Error("Set BOOTSTRAP_ADMIN_EMAIL and a strong BOOTSTRAP_ADMIN_PASSWORD to create the first Super Admin.");
    }
    const role = await prisma.role.findUniqueOrThrow({ where: { key: "SUPER_ADMIN" } });
    await prisma.user.create({
      data: {
        email, fullName: "Super Admin", kind: "STAFF", status: "ACTIVE", roleId: role.id, locale: "ar",
        passwordHash: await hash(password, { memoryCost: 19456, timeCost: 2, parallelism: 1 }),
        emailVerifiedAt: new Date(),
      },
    });
    console.log(JSON.stringify({ msg: "bootstrap_super_admin_created", email }));
  }
  console.log(JSON.stringify({ msg: "bootstrap_seed_done" }));
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
