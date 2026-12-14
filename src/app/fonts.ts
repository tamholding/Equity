import { Cairo, IBM_Plex_Sans_Arabic, Inter, Manrope, Poppins, Tajawal } from "next/font/google";

// Self-hosted at build time by next/font (no runtime requests to Google).
export const manrope = Manrope({ subsets: ["latin"], variable: "--font-manrope", display: "swap" });
export const inter = Inter({ subsets: ["latin"], variable: "--font-inter", display: "swap", preload: false });
export const poppins = Poppins({ subsets: ["latin"], weight: ["400", "600", "700", "800"], variable: "--font-poppins", display: "swap", preload: false });
export const plexAr = IBM_Plex_Sans_Arabic({ subsets: ["arabic"], weight: ["400", "500", "600", "700"], variable: "--font-plex-ar", display: "swap" });
export const cairo = Cairo({ subsets: ["arabic"], variable: "--font-cairo", display: "swap", preload: false });
export const tajawal = Tajawal({ subsets: ["arabic"], weight: ["400", "500", "700", "800"], variable: "--font-tajawal", display: "swap", preload: false });

export const fontVars = [manrope, inter, poppins, plexAr, cairo, tajawal].map((f) => f.variable).join(" ");
