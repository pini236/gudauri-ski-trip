// Tests for the MTA lift status parser (supabase/functions/api/mta_status.ts), against the trimmed copy of the new MTA
// resort page data, tools/fixtures/mta-status-gudauri-kobi-2026-12-12.json (12.12.2026, out of season: all CLOSED).
// No database: deno test -A tests/mta_status.test.ts
//
// The page itself was not kept (675 KB), so the test pages are BUILT from the fixture's assets in the structure the page
// has (flat objects inside self.__next_f.push). They prove the parser and the mapping; "OPEN" and the other statuses are
// synthetic (the page's own status keys, never seen in data), checked on the first open day.

import { TRAIL_KEYS } from "../supabase/functions/api/trail_keys.ts";
import { buildStatus, extractPage, isClosed, isOpen, MTA_LIFT_GAPS, MTA_LIFT_TO_OURS } from "../supabase/functions/api/mta_status.ts";

const fx = JSON.parse(Deno.readTextFileSync(new URL("../../tools/fixtures/mta-status-gudauri-kobi-2026-12-12.json", import.meta.url)));
const site = JSON.parse(Deno.readTextFileSync(new URL("../../site/data/runs-and-lifts.json", import.meta.url)));
const NOW = new Date("2027-01-12T07:05:00Z");

// our piste name (lower case) -> key, as the server will build it from site/data/runs-and-lifts.json
const trailKeys: Record<string, string> = {};
for (const p of site.pistes) if (p.name) trailKeys[String(p.name).trim().toLowerCase()] = p.key;

function eq(a: unknown, e: unknown, what: string) {
  if (JSON.stringify(a) !== JSON.stringify(e)) throw new Error(`${what}: expected ${JSON.stringify(e)}, got ${JSON.stringify(a)}`);
}

type Asset = Record<string, unknown>;
const assets = (): Asset[] => fx.assets.map((a: Asset) => ({ ...a }));

// A page in the page's structure: the data split over several push calls, once in a nested list.
function page(list: Asset[], generatedAt: string | null = fx.generatedAt): string {
  const g = generatedAt ? `,"generatedAt":${JSON.stringify(generatedAt)}` : "";
  const body = `{"children":["$","div",null,{"operationalInventory":{"state":"ready","assets":${JSON.stringify(list)}${g}}}]}`;
  const half = Math.floor(body.length / 2);
  const push = (s: string) => `<script>self.__next_f.push([1,${JSON.stringify(s)}])</script>`;
  return `<html><body>${push(body.slice(0, half))}${push(body.slice(half))}</body></html>`;
}
const setStatus = (list: Asset[], name: string, status: string, reason?: string) => {
  for (const a of list) if (String(a.name).toLowerCase() === name) { a.effectiveStatus = status; if (reason) a.reason = reason; }
  return list;
};

Deno.test("the real out-of-season data: every mapped lift and trail is closed, names are ours", () => {
  const { status, unknown } = buildStatus(page(assets()), trailKeys, NOW);
  eq(status!.updated, "2026-12-12T18:31:20.847Z", "updated is the page's generatedAt");
  eq(Object.keys(status!.lifts).sort(), [...new Set(Object.values(MTA_LIFT_TO_OURS))].sort(), "lifts");
  for (const v of Object.values(status!.lifts)) eq(v, { open: false }, "closed, planned reason not passed on");
  for (const v of Object.values(status!.pistes)) eq(v, { open: false }, "trail closed");
  if (Object.keys(status!.pistes).length < 20) throw new Error("trails were not mapped");
  for (const k of Object.keys(status!.pistes)) if (!site.pistes.some((p: { key: string }) => p.key === k)) throw new Error(`unknown piste key ${k}`);
  // the left out: the gap lifts, the trails with no match of ours, and nothing else
  const left = unknown.filter((u) => u.startsWith("lift/")).map((u) => u.slice(5)).sort();
  eq(left, [...MTA_LIFT_GAPS].sort(), "left out lifts are exactly the gap list");
});

Deno.test("the lift mapping: the page's catalogue has the lift and the length agrees with ours", () => {
  // MTA asset name -> the start of the name in the page's own catalogue (spelling differs there)
  const cat: Record<string, string> = {
    "pirveli": "Pirveli", "soliko": "Soliko", "goodaura": "Gudaura", "new goodaura": "Akhali gudaura", "kikilo": "Kikilo",
    "kudebi": "Akhali kudebi", "snow park": "Snou parki", "shino": "Shino", "zuma": "Zuma", "sadzele": "Sadzele",
    "firni": "Firni", "truso": "Truso", "kobi": "Kobi",
  };
  const ours = new Map<string, { len: number }>(site.lifts.filter((l: { name: string }) => l.name).map((l: { name: string }) => [l.name, l]));
  for (const [mta, name] of Object.entries(MTA_LIFT_TO_OURS)) {
    const c = fx.catalogLifts.find((l: { name: string }) => l.name.startsWith(cat[mta]));
    const o = ours.get(name);
    if (!c) throw new Error(`${mta} is not in the page's catalogue`);
    if (!o) throw new Error(`${name} is not a lift in site/data/runs-and-lifts.json`);
    const len = parseFloat(c.length);
    if (Math.abs(len - o.len) / o.len > 0.12) throw new Error(`${mta} -> ${name}: length ${len} vs ${o.len}`);
    if (!fx.assets.some((a: Asset) => a.type === "lift" && String(a.name).toLowerCase() === mta)) throw new Error(`${mta} is not a lift asset`);
  }
});

