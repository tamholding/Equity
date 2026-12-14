// Bilingual labels for enums, shared by server (PDF, e-mail, notifications) and UI.
type L = { ar: string; en: string };

export const TX_LABELS: Record<string, L> = {
  OPENING_BALANCE: { ar: "رصيد افتتاحي", en: "Opening balance" },
  DEPOSIT: { ar: "إيداع", en: "Deposit" },
  WITHDRAWAL: { ar: "سحب", en: "Withdrawal" },
  TRADING_PROFIT: { ar: "ربح تداول", en: "Trading profit" },
  TRADING_LOSS: { ar: "خسارة تداول", en: "Trading loss" },
  BALANCE_CREDIT: { ar: "إضافة رصيد", en: "Balance credit" },
  BALANCE_DEBIT: { ar: "خصم رصيد", en: "Balance debit" },
  BONUS: { ar: "مكافأة", en: "Bonus" },
  COMMISSION: { ar: "عمولة", en: "Commission" },
  FEE: { ar: "رسوم", en: "Fee" },
  REFUND: { ar: "استرداد", en: "Refund" },
  ADJUSTMENT: { ar: "تسوية مالية", en: "Financial adjustment" },
  REVERSAL: { ar: "عملية عكسية", en: "Reversal" },
};

export const TX_STATUS_LABELS: Record<string, L> = {
  PENDING_APPROVAL: { ar: "بانتظار الموافقة", en: "Pending approval" },
  POSTED: { ar: "منفذة", en: "Posted" },
  REJECTED: { ar: "مرفوضة", en: "Rejected" },
};

export const TX_SOURCE_LABELS: Record<string, L> = {
  ADMIN_MANUAL: { ar: "تسجيل إداري", en: "Recorded by staff" },
  DEPOSIT_REQUEST: { ar: "طلب إيداع", en: "Deposit request" },
  WITHDRAWAL_REQUEST: { ar: "طلب سحب", en: "Withdrawal request" },
  CORRECTION: { ar: "تصحيح", en: "Correction" },
  DEMO_SEED: { ar: "بيانات تجريبية", en: "Demo data" },
};

export const REQ_STATUS_LABELS: Record<string, L> = {
  AWAITING_VERIFICATION: { ar: "بانتظار التحقق", en: "Awaiting verification" },
  PENDING: { ar: "قيد الانتظار", en: "Pending review" },
  UNDER_REVIEW: { ar: "قيد المراجعة", en: "Under review" },
  ADDITIONAL_INFO: { ar: "مطلوب معلومات إضافية", en: "Additional information required" },
  SECURITY_REVIEW: { ar: "مراجعة أمنية", en: "Security review" },
  APPROVED: { ar: "تمت الموافقة", en: "Approved" },
  COMPLETED: { ar: "مكتمل", en: "Completed" },
  REJECTED: { ar: "مرفوض", en: "Rejected" },
  CANCELLED: { ar: "ملغى", en: "Cancelled" },
};

export const ACCOUNT_STATUS_LABELS: Record<string, L> = {
  PENDING: { ar: "قيد التفعيل", en: "Pending activation" },
  ACTIVE: { ar: "نشط", en: "Active" },
  RESTRICTED: { ar: "مقيد", en: "Restricted" },
  SUSPENDED: { ar: "موقوف", en: "Suspended" },
  CLOSED: { ar: "مغلق", en: "Closed" },
};

export const AVAILABILITY_LABELS: Record<string, L> = {
  AVAILABLE: { ar: "متاح", en: "Available" },
  COMING_SOON: { ar: "قريبًا", en: "Coming soon" },
  UNAVAILABLE: { ar: "غير متاح", en: "Not available" },
};

export function lbl(map: Record<string, L>, key: string, locale: string) {
  const v = map[key];
  return v ? (locale === "ar" ? v.ar : v.en) : key;
}
