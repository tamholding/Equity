// Structured JSON logging to stdout (collected by `docker compose logs`).
// Never log passwords, tokens, TOTP codes or full request bodies.
type Level = "info" | "warn" | "error";

function serializeErr(e: unknown) {
  if (e instanceof Error) return { name: e.name, message: e.message, stack: e.stack?.split("\n").slice(0, 8).join("\n") };
  return e;
}

function write(level: Level, msg: string, meta?: Record<string, unknown>) {
  const entry: Record<string, unknown> = { ts: new Date().toISOString(), level, msg };
  if (meta) for (const [k, v] of Object.entries(meta)) entry[k] = k === "err" ? serializeErr(v) : v;
  const line = JSON.stringify(entry);
  if (level === "error") console.error(line);
  else console.log(line);
}

export const log = {
  info: (msg: string, meta?: Record<string, unknown>) => write("info", msg, meta),
  warn: (msg: string, meta?: Record<string, unknown>) => write("warn", msg, meta),
  error: (msg: string, meta?: Record<string, unknown>) => write("error", msg, meta),
};
