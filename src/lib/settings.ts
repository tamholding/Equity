import { prisma } from "./db";

export type BrandSettings = {
  siteNameAr: string; siteNameEn: string; taglineAr: string; taglineEn: string;
  logoUrl: string; faviconUrl: string;
};
export type ThemeSettings = {
  primary: string; primaryInk: string; primaryDeep: string; accent: string; accentInk: string; navy: string; navyDeep: string;
  surface: string; text: string; muted: string; profit: string; loss: string;
  fontLatin: string; fontArabic: string; radius: string;
};
export type ContactSettings = {
  email: string; phone: string; whatsapp: string; addressAr: string; addressEn: string;
  hoursAr: string; hoursEn: string; companyNameAr: string; companyNameEn: string;
  legalInfoAr: string; legalInfoEn: string; copyrightAr: string; copyrightEn: string;
  riskWarningAr: string; riskWarningEn: string; countries: string[];
};
export type SeoSettings = { titleAr: string; titleEn: string; descAr: string; descEn: string; ogImageUrl: string };
export type SystemSettings = {
  publicRegistration: boolean; timezone: string; defaultCurrency: string; currencies: string[];
  accountPrefix: string; dualApprovalThreshold: string;
};
// Email-OTP policy for deposit/withdrawal verification. Durations are enforced server-side.
export type OtpSettings = {
  length: number; ttlMinutes: number; resendSeconds: number; maxAttempts: number;
  emailSubjectAr: string; emailSubjectEn: string;
};
// Review-duration windows shown to the client (hours). A request is never auto-approved when it elapses.
export type RequestSettings = {
  depositReviewMinHours: number; depositReviewMaxHours: number;
  withdrawalReviewMinHours: number; withdrawalReviewMaxHours: number;
};

export const DEFAULTS = {
  brand: {
    siteNameAr: "منصة العملاء المالية", siteNameEn: "Financial Client Portal",
    taglineAr: "إدارة حسابك المالي بوضوح وأمان", taglineEn: "Your financial account, clearly and securely",
    logoUrl: "", faviconUrl: "",
  } satisfies BrandSettings,
  // Palette measured from the reference site's CSS (dark #1f1f1f sections, mint/teal brand, copper accents).
  theme: {
    primary: "#59ded2", primaryInk: "#062523", primaryDeep: "#006b67", accent: "#c98a55", accentInk: "#2a1406",
    navy: "#1f1f1f", navyDeep: "#141414", surface: "#f4f7f7", text: "#101828", muted: "#475467",
    profit: "#198754", loss: "#dc3545", fontLatin: "Manrope", fontArabic: "IBM Plex Sans Arabic", radius: "12",
  } satisfies ThemeSettings,
  contact: {
    email: "", phone: "", whatsapp: "", addressAr: "", addressEn: "", hoursAr: "", hoursEn: "",
    companyNameAr: "", companyNameEn: "", legalInfoAr: "", legalInfoEn: "",
    copyrightAr: "جميع الحقوق محفوظة", copyrightEn: "All rights reserved",
    riskWarningAr:
      "تحذير من المخاطر: تداول عقود الفروقات والعملات والمنتجات ذات الرافعة المالية ينطوي على درجة عالية من المخاطر وقد لا يناسب جميع المستثمرين. قد تخسر جزءًا من رأس مالك أو كله. الأداء السابق لا يضمن النتائج المستقبلية. تأكد من فهمك الكامل للمخاطر واطلب استشارة مستقلة عند الحاجة.",
    riskWarningEn:
      "Risk warning: Trading CFDs, forex and other leveraged products carries a high level of risk and may not be suitable for all investors. You may lose some or all of your capital. Past performance is not a guarantee of future results. Make sure you fully understand the risks and seek independent advice if necessary.",
    countries: [],
  } satisfies ContactSettings,
  seo: {
    titleAr: "منصة العملاء المالية", titleEn: "Financial Client Portal",
    descAr: "موقع تعريفي وبوابة عملاء لمتابعة الحسابات والعمليات المالية.",
    descEn: "Information website and client portal for following accounts and financial transactions.",
    ogImageUrl: "",
  } satisfies SeoSettings,
  system: {
    publicRegistration: true, timezone: "Asia/Qatar", defaultCurrency: "USD",
    currencies: ["USD", "EUR", "GBP", "AED", "QAR", "SAR", "JOD"],
    accountPrefix: "FCP", dualApprovalThreshold: "5000",
  } satisfies SystemSettings,
  otp: {
    length: 6, ttlMinutes: 5, resendSeconds: 60, maxAttempts: 5,
    emailSubjectAr: "رمز التحقق لعمليتك المالية", emailSubjectEn: "Your verification code",
  } satisfies OtpSettings,
  requests: {
    depositReviewMinHours: 1, depositReviewMaxHours: 24,
    withdrawalReviewMinHours: 24, withdrawalReviewMaxHours: 72,
  } satisfies RequestSettings,
};

export type SettingKey = keyof typeof DEFAULTS;
export const DRAFTABLE: SettingKey[] = ["brand", "theme", "contact", "seo"];

type SettingMap = {
  brand: BrandSettings; theme: ThemeSettings; contact: ContactSettings; seo: SeoSettings;
  system: SystemSettings; otp: OtpSettings; requests: RequestSettings;
};

export async function getSetting<K extends SettingKey>(key: K, opts: { draft?: boolean } = {}): Promise<SettingMap[K]> {
  const row = await prisma.websiteSetting.findUnique({ where: { key } });
  const stored = (opts.draft && row?.draft ? row.draft : row?.value) as Partial<SettingMap[K]> | undefined;
  return { ...DEFAULTS[key], ...(stored ?? {}) } as SettingMap[K];
}

export async function getSettings(opts: { draft?: boolean } = {}) {
  const rows = await prisma.websiteSetting.findMany();
  const pick = <K extends SettingKey>(k: K): SettingMap[K] => {
    const r = rows.find((x) => x.key === k);
    const stored = (opts.draft && r?.draft ? r.draft : r?.value) as object | undefined;
    return { ...DEFAULTS[k], ...(stored ?? {}) } as SettingMap[K];
  };
  return { brand: pick("brand"), theme: pick("theme"), contact: pick("contact"), seo: pick("seo"), system: pick("system"), otp: pick("otp"), requests: pick("requests") };
}

export function isValidTimeZone(tz: string) {
  try {
    new Intl.DateTimeFormat("en", { timeZone: tz });
    return true;
  } catch {
    return false;
  }
}
