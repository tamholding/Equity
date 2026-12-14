// Composed illustrations for each landing section (transparent backgrounds).
import { bar, barrel, candles, coin, flagDot, FONT, glassChip, globe, halo, laptop, padlock, path, phone, shield, svg, walk } from "./primitives.mjs";

const EU = ["#1f4fa3"], US = ["#b22234", "#ffffff", "#b22234", "#ffffff", "#3c3b6e"];

export const scenes = {
  "hero/hero-markets.svg": () => {
    const id = "h";
    return svg(1200, 1100, `
      ${halo(id, 620, 560, 520)}
      ${glassChip(id, 120, 250, 250, 150, "AAPL", 0.36)}
      ${glassChip(id, 60, 420, 220, 140, "XAU", 0.38)}
      ${phone(id, 440, 110, 400, 21)}
      ${glassChip(id, 860, 210, 270, 110, "EUR/USD", 0.3, flagDot(900, 265, 22, EU))}
      ${coin(id, 960, 470, 78, "$", "gold")}
      ${coin(id, 1060, 560, 62, "€", "silver")}
      ${barrel(id, 860, 650, 190)}
      ${bar(id, 150, 860, 300, "gold")}
      ${bar(id, 260, 920, 260, "silver")}
      ${glassChip(id, 860, 920, 240, 96, "US500  +0.8%", 0.26)}
    `, id);
  },
  "sections/promo.svg": () => {
    const id = "p";
    return svg(900, 700, `
      ${halo(id, 450, 350, 330)}
      ${glassChip(id, 250, 180, 400, 260, "%", 0.7)}
      ${coin(id, 200, 520, 70, "$", "gold")}
      ${coin(id, 700, 160, 56, "€", "silver")}
      ${coin(id, 720, 520, 84, "$", "gold")}
      ${bar(id, 330, 520, 220, "gold")}
    `, id);
  },
  "sections/products.svg": () => {
    const id = "pr";
    return svg(900, 760, `
      ${halo(id, 450, 380, 340)}
      ${glassChip(id, 90, 110, 250, 110, "EUR/USD", 0.3)}
      ${glassChip(id, 560, 90, 230, 110, "TSLA", 0.36)}
      ${glassChip(id, 60, 330, 220, 110, "US30", 0.36)}
      ${glassChip(id, 620, 320, 220, 110, "BTC", 0.38)}
      ${glassChip(id, 120, 560, 230, 110, "ETF", 0.38)}
      ${laptop(id, 300, 230, 330, 5)}
      ${bar(id, 520, 560, 240, "gold")}
      ${coin(id, 470, 660, 48, "$", "silver")}
    `, id);
  },
  "sections/funding.svg": () => {
    const id = "f";
    const arc = "M260,640 C420,560 640,420 860,300";
    return svg(1100, 820, `
      ${halo(id, 560, 440, 400)}
      <rect x="720" y="90" width="230" height="440" rx="34" fill="url(#${id}-copper)" filter="url(#${id}-shadow)"/>
      <rect x="732" y="102" width="206" height="416" rx="26" fill="url(#${id}-dark)"/>
      ${globe(id, 520, 460, 270)}
      <path d="${arc}" fill="none" stroke="#fff" stroke-width="6" stroke-dasharray="18 16" stroke-linecap="round"/>
      ${padlock(id, 540, 440, 120)}
      ${glassChip(id, 640, 140, 260, 100, "EUR", 0.42, flagDot(690, 190, 24, EU))}
      ${glassChip(id, 110, 600, 280, 110, "USD", 0.42, flagDot(165, 655, 26, US))}
      ${coin(id, 200, 180, 70, "$", "gold")}
      ${coin(id, 120, 380, 50, "€", "silver")}
      ${coin(id, 960, 600, 60, "€", "silver")}
      ${coin(id, 860, 720, 54, "$", "gold")}
    `, id);
  },
  "sections/platforms.svg": () => {
    const id = "pl";
    return svg(1100, 760, `
      ${halo(id, 520, 380, 380)}
      ${laptop(id, 120, 170, 640, 3)}
      ${phone(id, 760, 160, 230, 9, "XAU/USD")}
      ${glassChip(id, 60, 80, 230, 96, "MT5", 0.42)}
      ${glassChip(id, 540, 590, 260, 96, "TradingView", 0.27)}
      ${glassChip(id, 130, 600, 200, 90, "MT4", 0.42)}
    `, id);
  },
  "sections/education.svg": () => {
    const id = "e";
    return svg(900, 700, `
      ${halo(id, 450, 350, 320)}
      <g filter="url(#${id}-shadow)"><rect x="150" y="110" width="600" height="380" rx="26" fill="url(#${id}-screen)"/>
      ${candles(31, 190, 170, 380, 260, 16)}
      <rect x="600" y="160" width="120" height="16" rx="8" fill="#59ded2"/><rect x="600" y="196" width="90" height="12" rx="6" fill="#d4dede"/>
      <rect x="600" y="222" width="100" height="12" rx="6" fill="#d4dede"/><rect x="600" y="260" width="110" height="60" rx="12" fill="#e7f8f5"/></g>
      <g filter="url(#${id}-soft)"><path d="M300,560 L450,500 L600,560 L450,620 Z" fill="url(#${id}-dark)"/><path d="M370,590 v50 c40,28 120,28 160,0 v-50 l-80,32 z" fill="#2a3034"/>
      <line x1="600" y1="560" x2="600" y2="640" stroke="url(#${id}-copper)" stroke-width="8"/><circle cx="600" cy="648" r="14" fill="url(#${id}-copper)"/></g>
      ${glassChip(id, 60, 80, 200, 90, "A → Z", 0.34)}
    `, id);
  },
  "sections/security.svg": () => {
    const id = "s";
    return svg(900, 720, `
      ${halo(id, 450, 360, 330)}
      ${shield(id, 450, 360, 440)}
      ${padlock(id, 450, 360, 150)}
      ${glassChip(id, 80, 150, 230, 96, "2FA", 0.42)}
      ${glassChip(id, 600, 470, 240, 96, "AES-256", 0.34)}
      ${coin(id, 680, 170, 56, "✓", "silver")}
    `, id);
  },
  "sections/about.svg": () => {
    const id = "ab";
    const towers = [[180, 260, 120, 330], [320, 170, 140, 420], [480, 230, 120, 360], [620, 300, 110, 290]];
    return svg(900, 720, `
      ${halo(id, 450, 380, 330)}
      ${towers.map(([x, y, w, h], i) => `<g filter="url(#${id}-shadow)"><rect x="${x}" y="${y}" width="${w}" height="${h}" rx="10" fill="${i % 2 ? `url(#${id}-teal)` : `url(#${id}-dark)`}"/>
      ${Array.from({ length: Math.floor(h / 46) }, (_, r) => `<rect x="${x + 18}" y="${y + 24 + r * 46}" width="${w - 36}" height="14" rx="5" fill="#fff" opacity="${i % 2 ? 0.35 : 0.12}"/>`).join("")}</g>`).join("")}
      <rect x="130" y="590" width="640" height="18" rx="9" fill="url(#${id}-copper)"/>
      ${glassChip(id, 560, 90, 230, 92, "EST.", 0.38)}
    `, id);
  },
  "sections/partners.svg": () => {
    const id = "pa";
    return svg(900, 700, `
      ${halo(id, 450, 350, 320)}
      <path d="M260,330 C360,200 540,200 640,330" fill="none" stroke="#59ded2" stroke-width="8" stroke-dasharray="16 14"/>
      <path d="M260,370 C360,500 540,500 640,370" fill="none" stroke="#c98a55" stroke-width="8" stroke-dasharray="16 14"/>
      ${["260,350", "640,350", "450,170", "450,540"].map((p, i) => {
        const [x, y] = p.split(",").map(Number);
        return `<g filter="url(#${id}-shadow)"><circle cx="${x}" cy="${y}" r="${i < 2 ? 92 : 64}" fill="${i < 2 ? `url(#${id}-teal)` : `url(#${id}-copper)`}"/>
        <circle cx="${x}" cy="${y - (i < 2 ? 22 : 14)}" r="${i < 2 ? 24 : 16}" fill="#fff" opacity=".9"/>
        <path d="M${x - (i < 2 ? 44 : 30)},${y + (i < 2 ? 44 : 30)} a${i < 2 ? 44 : 30},${i < 2 ? 36 : 24} 0 0 1 ${i < 2 ? 88 : 60},0" fill="#fff" opacity=".9"/></g>`;
      }).join("")}
      ${glassChip(id, 620, 70, 200, 90, "+ IB", 0.38)}
    `, id);
  },
  "sections/support.svg": () => {
    const id = "su";
    return svg(900, 700, `
      ${halo(id, 450, 350, 320)}
      <g filter="url(#${id}-shadow)"><path d="M300,380 a150,150 0 0 1 300,0" fill="none" stroke="url(#${id}-dark)" stroke-width="34" stroke-linecap="round"/>
      <rect x="250" y="360" width="90" height="150" rx="40" fill="url(#${id}-copper)"/><rect x="560" y="360" width="90" height="150" rx="40" fill="url(#${id}-copper)"/>
      <path d="M605,500 q0,70 -110,80" fill="none" stroke="url(#${id}-dark)" stroke-width="14" stroke-linecap="round"/><circle cx="485" cy="582" r="20" fill="#59ded2"/></g>
      ${glassChip(id, 60, 120, 260, 110, "عربي / EN", 0.3)}
      ${glassChip(id, 590, 100, 250, 110, "WhatsApp", 0.3)}
      ${glassChip(id, 620, 520, 220, 96, "FAQ", 0.42)}
    `, id);
  },
};

