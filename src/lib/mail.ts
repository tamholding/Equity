import nodemailer from "nodemailer";
import { env } from "./env";
import { log } from "./log";

let transport: nodemailer.Transporter | null = null;

function getTransport() {
  if (!env.smtp.host) return null;
  transport ??= nodemailer.createTransport({
    host: env.smtp.host,
    port: env.smtp.port,
    secure: env.smtp.secure,
    auth: env.smtp.user ? { user: env.smtp.user, pass: env.smtp.pass } : undefined,
  });
  return transport;
}

const esc = (s: string) => s.replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]!);

/** Sends a simple bilingual e-mail with an optional action button. Failures are logged, not thrown. */
export async function sendMail(opts: {
  to: string; subject: string; locale: string; heading: string; lines: string[]; action?: { label: string; url: string };
}) {
  const t = getTransport();
  if (!t) {
    log.warn("mail_not_configured", { to: opts.to, subject: opts.subject });
    return false;
  }
  const dir = opts.locale === "ar" ? "rtl" : "ltr";
  const html = `<!doctype html><html dir="${dir}"><body style="margin:0;background:#f3f5f8;font-family:Segoe UI,Tahoma,Arial,sans-serif">
<table width="100%" cellpadding="0" cellspacing="0"><tr><td align="center" style="padding:32px 12px">
<table width="560" cellpadding="0" cellspacing="0" style="background:#fff;border-radius:14px;overflow:hidden">
<tr><td style="background:#1f1f1f;color:#fff;padding:20px 28px;font-size:18px;font-weight:700">${esc(opts.heading)}</td></tr>
<tr><td style="padding:28px;color:#1d2939;font-size:15px;line-height:1.7">
${opts.lines.map((l) => `<p style="margin:0 0 12px">${esc(l)}</p>`).join("")}
${opts.action ? `<p style="margin:24px 0"><a href="${esc(opts.action.url)}" style="background:#59ded2;color:#062523;text-decoration:none;padding:12px 22px;border-radius:999px;font-weight:700">${esc(opts.action.label)}</a></p><p style="font-size:12px;color:#667085;word-break:break-all">${esc(opts.action.url)}</p>` : ""}
</td></tr></table></td></tr></table></body></html>`;
  try {
    await t.sendMail({ from: env.smtp.from, to: opts.to, subject: opts.subject, html, text: [...opts.lines, opts.action?.url ?? ""].join("\n\n") });
    return true;
  } catch (err) {
    log.error("mail_send_failed", { to: opts.to, err });
    return false;
  }
}
