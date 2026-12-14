// Fixed-window in-memory rate limiter. Suitable for the single app container this
// project runs; a multi-instance deployment should move this to Redis.
import { ApiError } from "./http";

const buckets = new Map<string, { count: number; resetAt: number }>();
let lastSweep = Date.now();

export function rateLimit(key: string, limit: number, windowMs: number) {
  const now = Date.now();
  if (now - lastSweep > 60_000) {
    for (const [k, b] of buckets) if (b.resetAt <= now) buckets.delete(k);
    lastSweep = now;
  }
  if (process.env.RATE_LIMIT_DISABLED === "true" && process.env.APP_ENV !== "production") return;
  const b = buckets.get(key);
  if (!b || b.resetAt <= now) {
    buckets.set(key, { count: 1, resetAt: now + windowMs });
    return;
  }
  b.count += 1;
  if (b.count > limit) {
    throw new ApiError(429, "rate_limited", { retryAfterSec: Math.ceil((b.resetAt - now) / 1000) });
  }
}
