// Brand mark, duotone icons, platform tiles and payment badges (original, generic designs).
import { FONT } from "./primitives.mjs";

const T = "#006b67", M = "#59ded2", C = "#c98a55";
const icon = (body, size = 64) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="${size}" height="${size}" fill="none" stroke-linecap="round" stroke-linejoin="round">${body}</svg>\n`;
const bg = `<rect x="2" y="2" width="60" height="60" rx="16" fill="${M}" opacity=".16"/>`;

export const icons = {
  // Brand mark: rising bars inside a rounded tile, with a copper spark.
  "brand/logo-mark.svg": () => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">
  <defs><linearGradient id="lm" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#7fe7dc"/><stop offset="1" stop-color="#0f8a80"/></linearGradient></defs>
  <rect x="2" y="2" width="60" height="60" rx="18" fill="url(#lm)"/>
  <rect x="15" y="34" width="8" height="15" rx="4" fill="#062523"/>
  <rect x="28" y="25" width="8" height="24" rx="4" fill="#062523"/>
  <rect x="41" y="16" width="8" height="33" rx="4" fill="#062523"/>
  <circle cx="47" cy="12" r="5" fill="#c98a55" stroke="#fff" stroke-width="2"/>
</svg>\n`,
  "icons/costs.svg": () => icon(`${bg}<circle cx="32" cy="32" r="15" stroke="${T}" stroke-width="3.5"/><path d="M36 26c-1-2-3-3-5-3-3 0-5 2-5 4 0 6 10 3 10 9 0 2-2 4-5 4-2 0-4-1-5-3M31 21v3m0 17v3" stroke="${T}" stroke-width="3"/><circle cx="48" cy="17" r="5" fill="${C}"/>`),
  "icons/tech.svg": () => icon(`${bg}<rect x="12" y="16" width="40" height="27" rx="5" stroke="${T}" stroke-width="3.5"/><path d="M18 36l7-7 6 5 10-11" stroke="${M}" stroke-width="3.5"/><path d="M24 50h16" stroke="${T}" stroke-width="3.5"/>`),
  "icons/support.svg": () => icon(`${bg}<path d="M15 35v-4a17 17 0 0 1 34 0v4" stroke="${T}" stroke-width="3.5"/><rect x="12" y="33" width="9" height="13" rx="4" fill="${T}"/><rect x="43" y="33" width="9" height="13" rx="4" fill="${T}"/><path d="M47 46c0 4-4 6-10 6" stroke="${C}" stroke-width="3"/>`),
  "products/forex.svg": () => icon(`${bg}<path d="M16 24h28l-6-6M48 40H20l6 6" stroke="${T}" stroke-width="3.5"/><circle cx="18" cy="40" r="2" fill="${C}"/><circle cx="46" cy="24" r="2" fill="${C}"/>`),
  "products/indices.svg": () => icon(`${bg}<path d="M16 48V36m10 12V28m10 20V32m10 16V18" stroke="${T}" stroke-width="5"/><path d="M14 22l10-6 8 5 14-7" stroke="${M}" stroke-width="3"/>`),
  "products/commodities.svg": () => icon(`${bg}<path d="M32 50V22" stroke="${T}" stroke-width="3.5"/><path d="M32 30c-8 0-12-5-12-11 7 0 12 4 12 11zm0 8c8 0 12-5 12-11-7 0-12 4-12 11zm0 8c-8 0-12-5-12-11 7 0 12 4 12 11z" fill="${M}" stroke="${T}" stroke-width="2"/>`),
  "products/metals.svg": () => icon(`${bg}<path d="M12 44l4-10h14l4 10z" fill="${C}" stroke="${T}" stroke-width="2"/><path d="M30 44l4-10h14l4 10z" fill="#d9dee2" stroke="${T}" stroke-width="2"/><path d="M21 32l4-10h14l4 10z" fill="#e4b866" stroke="${T}" stroke-width="2"/>`),
  "products/oil.svg": () => icon(`${bg}<path d="M32 12c8 12 13 19 13 26a13 13 0 0 1-26 0c0-7 5-14 13-26z" fill="#1f1f1f" stroke="${T}" stroke-width="2"/><path d="M26 40a7 7 0 0 0 6 6" stroke="${M}" stroke-width="3"/>`),
  "products/stocks.svg": () => icon(`${bg}<path d="M12 46l12-12 8 7 18-20" stroke="${T}" stroke-width="4"/><path d="M42 21h8v8" stroke="${T}" stroke-width="4"/><circle cx="24" cy="34" r="3" fill="${C}"/>`),
  "products/etfs.svg": () => icon(`${bg}<circle cx="32" cy="32" r="16" stroke="${T}" stroke-width="3.5"/><path d="M32 16v16h16A16 16 0 0 0 32 16z" fill="${M}"/><path d="M32 32L20 43" stroke="${T}" stroke-width="3"/>`),
  "products/crypto.svg": () => icon(`${bg}<path d="M32 12l17 10v20L32 52 15 42V22z" stroke="${T}" stroke-width="3.5"/><path d="M27 24h7a4 4 0 0 1 0 8h-7zm0 8h8a4 4 0 0 1 0 8h-8zm0-8v16" stroke="${C}" stroke-width="3"/>`),
  "products/options.svg": () => icon(`${bg}<path d="M14 32h14l10-12h12M28 32l10 12h12" stroke="${T}" stroke-width="3.5"/><path d="M46 16l4 4-4 4M46 40l4 4-4 4" stroke="${M}" stroke-width="3"/>`),
};

