import { NextRequest, NextResponse } from "next/server";
import { ZodError, ZodSchema } from "zod";
import { Prisma } from "@prisma/client";
import { safeEqual } from "./auth/crypto";
import { log } from "./log";

export class ApiError extends Error {
  constructor(public status: number, public code: string, public details?: unknown) {
    super(code);
  }
}

export const CSRF_COOKIE = "fcp_csrf";
export const CSRF_HEADER = "x-csrf-token";

export function json(data: unknown, init?: number | ResponseInit) {
  const res = NextResponse.json(data, typeof init === "number" ? { status: init } : init);
  res.headers.set("Cache-Control", "no-store");
  return res;
}

export function clientIp(req: Request): string {
  const xff = req.headers.get("x-forwarded-for");
  if (xff) return xff.split(",")[0].trim().slice(0, 64);
  return req.headers.get("x-real-ip")?.slice(0, 64) ?? "unknown";
}

export function userAgent(req: Request): string {
  return (req.headers.get("user-agent") ?? "").slice(0, 300);
}

/** Double-submit cookie + Origin check for every state-changing request. */
export function checkCsrf(req: NextRequest) {
  const method = req.method.toUpperCase();
  if (method === "GET" || method === "HEAD" || method === "OPTIONS") return;
  const origin = req.headers.get("origin");
  if (origin) {
    const host = req.headers.get("x-forwarded-host") ?? req.headers.get("host");
    let originHost = "";
    try {
      originHost = new URL(origin).host;
    } catch {
      /* invalid */
    }
    if (!host || originHost !== host) throw new ApiError(403, "csrf_origin_mismatch");
  }
  const cookie = req.cookies.get(CSRF_COOKIE)?.value ?? "";
  const header = req.headers.get(CSRF_HEADER) ?? "";
  if (!cookie || !header || !safeEqual(cookie, header)) throw new ApiError(403, "csrf_token_invalid");
}

export async function readJson<T>(req: Request, schema: ZodSchema<T>): Promise<T> {
  let body: unknown;
  try {
    body = await req.json();
  } catch {
    throw new ApiError(400, "invalid_json");
  }
  return schema.parse(body);
}

type Ctx<P> = { params: Promise<P> };
type Handler<P> = (req: NextRequest, params: P) => Promise<Response>;

/** Wraps a route handler: CSRF, error mapping and logging. */
export function route<P = Record<string, string>>(fn: Handler<P>, opts: { csrf?: boolean } = {}) {
  return async (req: NextRequest, ctx: Ctx<P>) => {
    try {
      if (opts.csrf !== false) checkCsrf(req);
      const params = ctx?.params ? await ctx.params : ({} as P);
      return await fn(req, params);
    } catch (err) {
      if (err instanceof ApiError) {
        return json({ error: err.code, details: err.details }, err.status);
      }
      if (err instanceof ZodError) {
        return json({ error: "validation_failed", details: err.flatten() }, 422);
      }
      if (err instanceof RangeError) {
        return json({ error: err.message }, 422);
      }
      if (err instanceof Prisma.PrismaClientKnownRequestError && err.code === "P2002") {
        return json({ error: "duplicate", details: err.meta?.target }, 409);
      }
      if (err instanceof Prisma.PrismaClientKnownRequestError && err.code === "P2025") {
        return json({ error: "not_found" }, 404);
      }
      log.error("unhandled_route_error", { path: req.nextUrl.pathname, method: req.method, err });
      return json({ error: "internal_error" }, 500);
    }
  };
}
