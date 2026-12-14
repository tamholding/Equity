// Account statement exports. Both the Excel and the PDF now render Arabic fully:
// the PDF embeds an Arabic-capable font (IBM Plex Sans Arabic, OFL) and shapes/reorders
// Arabic text (see arabic-text.ts), so Arabic names, descriptions and labels appear correctly
// right-to-left with joined letters, alongside Latin references and numbers.
import { readFileSync } from "node:fs";
import { join } from "node:path";
import ExcelJS from "exceljs";
import { PDFDocument, PDFFont, rgb } from "pdf-lib";
import fontkit from "@pdf-lib/fontkit";
import { statementData } from "./client-data";
import { TX_LABELS, TX_SOURCE_LABELS } from "./labels";
import { getSetting } from "./settings";
import { ymdString } from "./periods";
import { fmtDate } from "./i18n";
import { ApiError } from "./http";
import { hasArabic, shapeText } from "./arabic-text";

type Data = Awaited<ReturnType<typeof statementData>>;
type Loc = "ar" | "en";

export async function statementXlsx(d: Data, locale: Loc) {
  const brand = await getSetting("brand");
  const ar = locale === "ar";
  const wb = new ExcelJS.Workbook();
  wb.creator = brand.siteNameEn;
  const ws = wb.addWorksheet(ar ? "كشف الحساب" : "Statement", { views: [{ rightToLeft: ar, state: "frozen", ySplit: 6 }] });
  const L = (en: string, a: string) => (ar ? a : en);
  ws.addRow([ar ? brand.siteNameAr : brand.siteNameEn]).font = { bold: true, size: 14 };
  ws.addRow([L("Account statement", "كشف حساب"), d.account.accountNumber, d.account.user.fullName, d.account.currency]);
  ws.addRow([L("Opening balance", "الرصيد الافتتاحي"), Number(d.opening), L("Closing balance", "الرصيد الختامي"), Number(d.closing)]);
  ws.addRow([L("Generated", "تاريخ الإصدار"), fmtDate(d.generatedAt, locale, d.tz), d.account.isDemo ? L("DEMO ACCOUNT — fictitious data", "حساب تجريبي — بيانات وهمية") : ""]);
  ws.addRow([]);
  const head = ws.addRow([
    L("Date", "التاريخ"), L("Reference", "المرجع"), L("Type", "النوع"), L("Description", "الوصف"), L("Source", "المصدر"),
    L("External ref", "مرجع خارجي"), L("Credit", "دائن"), L("Debit", "مدين"), L("Balance before", "الرصيد قبل"), L("Balance after", "الرصيد بعد"),
  ]);
  head.font = { bold: true, color: { argb: "FFFFFFFF" } };
  head.fill = { type: "pattern", pattern: "solid", fgColor: { argb: "FF1F1F1F" } };
  for (const r of d.list.items) {
    ws.addRow([
      fmtDate(r.occurredAt, locale, d.tz), r.reference, (TX_LABELS[r.type] ?? { ar: r.type, en: r.type })[locale], r.description,
      (TX_SOURCE_LABELS[r.source] ?? { ar: r.source, en: r.source })[locale], r.externalReference ?? "",
      r.direction === "CREDIT" ? Number(r.amount) : null, r.direction === "DEBIT" ? Number(r.amount) : null,
      r.balanceBefore ? Number(r.balanceBefore) : null, r.balanceAfter ? Number(r.balanceAfter) : null,
    ]);
  }
  ws.columns.forEach((c, i) => { c.width = [20, 22, 18, 40, 18, 18, 14, 14, 16, 16][i]; });
  for (const col of [7, 8, 9, 10]) ws.getColumn(col).numFmt = "#,##0.00";
  ws.getCell("B3").numFmt = ws.getCell("D3").numFmt = "#,##0.00";
  return Buffer.from(await wb.xlsx.writeBuffer());
}

const FONT_DIR = join(process.cwd(), "src", "assets", "fonts");
const fontBytes = (name: string) => readFileSync(join(FONT_DIR, name));

type Col = { w: number; en: string; ar: string; num: boolean; key: string };
const COLS: Col[] = [
  { key: "date", w: 92, en: "Date", ar: "التاريخ", num: false },
  { key: "ref", w: 112, en: "Reference", ar: "المرجع", num: false },
  { key: "type", w: 92, en: "Type", ar: "النوع", num: false },
  { key: "desc", w: 150, en: "Description", ar: "الوصف", num: false },
  { key: "credit", w: 72, en: "Credit", ar: "دائن", num: true },
  { key: "debit", w: 72, en: "Debit", ar: "مدين", num: true },
  { key: "bbefore", w: 82, en: "Balance before", ar: "الرصيد قبل", num: true },
  { key: "bafter", w: 82, en: "Balance after", ar: "الرصيد بعد", num: true },
];