/** Neutral platform tiles: the platform name on a branded tile (not the vendors' logos). */
const tile = (name, sub, accent) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 320 200" width="320" height="200">
  <rect width="320" height="200" rx="22" fill="#1f1f1f"/>
  <rect x="1" y="1" width="318" height="198" rx="21" fill="none" stroke="${accent}" stroke-opacity=".45"/>
  <path d="M24 176l40-22 28 12 50-30 40 18 50-24 40 14" fill="none" stroke="${accent}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round" opacity=".55"/>
  <text x="24" y="62" font-family="${FONT}" font-weight="800" font-size="30" fill="#fff">${name}</text>
  <text x="24" y="90" font-family="${FONT}" font-weight="600" font-size="15" fill="#9aa4ad">${sub}</text>
</svg>\n`;
icons["platforms/tradingview.svg"] = () => tile("TradingView", "Web · Mobile", "#59ded2");
icons["platforms/mt4.svg"] = () => tile("MetaTrader 4", "Desktop · Mobile", "#c98a55");
icons["platforms/mt5.svg"] = () => tile("MetaTrader 5", "Desktop · Web · Mobile", "#7fe7dc");

/** Text badges for payment methods. Replace with official artwork once an agreement allows it. */
const badge = (label, glyph) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 64" width="160" height="64">
  <rect x="1" y="1" width="158" height="62" rx="12" fill="#fff" stroke="#d6dde2"/>
  ${glyph}<text x="${glyph ? 96 : 80}" y="40" text-anchor="middle" font-family="${FONT}" font-weight="800" font-size="17" fill="#101828">${label}</text>
</svg>\n`;
const g = (d) => `<g transform="translate(14 16)" fill="none" stroke="#006b67" stroke-width="3" stroke-linecap="round" stroke-linejoin="round">${d}</g>`;
icons["payments/visa.svg"] = () => badge("VISA", "");
icons["payments/mastercard.svg"] = () => badge("Mastercard", "");
icons["payments/apple-pay.svg"] = () => badge("Apple Pay", "");
icons["payments/google-pay.svg"] = () => badge("Google Pay", "");
icons["payments/bank.svg"] = () => badge("Bank", g(`<path d="M2 12L16 3l14 9zM5 14v12m7-12v12m8-12v12m7-12v12M2 30h28"/>`));
icons["payments/wallet.svg"] = () => badge("E-wallet", g(`<rect x="2" y="6" width="28" height="22" rx="5"/><path d="M22 17h8"/>`));
icons["payments/crypto.svg"] = () => badge("Crypto", g(`<path d="M16 2l13 8v14l-13 8-13-8V10z"/><path d="M12 11h5a3 3 0 0 1 0 6h-5zm0 6h6a3 3 0 0 1 0 6h-6z"/>`));