// Step illustrations (line art in brand teal, as in the reference's numbered steps).
const stepFrame = (inner) => svg(240, 200, `<circle cx="120" cy="100" r="86" fill="#59ded2" opacity=".14"/>${inner}`, "st");
scenes["steps/step-1.svg"] = () => stepFrame(`<rect x="78" y="42" width="84" height="116" rx="12" fill="none" stroke="#006b67" stroke-width="6"/>
  <circle cx="120" cy="82" r="16" fill="none" stroke="#006b67" stroke-width="6"/><path d="M96,126 a24,18 0 0 1 48,0" fill="none" stroke="#006b67" stroke-width="6"/>
  <circle cx="168" cy="146" r="22" fill="#59ded2"/><path d="M158,146 l7,7 l13,-14" fill="none" stroke="#062523" stroke-width="5" stroke-linecap="round"/>`);
scenes["steps/step-2.svg"] = () => stepFrame(`<rect x="52" y="62" width="136" height="88" rx="14" fill="none" stroke="#006b67" stroke-width="6"/>
  <line x1="52" y1="88" x2="188" y2="88" stroke="#006b67" stroke-width="10"/><rect x="68" y="112" width="40" height="12" rx="6" fill="#006b67"/>
  <circle cx="176" cy="148" r="24" fill="#c98a55"/><text x="176" y="157" text-anchor="middle" font-family="${FONT}" font-weight="800" font-size="26" fill="#fff">$</text>`);