export async function statementPdf(d: Data, locale: Loc = "en") {
  const brand = await getSetting("brand");
  const ar = locale === "ar";
  const L = (en: string, a: string) => (ar ? a : en);
  const pdf = await PDFDocument.create();
  pdf.registerFontkit(fontkit);
  pdf.setTitle(`Statement ${d.account.accountNumber}`);
  pdf.setCreator(brand.siteNameEn);
  // One Arabic-capable font covers Arabic, Latin and digits, so any value renders in either language.
  const font = await pdf.embedFont(fontBytes("IBMPlexSansArabic-Regular.ttf"), { subset: true });
  const bold = await pdf.embedFont(fontBytes("IBMPlexSansArabic-SemiBold.ttf"), { subset: true });
  const W = 842, H = 595, M = 32; // A4 landscape
  let page = pdf.addPage([W, H]);
  let y = H - M;

  const widthOf = (s: string, f: PDFFont, size: number) => f.widthOfTextAtSize(s, size);
  // Draw an already-shaped (visual-order) string one glyph at a time at explicit x positions.
  // Each glyph is its own text operator, so no PDF viewer (incl. pdf.js/Firefox) re-applies bidi
  // and reverses right-to-left runs; the cumulative advances reproduce a normal connected run.
  const drawGlyphs = (v: string, x: number, yy: number, size: number, f: PDFFont, color: ReturnType<typeof rgb>) => {
    let cx = x;
    for (const ch of v) {
      page.drawText(ch, { x: cx, y: yy, size, font: f, color });
      cx += widthOf(ch, f, size);
    }
  };
  // Fit raw (logical) text to a width, then shape it to visual order for drawing.
  const fit = (raw: string, w: number, f: PDFFont, size: number) => {
    const full = shapeText(String(raw ?? ""));
    if (widthOf(full, f, size) <= w) return full;
    let s = String(raw ?? "");
    while (s.length > 1) {
      s = s.slice(0, -1);
      const v = shapeText(s + "…");
      if (widthOf(v, f, size) <= w) return v;
    }
    return shapeText(s);
  };
  // Draw text in a box with alignment. align: "start" (reading start) / "end" / "center".
  const put = (raw: string, boxX: number, boxW: number, yy: number, o: { align?: "start" | "end" | "center"; size?: number; f?: PDFFont; color?: ReturnType<typeof rgb>; rtl?: boolean } = {}) => {
    const size = o.size ?? 8, f = o.f ?? font;
    const v = fit(raw, boxW - 6, f, size);
    const wv = widthOf(v, f, size);
    const rtl = o.rtl ?? ar;
    const start = o.align ?? "start";
    const alignEnd = start === "end" || (start === "start" && rtl);
    const x = start === "center" ? boxX + (boxW - wv) / 2 : alignEnd ? boxX + boxW - 3 - wv : boxX + 3;
    drawGlyphs(v, x, yy, size, f, o.color ?? rgb(0.1, 0.1, 0.12));
  };
  // Left x of column i; columns run right-to-left in Arabic.
  const colX = (i: number) => {
    const before = COLS.slice(0, i).reduce((s, c) => s + c.w, 0);
    return ar ? W - M - before - COLS[i].w : M + before;
  };

  const header = () => {
    page.drawRectangle({ x: 0, y: H - 70, width: W, height: 70, color: rgb(0.122, 0.122, 0.122) });
    page.drawRectangle({ x: 0, y: H - 73, width: W, height: 3, color: rgb(0.349, 0.871, 0.824) });
    const name = ar ? brand.siteNameAr || brand.siteNameEn : brand.siteNameEn || brand.siteNameAr;
    put(name, M, W - 2 * M, H - 34, { size: 16, f: bold, color: rgb(1, 1, 1), align: "start", rtl: ar });
    put(L("Account statement", "كشف الحساب"), M, 300, H - 54, { size: 10, color: rgb(0.8, 0.95, 0.93), align: "start", rtl: ar });
    const right = `${d.account.accountNumber} · ${d.account.currency}`;
    put(right, W - M - 240, 240, H - 34, { size: 11, f: bold, color: rgb(1, 1, 1), align: "end", rtl: false });
    if (d.account.isDemo) put(L("DEMO ACCOUNT - FICTITIOUS DATA", "حساب تجريبي — بيانات وهمية"), W - M - 240, 240, H - 54, { size: 9, f: bold, color: rgb(1, 0.78, 0.4), align: "end" });
    y = H - 92;
    page.drawRectangle({ x: M - 4, y: y - 5, width: W - 2 * M + 8, height: 17, color: rgb(0.93, 0.97, 0.97) });
    for (let i = 0; i < COLS.length; i++) put(ar ? COLS[i].ar : COLS[i].en, colX(i), COLS[i].w, y, { f: bold, align: COLS[i].num ? "end" : "start" });
    y -= 18;
  };
  header();

  const summary = L(
    `Client: ${d.account.user.fullName}    Opening: ${d.opening}    Closing: ${d.closing}    Generated: ${fmtDate(d.generatedAt, "en", d.tz)} (${d.tz})`,
    `العميل: ${d.account.user.fullName}    الرصيد الافتتاحي: ${d.opening}    الرصيد الختامي: ${d.closing}    تاريخ الإصدار: ${fmtDate(d.generatedAt, "ar", d.tz)} (${d.tz})`,
  );
  put(summary, M, W - 2 * M, y, { size: 8, align: "start", rtl: ar });
  y -= 16;

  for (const r of d.list.items) {
    if (y < M + 30) { page = pdf.addPage([W, H]); header(); }
    const typeLbl = (TX_LABELS[r.type] ?? { ar: r.type, en: r.type })[locale];
    const vals: Record<string, string> = {
      date: fmtDate(r.occurredAt, locale, d.tz), ref: r.reference, type: typeLbl, desc: r.description,
      credit: r.direction === "CREDIT" ? String(r.amount) : "", debit: r.direction === "DEBIT" ? String(r.amount) : "",
      bbefore: r.balanceBefore ?? "", bafter: r.balanceAfter ?? "",
    };
    for (let i = 0; i < COLS.length; i++) {
      const c = COLS[i];
      const color = c.key === "credit" ? rgb(0.1, 0.53, 0.33) : c.key === "debit" ? rgb(0.86, 0.21, 0.27) : undefined;
      put(vals[c.key], colX(i), c.w, y, { align: c.num ? "end" : "start", color, rtl: c.num ? false : hasArabic(vals[c.key]) });
    }
    page.drawLine({ start: { x: M - 4, y: y - 4 }, end: { x: W - M + 4, y: y - 4 }, thickness: 0.3, color: rgb(0.85, 0.87, 0.88) });
    y -= 15;
  }
  if (d.list.items.length === 0) put(L("No transactions in this range.", "لا توجد عمليات في هذه الفترة."), M, W - 2 * M, y, { size: 9, align: "start", rtl: ar });

  const pages = pdf.getPages();
  pages.forEach((p, i) => {
    const foot = L(
      `Page ${i + 1} / ${pages.length} · ${ymdString(d.today)} · Figures derived from posted ledger entries.`,
      `صفحة ${i + 1} / ${pages.length} · ${ymdString(d.today)} · الأرقام مستخرجة من قيود دفتر الأستاذ المرحّلة.`,
    );
    const v = shapeText(foot);
    const wv = widthOf(v, font, 7);
    let cx = ar ? W - M - wv : M;
    for (const ch of v) { p.drawText(ch, { x: cx, y: 16, size: 7, font, color: rgb(0.45, 0.47, 0.5) }); cx += widthOf(ch, font, 7); }
  });
  return Buffer.from(await pdf.save());
}

export async function statementResponse(data: Data, format: string | null, locale: Loc) {
  const name = `statement-${data.account.accountNumber}`;
  if (format === "pdf") {
    return new Response(new Uint8Array(await statementPdf(data, locale)), {
      headers: { "Content-Type": "application/pdf", "Content-Disposition": `attachment; filename="${name}.pdf"`, "Cache-Control": "private, no-store" },
    });
  }
  if (format === "xlsx") {
    return new Response(new Uint8Array(await statementXlsx(data, locale)), {
      headers: { "Content-Type": "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "Content-Disposition": `attachment; filename="${name}.xlsx"`, "Cache-Control": "private, no-store" },
    });
  }
  throw new ApiError(400, "invalid_format");
}
