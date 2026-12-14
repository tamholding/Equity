// Calendar periods computed in the business time zone (a WebsiteSetting).
// Pure functions: unit tested.

export type PeriodKey =
  | "today" | "yesterday" | "7d" | "30d" | "this_month" | "last_month"
  | "3m" | "this_year" | "all" | "custom";

export const PERIOD_KEYS: PeriodKey[] = [
  "today", "yesterday", "7d", "30d", "this_month", "last_month", "3m", "this_year", "all", "custom",
];

export type YMD = { y: number; m: number; d: number };

/** Calendar date of `instant` as seen in `tz`. */
export function zonedYmd(instant: Date, tz: string): YMD {
  const parts = new Intl.DateTimeFormat("en-CA", {
    timeZone: tz, year: "numeric", month: "2-digit", day: "2-digit",
  }).formatToParts(instant);
  const get = (t: string) => Number(parts.find((p) => p.type === t)!.value);
  return { y: get("year"), m: get("month"), d: get("day") };
}

/** Offset (ms) of `tz` from UTC at `instant`. */
function tzOffsetMs(instant: Date, tz: string): number {
  const parts = new Intl.DateTimeFormat("en-US", {
    timeZone: tz, hourCycle: "h23", year: "numeric", month: "2-digit", day: "2-digit",
    hour: "2-digit", minute: "2-digit", second: "2-digit",
  }).formatToParts(instant);
  const get = (t: string) => Number(parts.find((p) => p.type === t)!.value);
  const asUtc = Date.UTC(get("year"), get("month") - 1, get("day"), get("hour"), get("minute"), get("second"));
  return asUtc - Math.floor(instant.getTime() / 1000) * 1000;
}

/** UTC instant of local midnight on a calendar date in `tz` (handles DST by re-checking the offset). */
export function zonedMidnight(ymd: YMD, tz: string): Date {
  const guess = Date.UTC(ymd.y, ymd.m - 1, ymd.d);
  let ts = guess - tzOffsetMs(new Date(guess), tz);
  const off2 = tzOffsetMs(new Date(ts), tz);
  ts = guess - off2;
  return new Date(ts);
}

export function addDays(ymd: YMD, n: number): YMD {
  const t = new Date(Date.UTC(ymd.y, ymd.m - 1, ymd.d + n));
  return { y: t.getUTCFullYear(), m: t.getUTCMonth() + 1, d: t.getUTCDate() };
}

export function addMonths(ymd: YMD, n: number): YMD {
  const t = new Date(Date.UTC(ymd.y, ymd.m - 1 + n, 1));
  return { y: t.getUTCFullYear(), m: t.getUTCMonth() + 1, d: 1 };
}

export function ymdString(v: YMD): string {
  return `${v.y}-${String(v.m).padStart(2, "0")}-${String(v.d).padStart(2, "0")}`;
}

export function parseYmd(s: string): YMD | null {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(s);
  if (!m) return null;
  const v = { y: +m[1], m: +m[2], d: +m[3] };
  const t = new Date(Date.UTC(v.y, v.m - 1, v.d));
  if (t.getUTCFullYear() !== v.y || t.getUTCMonth() + 1 !== v.m || t.getUTCDate() !== v.d) return null;
  return v;
}

export type Range = {
  key: PeriodKey;
  /** inclusive start; null = from the beginning */
  from: Date | null;
  /** exclusive end */
  to: Date;
  fromYmd: YMD | null;
  /** last calendar day included */
  toYmd: YMD;
  /** chart granularity */
  bucket: "hour" | "day";
};

/**
 * Resolves a period key to a UTC range. `custom` uses inclusive calendar dates.
 * `accountCreated` bounds the "all" period for chart purposes.
 */
export function resolvePeriod(
  key: PeriodKey, tz: string, now: Date, custom?: { from?: string; to?: string },
): Range {
  const today = zonedYmd(now, tz);
  const mk = (fromYmd: YMD | null, lastYmd: YMD, bucket: "hour" | "day" = "day"): Range => ({
    key,
    from: fromYmd ? zonedMidnight(fromYmd, tz) : null,
    to: zonedMidnight(addDays(lastYmd, 1), tz),
    fromYmd,
    toYmd: lastYmd,
    bucket,
  });
  switch (key) {
    case "today":
      return mk(today, today, "hour");
    case "yesterday": {
      const y = addDays(today, -1);
      return mk(y, y, "hour");
    }
    case "7d":
      return mk(addDays(today, -6), today);
    case "30d":
      return mk(addDays(today, -29), today);
    case "this_month":
      return mk({ ...today, d: 1 }, today);
    case "last_month": {
      const start = addMonths({ ...today, d: 1 }, -1);
      const end = addDays({ ...today, d: 1 }, -1);
      return mk(start, end);
    }
    case "3m":
      return mk(addDays(addMonths({ ...today, d: 1 }, -3), today.d - 1), today);
    case "this_year":
      return mk({ y: today.y, m: 1, d: 1 }, today);
    case "all":
      return mk(null, today);
    case "custom": {
      const f = custom?.from ? parseYmd(custom.from) : null;
      const t = custom?.to ? parseYmd(custom.to) : null;
      if (!f || !t) throw new RangeError("invalid_custom_range");
      const [a, b] = ymdString(f) <= ymdString(t) ? [f, t] : [t, f];
      const days = (Date.UTC(b.y, b.m - 1, b.d) - Date.UTC(a.y, a.m - 1, a.d)) / 86400000;
      if (days > 3660) throw new RangeError("range_too_long");
      return mk(a, b, days === 0 ? "hour" : "day");
    }
  }
}
