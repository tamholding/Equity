// Demo environment seed. Refuses to run with APP_ENV=production.
// Every record created here is flagged isDemo and clearly labelled "(Demo)".
// Idempotent: does nothing when the demo clients already exist.
import { PrismaClient, Prisma } from "@prisma/client";
import { hash } from "@node-rs/argon2";
import { DEMO_CLIENTS, DEMO_STAFF, demoTotpSecret, prng } from "../src/lib/demo";
import { encryptSecret } from "../src/lib/auth/crypto";
import { createTransaction } from "../src/lib/ledger-post";
import { TxTypeKey } from "../src/lib/ledger-math";
import { EDUCATION_ARTICLES } from "./seed-articles";

const prisma = new PrismaClient();
const ARGON = { memoryCost: 19456, timeCost: 2, parallelism: 1 };

async function main() {
  if (process.env.APP_ENV === "production") throw new Error("Demo seed is disabled in production.");
  const password = process.env.DEMO_PASSWORD ?? "";
  if (password.length < 10 || password === "change-me") throw new Error("Set a strong DEMO_PASSWORD.");
  // Demo only: a manual (non-integrated) bank transfer so clients can raise deposit/withdrawal requests.
  // Integrated gateways stay disabled until real credentials exist.
  await prisma.paymentMethod.updateMany({ where: { key: "bank-transfer", isIntegrated: false }, data: { isActive: true, depositEnabled: true, withdrawalEnabled: true } });
  if (await prisma.user.findUnique({ where: { email: DEMO_CLIENTS[0].email } })) {
    console.log(JSON.stringify({ msg: "demo_seed_skipped_exists" }));
    return;
  }
  const passwordHash = await hash(password, ARGON);
  const roles = Object.fromEntries((await prisma.role.findMany()).map((r) => [r.key, r.id]));

  for (const s of DEMO_STAFF) {
    await prisma.user.create({
      data: {
        email: s.email, fullName: s.fullName, kind: "STAFF", status: "ACTIVE", roleId: roles[s.role], locale: "ar",
        passwordHash, isDemo: true, emailVerifiedAt: new Date(),
        totpSecretEnc: encryptSecret(demoTotpSecret(s.email, password)), totpEnabledAt: new Date(),
      },
    });
  }

  const now = new Date();
  const day = 86400_000;
  for (const [ci, c] of DEMO_CLIENTS.entries()) {
    const rnd = prng(1000 + ci * 77);
    const created = new Date(now.getTime() - (120 + ci * 15) * day);
    const user = await prisma.user.create({
      data: {
        email: c.email, fullName: c.fullName, kind: "CLIENT", status: "ACTIVE", roleId: roles.CLIENT, locale: ci === 1 ? "en" : "ar",
        passwordHash, isDemo: true, emailVerifiedAt: created, createdAt: created,
        profile: { create: { phone: c.phone, country: c.country, city: "", kycStatus: "VERIFIED" } },
      },
    });
    const account = await prisma.clientAccount.create({
      data: { accountNumber: `DEMO-${100001 + ci}`, userId: user.id, currency: c.currency, status: "ACTIVE", isDemo: true, label: "Demo account", createdAt: created },
    });
    const post = (type: TxTypeKey, amount: string, at: Date, description: string, extra: Partial<{ direction: "CREDIT" | "DEBIT"; reason: string }> = {}) =>
      createTransaction(null, {
        accountId: account.id, type, amount: new Prisma.Decimal(amount), currency: c.currency, occurredAt: at,
        description: `${description} (Demo)`, source: "DEMO_SEED", externalReference: type.startsWith("TRADING") ? `DEMO-${Math.floor(rnd() * 1e9)}` : null,
        ...extra,
      });

    await post("OPENING_BALANCE", c.opening, new Date(created.getTime() + 3600_000), "Opening balance");
    const daysBack = Math.round((now.getTime() - created.getTime()) / day);
    for (let d = daysBack - 1; d >= 0; d--) {
      const base = new Date(now.getTime() - d * day);
      const at = (h: number) => {
        const t = new Date(base);
        t.setUTCHours(h, Math.floor(rnd() * 59), 0, 0);
        return t.getTime() > now.getTime() ? new Date(now.getTime() - 60_000) : t;
      };
      const wd = base.getUTCDay();
      if (wd === 5 || wd === 6) continue;
      const scale = Number(c.opening) / 25000;
      if (rnd() < 0.72) {
        const won = rnd() < 0.56 || d <= 1;
        const amt = ((30 + rnd() * 420) * scale).toFixed(2);
        await post(won ? "TRADING_PROFIT" : "TRADING_LOSS", amt, at(8), won ? "Closed position profit" : "Closed position loss");
        if (d <= 1) await post("TRADING_LOSS", ((15 + rnd() * 120) * scale).toFixed(2), at(6), "Closed position loss");
      }
      if (rnd() < 0.05) await post("DEPOSIT", ((1000 + rnd() * 4000) * scale).toFixed(2), at(10), "Bank transfer deposit");
      if (rnd() < 0.03) await post("WITHDRAWAL", ((500 + rnd() * 1500) * scale).toFixed(2), at(12), "Withdrawal to bank account");
      if (rnd() < 0.04) await post("COMMISSION", (5 + rnd() * 25).toFixed(2), at(7), "Trading commission");
    }
    await post("FEE", "15.00", new Date(now.getTime() - 20 * day), "Monthly account fee");
    await post("BONUS", "100.00", new Date(now.getTime() - 40 * day), "Loyalty bonus");

    // Requests in several states (balance untouched until executed).
    const bank = await prisma.paymentMethod.findUnique({ where: { key: "bank-transfer" } });
    const methods = [bank, bank];
    await prisma.depositRequest.create({
      data: { reference: `DR-DEMO-${ci}1`, accountId: account.id, userId: user.id, amount: new Prisma.Decimal("2000"), currency: c.currency, paymentMethodId: methods[0]?.id, status: "PENDING", clientNote: "Transfer sent today (Demo)" },
    });
    await prisma.withdrawalRequest.create({
      data: { reference: `WR-DEMO-${ci}1`, accountId: account.id, userId: user.id, amount: new Prisma.Decimal("750"), currency: c.currency, paymentMethodId: methods[1]?.id, destinationDetails: "Bank account ending 4411 (Demo)", status: "UNDER_REVIEW" },
    });
    // Keep only the latest notifications generated during seeding.
    const keep = await prisma.notification.findMany({ where: { userId: user.id }, orderBy: { createdAt: "desc" }, take: 6, select: { id: true } });
    await prisma.notification.deleteMany({ where: { userId: user.id, id: { notIn: keep.map((k) => k.id) } } });
    await prisma.notification.create({
      data: { userId: user.id, type: "ADMIN_MESSAGE", titleAr: "مرحبًا بك في البيئة التجريبية", titleEn: "Welcome to the demo environment", bodyAr: "جميع البيانات في هذا الحساب افتراضية لأغراض الاختبار.", bodyEn: "All data in this account is fictitious, for testing only." },
    });
  }

  if ((await prisma.article.count({ where: { kind: "EDUCATION" } })) === 0) {
    await prisma.article.createMany({ data: EDUCATION_ARTICLES });
  }
  console.log(JSON.stringify({ msg: "demo_seed_done", staff: DEMO_STAFF.length, clients: DEMO_CLIENTS.length }));
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
