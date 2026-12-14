// Upload storage on the private volume (UPLOAD_DIR), never under public/.
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { join, normalize } from "node:path";
import { createHash, randomBytes } from "node:crypto";
import { env } from "./env";
import { ApiError } from "./http";

const SIGNATURES: { mime: string; ext: string; test: (b: Buffer) => boolean }[] = [
  { mime: "application/pdf", ext: "pdf", test: (b) => b.subarray(0, 5).toString("latin1") === "%PDF-" },
  { mime: "image/png", ext: "png", test: (b) => b.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) },
  { mime: "image/jpeg", ext: "jpg", test: (b) => b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff },
  { mime: "image/webp", ext: "webp", test: (b) => b.subarray(0, 4).toString("latin1") === "RIFF" && b.subarray(8, 12).toString("latin1") === "WEBP" },
];

export type Stored = { storageKey: string; mimeType: string; size: number; sha256: string; originalName: string };

/** Validates by content (magic bytes), not by the client's declared type. SVG is never accepted. */
export async function storeUpload(file: unknown, opts: { images: boolean; documents: boolean; maxBytes: number }): Promise<Stored> {
  if (!(file instanceof File)) throw new ApiError(422, "file_missing");
  if (file.size === 0) throw new ApiError(422, "file_missing");
  if (file.size > opts.maxBytes) throw new ApiError(413, "file_too_large");
  const buf = Buffer.from(await file.arrayBuffer());
  const sig = SIGNATURES.find((s) => s.test(buf));
  const allowed = sig && (sig.mime === "application/pdf" ? opts.documents : opts.images);
  if (!sig || !allowed) throw new ApiError(415, "file_type_not_allowed");
  const now = new Date();
  const dir = `${now.getUTCFullYear()}/${String(now.getUTCMonth() + 1).padStart(2, "0")}`;
  const storageKey = `${dir}/${randomBytes(18).toString("hex")}.${sig.ext}`;
  await mkdir(join(env.uploadDir, dir), { recursive: true });
  await writeFile(join(env.uploadDir, storageKey), buf, { mode: 0o640 });
  const originalName = (file.name || "file").replace(/[^\p{L}\p{N}._ -]/gu, "_").slice(0, 120);
  return { storageKey, mimeType: sig.mime, size: buf.length, sha256: createHash("sha256").update(buf).digest("hex"), originalName };
}

export async function readStored(storageKey: string): Promise<Buffer> {
  const full = normalize(join(env.uploadDir, storageKey));
  if (!full.startsWith(normalize(env.uploadDir))) throw new ApiError(400, "bad_key");
  return readFile(full);
}

export function fileResponse(buf: Buffer, mime: string, name: string, inline: boolean, cache = "private, no-store") {
  return new Response(new Uint8Array(buf), {
    headers: {
      "Content-Type": mime,
      "Content-Length": String(buf.length),
      "Content-Disposition": `${inline ? "inline" : "attachment"}; filename*=UTF-8''${encodeURIComponent(name)}`,
      "X-Content-Type-Options": "nosniff",
      "Content-Security-Policy": "default-src 'none'; img-src 'self'; style-src 'unsafe-inline'; sandbox",
      "Cache-Control": cache,
    },
  });
}
