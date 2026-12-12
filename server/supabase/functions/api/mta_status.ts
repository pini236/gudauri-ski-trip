// MTA lift and trail status -> our /api/status answer. LIVE since 12.12.2026 (api v14): `fetch_status` in actions.ts
// fetches the page and calls `buildStatus`; the pg_cron job `fetch-status-10min` runs it (see server/README.md).
//
// SOURCE (report: docs/handoff/2026-12-12-lift-status-source/REPORT.md): the resort page of the new MTA site,
// https://mta.ski/en/resorts/gudauri-kobi (Gudauri and Kobi on ONE page). It is a server-rendered Next.js page; the data
// is inside `self.__next_f.push([1,"..."])` as `operationalInventory.assets[]`, flat objects like
//   {"assetId","name","effectiveStatus","lastVerifiedAt","reason","estimatedRecoveryAt","type":"lift"|"trail",
//    "liftType","difficulty","operatingFrom","operatingTo",...}
// and `operationalInventory.generatedAt` (when the server built the data). Seen on 12.12.2026 (out of season): 21 lifts
// and 41 trails, all `effectiveStatus` "CLOSED" with `reason` "PLANNED_OPEN_CLOSE". The page's own text table lists the
// status keys OPEN, CLOSED, DISRUPTED (shown "Delayed"), PENDING_CONFIRMATION ("Awaiting opening confirmation") and
// UNKNOWN, and the reasons TECHNICAL_ISSUE, WEATHER, SAFETY, SCHEDULED_MAINTENANCE, DAILY_OPENING, ISSUE_RESOLVED, OTHER,
// OUTSIDE_OPERATING_HOURS, AWAITING_CONFIRMATION, PLANNED_OPEN_CLOSE. Only CLOSED was seen in data; OPEN is the page's own
// key for "Open" but an OPEN asset has never been seen, to be confirmed on the first open day.
// Safety rules (unchanged from the first version):
//   * only OPEN means open and only CLOSED means closed; every other value (DISRUPTED, PENDING_CONFIRMATION, UNKNOWN, a
//     new word) is "no information": left out, never open and never closed, and listed in `unknown`;
//   * a page whose structure is not recognised gives `null` (nothing is stored, the answer stays 404);
//   * a name we have no mapping for, or a name that appears twice with different statuses, is left out and in `unknown`.
// `updated` is the page's `generatedAt` (the fetch time if it is missing or in the future).
// The page has no zone field (`area` is empty), so one list maps both Gudauri and Kobi.
// The older page https://status.mta.ski/en/gudauri/{gudauri,kobi} (numeric `status`, no trails, no timestamp) is NOT used:
// unreachable from the cloud session and replaced by this page (see the report).

export type MtaAsset = {
  assetId: string;
  name: string;
  type: "lift" | "trail";
  status: unknown; // effectiveStatus, as given
  reason: string | null;
  lastVerifiedAt: string | null;
};
export type MtaPage = { assets: MtaAsset[]; generatedAt: string | null };

// MTA lift name (lower case) -> our lift name (`name` in site/data/runs-and-lifts.json, the key of `lifts` in /api/status).
// Checked against the page's own catalogue (name, length) in tests/mta_status.test.ts (within 12 percent of our `len`).
export const MTA_LIFT_TO_OURS: Record<string, string> = {
  "pirveli": "Pirveli",
  "soliko": "Soliko",
  "goodaura": "Goodaura",
  "new goodaura": "New Goodaura",
  "kikilo": "Kikilo",
  "kudebi": "Kudebi",
  "snow park": "Snow Park",
  "shino": "Shino",
  "zuma": "Zuma",
  "sadzele": "Sadzele",
  "firni": "Firni",
  "truso": "Truso",
  // "KOBI" appears twice on the page (two gondola assets); both map here and a disagreement leaves the lift out.
  "kobi": "Kobi",
};

// Lifts on the page with no safe match to ours (reported in `unknown`, never shown): Alpina and Bombora (T-bars we do not
// have), "n1" x2, "No Name" x2 and "Beginners Ski Area" (unnamed carpets and a drag lift: we have two unnamed carpets
// and Khada, with no way to tell which is which). Our Khada has no named lift on the page.
export const MTA_LIFT_GAPS = ["alpina", "bombora", "n1", "no name", "beginners ski area"];

// MTA trail name (lower case) -> our piste key (`key` in site/data/runs-and-lifts.json). Built in `trailKeys` from our data
// by the caller/test; the names are the same as ours, except where our `name` differs from our `key`.
// "Ski Way" (8 assets, no way to tell them apart) never maps.
export const MTA_TRAIL_SKIP = ["ski way"];

