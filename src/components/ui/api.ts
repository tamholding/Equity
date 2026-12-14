"use client";
// Browser fetch helper: JSON, CSRF header, typed errors.

export class ApiFailure extends Error {
  constructor(public status: number, public code: string, public details?: unknown) {
    super(code);
  }
}

function csrf(): string {
  const m = document.cookie.match(/(?:^|;\s*)fcp_csrf=([^;]+)/);
  return m ? decodeURIComponent(m[1]) : "";
}

export async function api<T = unknown>(url: string, opts: { method?: string; body?: unknown; form?: FormData } = {}): Promise<T> {
  const method = opts.method ?? (opts.body || opts.form ? "POST" : "GET");
  const headers: Record<string, string> = { "x-csrf-token": csrf() };
  if (opts.body !== undefined) headers["content-type"] = "application/json";
  const res = await fetch(url, {
    method, headers, credentials: "same-origin",
    body: opts.form ?? (opts.body !== undefined ? JSON.stringify(opts.body) : undefined),
  });
  const data = res.headers.get("content-type")?.includes("application/json") ? await res.json() : null;
  if (!res.ok) throw new ApiFailure(res.status, data?.error ?? "http_error", data?.details);
  return data as T;
}