scenes["steps/step-3.svg"] = () => stepFrame(`<rect x="60" y="48" width="120" height="96" rx="12" fill="none" stroke="#006b67" stroke-width="6"/>
  <path d="${path(walk(4, 72, 64, 96, 64, 14, 0.6))}" fill="none" stroke="#59ded2" stroke-width="6" stroke-linecap="round"/>
  <line x1="100" y1="164" x2="140" y2="164" stroke="#006b67" stroke-width="6" stroke-linecap="round"/><line x1="120" y1="144" x2="120" y2="164" stroke="#006b67" stroke-width="6"/>`);

// Education thumbnails: one per topic, same language.
const eduThumb = (seed, chip) => {
  const id = `ed${seed}`;
  return svg(640, 400, `<rect width="640" height="400" fill="#1f1f1f"/>${halo(id, 320, 200, 260)}
    <g filter="url(#${id}-shadow)"><rect x="90" y="70" width="380" height="260" rx="20" fill="url(#${id}-screen)"/>${candles(seed, 120, 110, 320, 190, 14)}</g>
    ${glassChip(id, 380, 230, 200, 90, chip, 0.34)}`, id);
};
scenes["education/basics.svg"] = () => eduThumb(41, "101");
scenes["education/analysis.svg"] = () => eduThumb(42, "RSI");
scenes["education/charts.svg"] = () => eduThumb(43, "OHLC");
scenes["education/risk.svg"] = () => eduThumb(44, "SL / TP");
scenes["education/glossary.svg"] = () => eduThumb(45, "A–Z");
