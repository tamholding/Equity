// Original SVG drawing primitives for the project's illustrations.
// Visual language: frosted mint glass, copper frames, metallic bars/coins, teal globe.

export function rng(seed) {
  let s = seed >>> 0;
  return () => {
    s = (s + 0x6d2b79f5) >>> 0;
    let t = s;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export const FONT = "Manrope, Inter, 'Segoe UI', Arial, sans-serif";

export const defs = (id = "a") => `
<defs>
  <linearGradient id="${id}-copper" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#f6c79c"/><stop offset=".35" stop-color="#c47b45"/>
    <stop offset=".7" stop-color="#e9a774"/><stop offset="1" stop-color="#8f4f24"/>
  </linearGradient>
  <linearGradient id="${id}-gold" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#fbe3a6"/><stop offset=".5" stop-color="#d9a84e"/><stop offset="1" stop-color="#9c6b1f"/>
  </linearGradient>
  <linearGradient id="${id}-goldtop" x1="0" y1="0" x2="1" y2="0">
    <stop offset="0" stop-color="#fff1c9"/><stop offset="1" stop-color="#e4b866"/>
  </linearGradient>
  <linearGradient id="${id}-silver" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#ffffff"/><stop offset=".5" stop-color="#b9c2c8"/><stop offset="1" stop-color="#7d878e"/>
  </linearGradient>
  <linearGradient id="${id}-glass" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#c8f3ec" stop-opacity=".92"/><stop offset="1" stop-color="#7fd8cc" stop-opacity=".7"/>
  </linearGradient>
  <linearGradient id="${id}-screen" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#eef3f3"/>
  </linearGradient>
  <linearGradient id="${id}-dark" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#3a3f44"/><stop offset="1" stop-color="#16191c"/>
  </linearGradient>
  <radialGradient id="${id}-globe" cx=".35" cy=".3" r=".8">
    <stop offset="0" stop-color="#8fe9dc"/><stop offset=".55" stop-color="#3fb5a6"/><stop offset="1" stop-color="#17675f"/>
  </radialGradient>
  <radialGradient id="${id}-halo" cx=".5" cy=".5" r=".5">
    <stop offset="0" stop-color="#59ded2" stop-opacity=".35"/><stop offset="1" stop-color="#59ded2" stop-opacity="0"/>
  </radialGradient>
  <linearGradient id="${id}-teal" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#7fe7dc"/><stop offset="1" stop-color="#0f8a80"/>
  </linearGradient>
  <filter id="${id}-shadow" x="-30%" y="-30%" width="160%" height="170%">
    <feDropShadow dx="0" dy="14" stdDeviation="16" flood-color="#000" flood-opacity=".35"/>
  </filter>
  <filter id="${id}-soft" x="-30%" y="-30%" width="160%" height="170%">
    <feDropShadow dx="0" dy="6" stdDeviation="8" flood-color="#0b3b37" flood-opacity=".28"/>
  </filter>
</defs>`;

export const halo = (id, cx, cy, r) => `<circle cx="${cx}" cy="${cy}" r="${r}" fill="url(#${id}-halo)"/>`;

export function glassChip(id, x, y, w, h, text, size = 0.42, extra = "") {
  return `<g filter="url(#${id}-soft)">
  <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${h * 0.22}" fill="url(#${id}-glass)" stroke="#ffffff" stroke-opacity=".7" stroke-width="2"/>
  <rect x="${x + 4}" y="${y + 4}" width="${w - 8}" height="${h * 0.35}" rx="${h * 0.18}" fill="#fff" opacity=".22"/>
  ${extra}
  <text x="${x + w / 2 + (extra ? h * 0.28 : 0)}" y="${y + h * 0.66}" text-anchor="middle" font-family="${FONT}" font-weight="800" font-size="${h * size}" fill="#24302f">${text}</text>
</g>`;
}

export function flagDot(cx, cy, r, colors) {
  const n = colors.length;
  const bands = colors
    .map((c, i) => `<rect x="${cx - r}" y="${cy - r + (2 * r * i) / n}" width="${2 * r}" height="${(2 * r) / n + 0.5}" fill="${c}"/>`)
    .join("");
  const cid = `f${Math.round(cx)}${Math.round(cy)}`;
  return `<clipPath id="${cid}"><circle cx="${cx}" cy="${cy}" r="${r}"/></clipPath><g clip-path="url(#${cid})">${bands}</g>
  <circle cx="${cx}" cy="${cy}" r="${r}" fill="none" stroke="#fff" stroke-width="2"/>`;
}

export function coin(id, cx, cy, r, symbol, metal = "gold") {
  const g = `url(#${id}-${metal})`;
  return `<g filter="url(#${id}-soft)">
  <ellipse cx="${cx}" cy="${cy + r * 0.12}" rx="${r}" ry="${r}" fill="#00000033"/>
  <circle cx="${cx}" cy="${cy}" r="${r}" fill="${g}"/>
  <circle cx="${cx}" cy="${cy}" r="${r * 0.8}" fill="none" stroke="#fff" stroke-opacity=".45" stroke-width="${r * 0.06}"/>
  <text x="${cx}" y="${cy + r * 0.36}" text-anchor="middle" font-family="${FONT}" font-weight="800" font-size="${r}" fill="#00000040">${symbol}</text>
</g>`;
}

/** Isometric precious-metal bar. */
export function bar(id, x, y, w, metal = "gold") {
  const h = w * 0.28, d = w * 0.32, t = w * 0.12;
  const top = metal === "gold" ? `url(#${id}-goldtop)` : `url(#${id}-silver)`;
  const side = metal === "gold" ? `url(#${id}-gold)` : `url(#${id}-silver)`;
  return `<g filter="url(#${id}-soft)">
  <polygon points="${x},${y + d} ${x + w},${y + d} ${x + w - t},${y + d - h} ${x + t},${y + d - h}" fill="${side}"/>
  <polygon points="${x + t},${y + d - h} ${x + w - t},${y + d - h} ${x + w - t + d * 0.6},${y - h * 0.4} ${x + t + d * 0.6},${y - h * 0.4}" fill="${top}"/>
  <polygon points="${x + w},${y + d} ${x + w - t},${y + d - h} ${x + w - t + d * 0.6},${y - h * 0.4} ${x + w + d * 0.6},${y + d * 0.35}" fill="${side}" opacity=".75"/>
</g>`;
}

export function barrel(id, x, y, w) {
  const h = w * 1.25, ry = w * 0.16;
  return `<g filter="url(#${id}-shadow)">
  <rect x="${x}" y="${y}" width="${w}" height="${h}" fill="url(#${id}-dark)"/>
  <ellipse cx="${x + w / 2}" cy="${y + h}" rx="${w / 2}" ry="${ry}" fill="#111"/>
  <rect x="${x}" y="${y + h * 0.3}" width="${w}" height="${w * 0.05}" fill="#55595e"/>
  <rect x="${x}" y="${y + h * 0.66}" width="${w}" height="${w * 0.05}" fill="#55595e"/>
  <ellipse cx="${x + w / 2}" cy="${y}" rx="${w / 2}" ry="${ry}" fill="#4a4f54"/>
  <ellipse cx="${x + w / 2}" cy="${y}" rx="${w * 0.42}" ry="${ry * 0.75}" fill="#2a2e32"/>
  <rect x="${x + w * 0.12}" y="${y + 4}" width="${w * 0.06}" height="${h - 8}" fill="#fff" opacity=".12"/>
</g>`;
}

/** Random-walk chart path inside a box. */
export function walk(seed, x, y, w, h, n = 60, trend = 0.35) {
  const r = rng(seed);
  let v = 0.5;
  const pts = [];
  for (let i = 0; i < n; i++) {
    v += (r() - 0.5 + (trend - 0.3) * 0.1) * 0.12;
    v = Math.min(0.95, Math.max(0.05, v));
    pts.push([x + (w * i) / (n - 1), y + h * (1 - v)]);
  }
  return pts;
}

export const path = (pts) => pts.map((p, i) => `${i ? "L" : "M"}${p[0].toFixed(1)},${p[1].toFixed(1)}`).join(" ");

export function candles(seed, x, y, w, h, n = 18) {
  const r = rng(seed);
  let v = 0.5;
  const cw = w / n;
  let out = "";
  for (let i = 0; i < n; i++) {
    const o = v;
    v = Math.min(0.9, Math.max(0.1, v + (r() - 0.45) * 0.18));
    const c = v, hi = Math.max(o, c) + r() * 0.06, lo = Math.min(o, c) - r() * 0.06;
    const up = c >= o, col = up ? "#1fa98f" : "#e0655a";
    const cx = x + cw * i + cw / 2;
    out += `<line x1="${cx}" x2="${cx}" y1="${y + h * (1 - hi)}" y2="${y + h * (1 - lo)}" stroke="${col}" stroke-width="2"/>`;
    out += `<rect x="${cx - cw * 0.3}" y="${y + h * (1 - Math.max(o, c))}" width="${cw * 0.6}" height="${Math.max(3, h * Math.abs(o - c))}" rx="1.5" fill="${col}"/>`;
  }
  return out;
}

/** Phone with copper frame and a trading screen. */
export function phone(id, x, y, w, seed = 7, label = "EUR/USD") {
  const h = w * 2.02, b = w * 0.045, r = w * 0.16;
  const sx = x + b, sy = y + b, sw = w - 2 * b, sh = h - 2 * b;
  const up = walk(seed, sx + sw * 0.06, sy + sh * 0.42, sw * 0.88, sh * 0.44, 70, 0.45);
  const dn = up.map(([px, py], i) => [px, py + 14 + Math.sin(i / 4) * 6]);
  return `<g filter="url(#${id}-shadow)">
  <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="url(#${id}-copper)"/>
  <rect x="${sx}" y="${sy}" width="${sw}" height="${sh}" rx="${r * 0.8}" fill="url(#${id}-screen)"/>
  <rect x="${x + w * 0.36}" y="${sy + 8}" width="${w * 0.28}" height="${w * 0.05}" rx="${w * 0.025}" fill="#1b1f22"/>
  <text x="${x + w / 2}" y="${sy + sh * 0.1}" text-anchor="middle" font-family="${FONT}" font-weight="800" font-size="${w * 0.065}" fill="#1d2939">${label} ▾</text>
  <text x="${sx + sw * 0.27}" y="${sy + sh * 0.2}" text-anchor="middle" font-family="${FONT}" font-weight="800" font-size="${w * 0.09}" fill="#1d2939">1.0852</text>
  <text x="${sx + sw * 0.73}" y="${sy + sh * 0.2}" text-anchor="middle" font-family="${FONT}" font-weight="800" font-size="${w * 0.09}" fill="#1d2939">1.0854</text>
  <rect x="${sx + sw * 0.05}" y="${sy + sh * 0.24}" width="${sw * 0.43}" height="${sh * 0.055}" rx="6" fill="#e0655a"/>
  <rect x="${sx + sw * 0.52}" y="${sy + sh * 0.24}" width="${sw * 0.43}" height="${sh * 0.055}" rx="6" fill="#1fa98f"/>
  <text x="${sx + sw * 0.265}" y="${sy + sh * 0.278}" text-anchor="middle" font-family="${FONT}" font-weight="700" font-size="${w * 0.05}" fill="#fff">SELL</text>
  <text x="${sx + sw * 0.735}" y="${sy + sh * 0.278}" text-anchor="middle" font-family="${FONT}" font-weight="700" font-size="${w * 0.05}" fill="#fff">BUY</text>
  ${[0, 1, 2, 3, 4].map((i) => `<line x1="${sx + sw * 0.06}" x2="${sx + sw * 0.94}" y1="${sy + sh * (0.42 + i * 0.11)}" y2="${sy + sh * (0.42 + i * 0.11)}" stroke="#dfe6e6"/>`).join("")}
  <path d="${path(dn)}" fill="none" stroke="#e0655a" stroke-width="2.2" opacity=".8"/>
  <path d="${path(up)}" fill="none" stroke="#1fa98f" stroke-width="2.6"/>
  <rect x="${sx + sw * 0.06}" y="${sy + sh * 0.9}" width="${sw * 0.88}" height="${sh * 0.045}" rx="8" fill="#eef3f3"/>
</g>`;
}

export function laptop(id, x, y, w, seed = 11) {
  const h = w * 0.6, b = w * 0.025;
  return `<g filter="url(#${id}-shadow)">
  <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${w * 0.03}" fill="url(#${id}-dark)"/>
  <rect x="${x + b}" y="${y + b}" width="${w - 2 * b}" height="${h - 2 * b}" rx="${w * 0.015}" fill="#101418"/>
  ${candles(seed, x + w * 0.06, y + h * 0.16, w * 0.6, h * 0.66, 22)}
  <rect x="${x + w * 0.7}" y="${y + h * 0.14}" width="${w * 0.24}" height="${h * 0.7}" rx="6" fill="#1b2227"/>
  ${[0, 1, 2, 3, 4, 5].map((i) => `<rect x="${x + w * 0.72}" y="${y + h * (0.2 + i * 0.1)}" width="${w * (0.08 + (i % 3) * 0.04)}" height="${h * 0.04}" rx="3" fill="${i % 2 ? "#59ded2" : "#3a464d"}"/>`).join("")}
  <path d="M${x - w * 0.08},${y + h + 4} L${x + w * 1.08},${y + h + 4} L${x + w * 1.02},${y + h + w * 0.05} L${x - w * 0.02},${y + h + w * 0.05} Z" fill="url(#${id}-copper)"/>
</g>`;
}

export function globe(id, cx, cy, r) {
  const land = [
    `M${cx - r * 0.55},${cy - r * 0.35} q${r * 0.25},-${r * 0.25} ${r * 0.45},-${r * 0.05} q${r * 0.1},${r * 0.2} -${r * 0.1},${r * 0.35} q-${r * 0.25},${r * 0.1} -${r * 0.35},-${r * 0.3}z`,
    `M${cx - r * 0.1},${cy - r * 0.05} q${r * 0.3},-${r * 0.15} ${r * 0.55},${r * 0.05} q${r * 0.1},${r * 0.3} -${r * 0.15},${r * 0.5} q-${r * 0.3},${r * 0.05} -${r * 0.35},-${r * 0.2} q-${r * 0.1},-${r * 0.2} -${r * 0.05},-${r * 0.35}z`,
    `M${cx + r * 0.3},${cy - r * 0.6} q${r * 0.25},${r * 0.05} ${r * 0.35},${r * 0.25} q-${r * 0.15},${r * 0.1} -${r * 0.35},-${r * 0.05}z`,
    `M${cx - r * 0.45},${cy + r * 0.35} q${r * 0.15},-${r * 0.1} ${r * 0.25},${r * 0.1} q-${r * 0.05},${r * 0.25} -${r * 0.2},${r * 0.25}z`,
  ];
  return `<g filter="url(#${id}-shadow)">
  <circle cx="${cx}" cy="${cy}" r="${r}" fill="url(#${id}-globe)"/>
  ${land.map((d) => `<path d="${d}" fill="#2f9d8f" opacity=".85"/>`).join("")}
  <ellipse cx="${cx - r * 0.35}" cy="${cy - r * 0.45}" rx="${r * 0.25}" ry="${r * 0.12}" fill="#fff" opacity=".25" transform="rotate(-30 ${cx - r * 0.35} ${cy - r * 0.45})"/>
</g>`;
}

export function padlock(id, cx, cy, s) {
  return `<g filter="url(#${id}-soft)">
  <path d="M${cx - s * 0.32},${cy - s * 0.05} v-${s * 0.2} a${s * 0.32},${s * 0.32} 0 0 1 ${s * 0.64},0 v${s * 0.2}" fill="none" stroke="url(#${id}-silver)" stroke-width="${s * 0.11}"/>
  <rect x="${cx - s * 0.5}" y="${cy - s * 0.08}" width="${s}" height="${s * 0.78}" rx="${s * 0.12}" fill="url(#${id}-copper)"/>
  <path d="M${cx - s * 0.18},${cy + s * 0.32} l${s * 0.13},${s * 0.13} l${s * 0.25},-${s * 0.27}" fill="none" stroke="#fff" stroke-width="${s * 0.08}" stroke-linecap="round" stroke-linejoin="round"/>
</g>`;
}

export function shield(id, cx, cy, s) {
  return `<g filter="url(#${id}-shadow)">
  <path d="M${cx},${cy - s * 0.6} L${cx + s * 0.48},${cy - s * 0.42} V${cy + s * 0.02} C${cx + s * 0.48},${cy + s * 0.36} ${cx + s * 0.22},${cy + s * 0.56} ${cx},${cy + s * 0.66} C${cx - s * 0.22},${cy + s * 0.56} ${cx - s * 0.48},${cy + s * 0.36} ${cx - s * 0.48},${cy + s * 0.02} V${cy - s * 0.42} Z" fill="url(#${id}-teal)"/>
  <path d="M${cx},${cy - s * 0.48} L${cx + s * 0.38},${cy - s * 0.34} V${cy + s * 0.02} C${cx + s * 0.38},${cy + s * 0.3} ${cx + s * 0.18},${cy + s * 0.46} ${cx},${cy + s * 0.54} Z" fill="#fff" opacity=".18"/>
</g>`;
}

export function svg(w, h, body, id = "a") {
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${w} ${h}" width="${w}" height="${h}" role="img">${defs(id)}${body}</svg>\n`;
}
