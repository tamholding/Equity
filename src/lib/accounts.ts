import { AccountStatus } from "@prisma/client";
import { randomInt } from "node:crypto";
import { prisma, Tx } from "./db";
import { ApiError } from "./http";
import { getSetting } from "./settings";

/** Creates a client account with a unique number (PREFIX-NNNNNNNN) unless one is given. */
export async function createClientAccount(
  userId: string, currency: string, accountNumber: string | null, status: AccountStatus = "PENDING", db: Tx | typeof prisma = prisma,
) {
  const sys = await getSetting("system");
  if (!sys.currencies.includes(currency)) throw new ApiError(422, "currency_not_allowed");
  if (accountNumber) {
    if (!/^[A-Z0-9-]{4,24}$/.test(accountNumber)) throw new ApiError(422, "invalid_account_number");
    return db.clientAccount.create({ data: { userId, currency, accountNumber, status } });
  }
  for (let i = 0; i < 8; i++) {
    const num = `${sys.accountPrefix}-${randomInt(10_000_000, 99_999_999)}`;
    if (!(await db.clientAccount.findUnique({ where: { accountNumber: num } }))) {
      return db.clientAccount.create({ data: { userId, currency, accountNumber: num, status } });
    }
  }
  throw new ApiError(500, "account_number_generation_failed");
}
