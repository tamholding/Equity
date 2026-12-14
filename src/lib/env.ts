// Server configuration, read once from environment variables. No secrets in code.
function req(name: string, fallback?: string): string {
  const v = process.env[name] ?? fallback;
  if (v === undefined || v === "") throw new Error(`Missing environment variable ${name}`);
  return v;
}

export const env = {
  get appUrl() {
    return req("APP_URL", "http://localhost:3480").replace(/\/$/, "");
  },
  get appEnv() {
    return (process.env.APP_ENV ?? "demo") as "demo" | "production" | "test";
  },
  get isDemo() {
    return env.appEnv !== "production";
  },
  get encryptionKey(): Buffer {
    const raw = req("APP_ENCRYPTION_KEY");
    const buf = Buffer.from(raw, "base64");
    if (buf.length !== 32) throw new Error("APP_ENCRYPTION_KEY must be 32 bytes, base64-encoded");
    return buf;
  },
  get secureCookies() {
    return process.env.SECURE_COOKIES === "true" || env.appUrl.startsWith("https://");
  },
  get uploadDir() {
    return process.env.UPLOAD_DIR ?? "/data/uploads";
  },
  smtp: {
    get host() {
      return process.env.SMTP_HOST ?? "";
    },
    get port() {
      return Number(process.env.SMTP_PORT ?? 1025);
    },
    get secure() {
      return process.env.SMTP_SECURE === "true";
    },
    get user() {
      return process.env.SMTP_USER ?? "";
    },
    get pass() {
      return process.env.SMTP_PASS ?? "";
    },
    get from() {
      return process.env.MAIL_FROM ?? "Client Portal <no-reply@localhost>";
    },
  },
};
