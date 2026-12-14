// Pure ledger arithmetic. No database access — unit tested in tests/unit.
// All amounts use Prisma.Decimal (decimal.js); never JS floating point.
import { Prisma } from "@prisma/client";

export const D = (v: Prisma.Decimal.Value) => new Prisma.Decimal(v);
export const ZERO = D(0);

export type TxTypeKey =
  | "OPENING_BALANCE" | "DEPOSIT" | "WITHDRAWAL" | "TRADING_PROFIT" | "TRADING_LOSS"
  | "BALANCE_CREDIT" | "BALANCE_DEBIT" | "BONUS" | "COMMISSION" | "FEE" | "REFUND"
  | "ADJUSTMENT" | "REVERSAL";
export type Direction = "CREDIT" | "DEBIT";

/** Natural direction of each type. ADJUSTMENT has none (chosen per entry); REVERSAL is the opposite of its original. */
export const NATURAL_DIRECTION: Partial<Record<TxTypeKey, Direction>> = {
  OPENING_BALANCE: "CREDIT",
  DEPOSIT: "CREDIT",
  TRADING_PROFIT: "CREDIT",
  BALANCE_CREDIT: "CREDIT",
  BONUS: "CREDIT",
  REFUND: "CREDIT",
  WITHDRAWAL: "DEBIT",
  TRADING_LOSS: "DEBIT",
  BALANCE_DEBIT: "DEBIT",
  COMMISSION: "DEBIT",
  FEE: "DEBIT",
};

/** Types an operator may record directly (REVERSAL is created only through the reverse action). */
export const MANUAL_TYPES: TxTypeKey[] = [
  "OPENING_BALANCE", "DEPOSIT", "WITHDRAWAL", "TRADING_PROFIT", "TRADING_LOSS",
  "BALANCE_CREDIT", "BALANCE_DEBIT", "BONUS", "COMMISSION", "FEE", "REFUND", "ADJUSTMENT",
];

/** Trading results must carry evidence (external reference or document) on real accounts. */
export const EVIDENCE_REQUIRED: TxTypeKey[] = ["TRADING_PROFIT", "TRADING_LOSS", "DEPOSIT", "WITHDRAWAL"];

export function signedAmount(direction: Direction, amount: Prisma.Decimal): Prisma.Decimal {
  return direction === "CREDIT" ? amount : amount.neg();
}

export type Group = { effectiveType: TxTypeKey; direction: Direction; sum: Prisma.Decimal };

export type Summary = {
  opening: Prisma.Decimal;
  deposits: Prisma.Decimal;
  withdrawals: Prisma.Decimal;
  profit: Prisma.Decimal;
  loss: Prisma.Decimal;
  credits: Prisma.Decimal;
  debits: Prisma.Decimal;
  /** profit − loss */
  netProfit: Prisma.Decimal;
  /** Sum of every signed movement = change in balance over the range. */
  netChange: Prisma.Decimal;
};

/**
 * Folds grouped sums into reporting categories.
 * Reversals and linked adjustments carry the original's effectiveType, so they
 * reduce (or increase) the category they correct. Deposits are never profit and
 * withdrawals are never losses.
 */
export function summarize(groups: Group[]): Summary {
  const s: Summary = {
    opening: ZERO, deposits: ZERO, withdrawals: ZERO, profit: ZERO, loss: ZERO,
    credits: ZERO, debits: ZERO, netProfit: ZERO, netChange: ZERO,
  };
  for (const g of groups) {
    const signed = signedAmount(g.direction, g.sum);
    s.netChange = s.netChange.add(signed);
    switch (g.effectiveType) {
      case "OPENING_BALANCE":
        s.opening = s.opening.add(signed);
        break;
      case "DEPOSIT":
        s.deposits = s.deposits.add(signed);
        break;
      case "WITHDRAWAL":
        s.withdrawals = s.withdrawals.sub(signed);
        break;
      case "TRADING_PROFIT":
        s.profit = s.profit.add(signed);
        break;
      case "TRADING_LOSS":
        s.loss = s.loss.sub(signed);
        break;
      case "BALANCE_CREDIT":
      case "BONUS":
      case "REFUND":
        s.credits = s.credits.add(signed);
        break;
      case "BALANCE_DEBIT":
      case "COMMISSION":
      case "FEE":
        s.debits = s.debits.sub(signed);
        break;
      case "ADJUSTMENT":
      case "REVERSAL":
        if (g.direction === "CREDIT") s.credits = s.credits.add(g.sum);
        else s.debits = s.debits.add(g.sum);
        break;
    }
  }
  s.netProfit = s.profit.sub(s.loss);
  return s;
}

/**
 * Total Balance = Opening + Deposits + Profits + Credits − Withdrawals − Losses − Debits(fees, approved debits).
 * Equal to summary.netChange over all time; computed explicitly as a cross-check.
 */
export function totalFromSummary(s: Summary): Prisma.Decimal {
  return s.opening.add(s.deposits).add(s.profit).add(s.credits).sub(s.withdrawals).sub(s.loss).sub(s.debits);
}

/**
 * Period performance (simple Modified Dietz):
 *   (profit − loss) / (balance at start + ½ × net external flows) × 100.
 * External flows = opening + deposits − withdrawals + credits − debits within the period.
 * Returns null when the denominator is not positive.
 */
export function performancePct(startBalance: Prisma.Decimal, s: Summary): Prisma.Decimal | null {
  const flows = s.opening.add(s.deposits).sub(s.withdrawals).add(s.credits).sub(s.debits);
  const denom = startBalance.add(flows.div(2));
  if (denom.lte(0)) return null;
  return s.netProfit.div(denom).mul(100).toDecimalPlaces(2);
}

export function money(v: Prisma.Decimal | null | undefined): string {
  return (v ?? ZERO).toFixed(2);
}

/** Validates a user-entered amount string: positive, max 4 decimals, max 16 integer digits. */
export function parseAmount(input: unknown): Prisma.Decimal | null {
  if (typeof input !== "string" && typeof input !== "number") return null;
  const str = String(input).trim();
  if (!/^\d{1,16}(\.\d{1,4})?$/.test(str)) return null;
  const d = D(str);
  return d.gt(0) ? d : null;
}