const PUSH = /self\.__next_f\.push\(\[1,("(?:[^"\\]|\\.)*")\]\)/g;

// The assets and the timestamp inside the page's data; null when there is no recognisable data at all.
export function extractPage(html: string): MtaPage | null {
  let text = "";
  for (const m of html.matchAll(PUSH)) {
    try {
      text += JSON.parse(m[1]);
    } catch {
      return null;
    }
  }
  if (!text) return null;
  const byId = new Map<string, MtaAsset>();
  for (const m of text.matchAll(/\{[^{}]*"effectiveStatus"[^{}]*\}/g)) {
    let o: Record<string, unknown>;
    try {
      o = JSON.parse(m[0]);
    } catch {
      continue;
    }
    if (typeof o.assetId !== "string" || typeof o.name !== "string" || (o.type !== "lift" && o.type !== "trail")) continue;
    byId.set(o.assetId, {
      assetId: o.assetId,
      name: o.name.trim(),
      type: o.type,
      status: o.effectiveStatus,
      reason: typeof o.reason === "string" ? o.reason : null,
      lastVerifiedAt: typeof o.lastVerifiedAt === "string" ? o.lastVerifiedAt : null,
    });
  }
  if (!byId.size) return null;
  const g = text.match(/"generatedAt":"([^"]+)"/);
  return { assets: [...byId.values()], generatedAt: g ? g[1] : null };
}

// Seen to mean closed / open (see the header). Anything else is unknown.
export function isClosed(status: unknown): boolean {
  return status === "CLOSED";
}
export function isOpen(status: unknown): boolean {
  return status === "OPEN";
}

// Reasons that tell the skier something. The planned or routine ones say nothing and are not passed on.
const REASONS: Record<string, string> = { WEATHER: "weather", TECHNICAL_ISSUE: "technical", SAFETY: "safety", SCHEDULED_MAINTENANCE: "maintenance" };

export type Status = {
  updated: string;
  lifts: Record<string, { open: boolean; reason?: string }>;
  pistes: Record<string, { open: boolean }>;
};

// One verdict per name: assets sharing a name must agree, otherwise the name is left out.
function verdicts(assets: MtaAsset[]): Map<string, { open: boolean; reason?: string } | "unknown"> {
  const byName = new Map<string, MtaAsset[]>();
  for (const a of assets) {
    const k = a.name.toLowerCase();
    byName.set(k, [...(byName.get(k) ?? []), a]);
  }
  const out = new Map<string, { open: boolean; reason?: string } | "unknown">();
  for (const [k, list] of byName) {
    const open = list.every((a) => isOpen(a.status)), closed = list.every((a) => isClosed(a.status));
    if (!open && !closed) {
      out.set(k, "unknown");
      continue;
    }
    const reasons = new Set(list.map((a) => REASONS[a.reason ?? ""]).filter(Boolean));
    const v: { open: boolean; reason?: string } = { open };
    if (reasons.size === 1) v.reason = [...reasons][0];
    out.set(k, v);
  }
  return out;
}

// The page -> the answer, or null when nothing could be read. `trailKeys` is our piste name (lower case) -> piste key.
// `unknown` lists what was left out: names with no mapping, and statuses we have not seen.
export function buildStatus(html: string | undefined, trailKeys: Record<string, string>, now: Date): { status: Status | null; unknown: string[] } {
  const unknown: string[] = [];
  const page = html === undefined ? null : extractPage(html);
  if (!page) return { status: null, unknown };
  const lifts: Status["lifts"] = {}, pistes: Status["pistes"] = {};
  const liftV = verdicts(page.assets.filter((a) => a.type === "lift"));
  for (const [k, v] of liftV) {
    const ours = MTA_LIFT_TO_OURS[k];
    if (!ours) {
      unknown.push(`lift/${k}`);
      continue;
    }
    if (v === "unknown") {
      unknown.push(`lift/${k}: status not open or closed`);
      continue;
    }
    lifts[ours] = v;
  }
  const trailV = verdicts(page.assets.filter((a) => a.type === "trail" && !MTA_TRAIL_SKIP.includes(a.name.toLowerCase())));
  for (const [k, v] of trailV) {
    const key = trailKeys[k];
    if (!key) {
      unknown.push(`trail/${k}`);
      continue;
    }
    if (v === "unknown") {
      unknown.push(`trail/${k}: status not open or closed`);
      continue;
    }
    pistes[key] = { open: v.open };
  }
  if (!Object.keys(lifts).length && !Object.keys(pistes).length) return { status: null, unknown };
  const g = page.generatedAt ? new Date(page.generatedAt) : null;
  const updated = g && Number.isFinite(g.getTime()) && g.getTime() <= now.getTime() + 5 * 60_000 ? g : now;
  return { status: { updated: updated.toISOString(), lifts, pistes }, unknown };
}