Deno.test("every lift asset on the page is mapped or on the gap list", () => {
  for (const a of fx.assets) {
    if (a.type !== "lift") continue;
    const k = String(a.name).toLowerCase();
    if (!(k in MTA_LIFT_TO_OURS) && !MTA_LIFT_GAPS.includes(k)) throw new Error(`lift ${a.name} has no mapping and is not in the gaps`);
  }
});

Deno.test("OPEN is open, a weather reason is passed on, the planned reason is not", () => {
  const list = setStatus(setStatus(assets(), "kudebi", "OPEN"), "sadzele", "CLOSED", "WEATHER");
  setStatus(list, "pirveli", "OPEN"); // lift Pirveli and trail Pirveli share the name
  const { status } = buildStatus(page(list), trailKeys, NOW);
  eq(status!.lifts["Kudebi"], { open: true }, "open lift");
  eq(status!.lifts["Sadzele"], { open: false, reason: "weather" }, "closed for weather");
  eq(status!.lifts["Soliko"], { open: false }, "planned closing says nothing");
  eq(status!.pistes["Pirveli"], { open: true }, "trail by our key");
});

Deno.test("an unseen status is not guessed: left out, never open or closed", () => {
  let list = setStatus(assets(), "kudebi", "DISRUPTED");
  list = setStatus(list, "sadzele", "PENDING_CONFIRMATION");
  list = setStatus(list, "zuma", "UNKNOWN");
  list = setStatus(list, "shino", "open"); // wrong case is not the page's key
  const { status, unknown } = buildStatus(page(list), trailKeys, NOW);
  for (const n of ["Kudebi", "Sadzele", "Zuma", "Shino"]) if (n in status!.lifts) throw new Error(`${n} should be left out`);
  for (const n of ["kudebi", "sadzele", "zuma", "shino"]) if (!unknown.includes(`lift/${n}: status not open or closed`)) throw new Error(`${n} not reported`);
  eq([isClosed("CLOSED"), isClosed("OPEN"), isClosed(1), isClosed(undefined)], [true, false, false, false], "isClosed");
  eq([isOpen("OPEN"), isOpen("DISRUPTED"), isOpen("open"), isOpen(undefined)], [true, false, false, false], "isOpen");
});

Deno.test("two assets with one name must agree (the two KOBI gondolas)", () => {
  const list = assets();
  const kobi = list.filter((a) => String(a.name).toLowerCase() === "kobi" && a.type === "lift");
  eq(kobi.length, 2, "the fixture has two KOBI lifts");
  kobi[0].effectiveStatus = "OPEN";
  const { status, unknown } = buildStatus(page(list), trailKeys, NOW);
  if ("Kobi" in status!.lifts) throw new Error("a disagreement must leave Kobi out");
  if (!unknown.includes("lift/kobi: status not open or closed")) throw new Error("not reported");
  kobi[1].effectiveStatus = "OPEN";
  eq(buildStatus(page(list), trailKeys, NOW).status!.lifts["Kobi"], { open: true }, "agree: open");
});

Deno.test("Ski Way is never mapped, and duplicate trail names that disagree are left out", () => {
  const list = assets();
  const kud = list.filter((a) => a.type === "trail" && a.name === "Kudebi 1");
  eq(kud.length, 2, "two Kudebi 1 trails");
  kud[0].effectiveStatus = "OPEN";
  const { status, unknown } = buildStatus(page(list), trailKeys, NOW);
  if ("Kudebi 1" in status!.pistes) throw new Error("disagreeing duplicate must be left out");
  if (!unknown.includes("trail/kudebi 1: status not open or closed")) throw new Error("not reported");
  if (unknown.some((u) => u.startsWith("trail/ski way"))) throw new Error("Ski Way is skipped silently");
});

Deno.test("updated: the page's time, or the fetch time when it is missing or in the future", () => {
  eq(buildStatus(page(assets(), null), trailKeys, NOW).status!.updated, NOW.toISOString(), "missing");
  eq(buildStatus(page(assets(), "2027-01-13T00:00:00Z"), trailKeys, NOW).status!.updated, NOW.toISOString(), "future");
  eq(buildStatus(page(assets(), "nonsense"), trailKeys, NOW).status!.updated, NOW.toISOString(), "unparseable");
});

Deno.test("an unknown structure gives no answer", () => {
  for (const html of ["", "<html>500 Internal Server Error</html>", "<script>self.__next_f.push([1,\"hello\"])</script>", page([]), page([{ name: "Pirveli", effectiveStatus: "CLOSED" }]), page([{ assetId: "x", name: "Pirveli", type: "other", effectiveStatus: "CLOSED" }])]) {
    eq(extractPage(html), null, "extract: " + html.slice(0, 30));
    eq(buildStatus(html, trailKeys, NOW).status, null, "build");
  }
  eq(buildStatus(undefined, trailKeys, NOW).status, null, "no page");
  eq(buildStatus("<script>self.__next_f.push([1,\"{broken\"])</script><script>self.__next_f.push([1,\"x]\"])", trailKeys, NOW).status, null, "broken");
  // a page whose assets are all unmapped gives nothing, not an empty answer
  eq(buildStatus(page([{ assetId: "a", name: "Mystery", type: "lift", effectiveStatus: "CLOSED" }]), trailKeys, NOW).status, null, "all unmapped");
});

Deno.test("repeated objects are deduplicated by asset id", () => {
  const one = assets().find((a) => a.name === "SHINO")!;
  eq(extractPage(page([one, one]))!.assets.length, 1, "deduplicated");
});

Deno.test("trail_keys.ts equals the site data (run tools/build-trail-keys.py when it fails)", () => {
  eq(TRAIL_KEYS, trailKeys, "TRAIL_KEYS");
});
