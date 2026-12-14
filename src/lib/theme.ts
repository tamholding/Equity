import type { ThemeSettings } from "./settings";

const HEX = /^#[0-9a-fA-F]{6}$/;
const safe = (v: string, fallback: string) => (HEX.test(v) ? v : fallback);

export const LATIN_FONTS = ["Manrope", "Inter", "Poppins"] as const;
export const ARABIC_FONTS = ["IBM Plex Sans Arabic", "Cairo", "Tajawal"] as const;

const FONT_VAR: Record<string, string> = {
  Manrope: "var(--font-manrope)", Inter: "var(--font-inter)", Poppins: "var(--font-poppins)",
  "IBM Plex Sans Arabic": "var(--font-plex-ar)", Cairo: "var(--font-cairo)", Tajawal: "var(--font-tajawal)",
};

/** CSS custom properties for the admin-editable theme (validated: hex colours and known fonts only). */
export function themeCss(t: ThemeSettings): string {
  const radius = Math.min(28, Math.max(0, Number(t.radius) || 12));
  const vars: Record<string, string> = {
    "--c-primary": safe(t.primary, "#59ded2"),
    "--c-primary-ink": safe(t.primaryInk, "#062523"),
    "--c-primary-deep": safe(t.primaryDeep, "#006b67"),
    "--c-accent": safe(t.accent, "#c98a55"),
    "--c-accent-ink": safe(t.accentInk, "#2a1406"),
    "--c-navy": safe(t.navy, "#1f1f1f"),
    "--c-navy-deep": safe(t.navyDeep, "#141414"),
    "--c-surface": safe(t.surface, "#f4f7f7"),
    "--c-text": safe(t.text, "#101828"),
    "--c-muted": safe(t.muted, "#475467"),
    "--c-profit": safe(t.profit, "#198754"),
    "--c-loss": safe(t.loss, "#dc3545"),
    "--radius": `${radius}px`,
    "--font-latin": FONT_VAR[t.fontLatin] ?? FONT_VAR.Manrope,
    "--font-arabic": FONT_VAR[t.fontArabic] ?? FONT_VAR["IBM Plex Sans Arabic"],
  };
  return `:root{${Object.entries(vars).map(([k, v]) => `${k}:${v}`).join(";")}}`;
}
