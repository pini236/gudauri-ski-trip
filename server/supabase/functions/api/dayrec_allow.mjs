// The allow-list of the ski-day summary (server/CONTRACT.md, "Ski-day day summaries"). The ONE place it is defined:
// the function imports it, and tools/dayrecday/ writes tools/fixtures/dayrec-day.json with it. Anything that is not
// listed here is refused: nothing with a place or a clock time may reach the table.

export const MAX_BYTES = 16384; // of the summary, as sent; the table checks the same
export const MAX_SEQ = 200;
export const MAX_KEYS = 8;
// Bounds, so that a number cannot carry anything else (a timestamp never fits).
const MAX_SECONDS = 86400;
const MAX_COUNT = 10000;
const MAX_METRES = 200000;
const MAX_KMH = 200;

// "running": a checkpoint of a recording that has not ended yet; every other value is how it ended.
const END = ["running", "user", "idle", "outside", "crash_recovery", "full", "auto", "unknown"];
const ANALYSIS = ["ok", "no_points", "failed", "unknown"];
const MODE = ["day", "run"];
const KIND = ["lift", "run", "rest", "queue", "long", "walk", "ascent", "drive"];
// Our own keys (site/data/runs-and-lifts.json): a lift's numeric id, a piste's key ("Soliko 1", "New Goodaura",
// "u473280432"). A pattern, not a list: a newer app may know a run this server does not.
const LIFT = /^[0-9]{1,12}$/;
const PISTE = /^[A-Za-z0-9][A-Za-z0-9 .-]{0,39}$/;

const upTo = (max) => (v) => Number.isInteger(v) && v >= 0 && v <= max;
const secs = upTo(MAX_SECONDS), count = upTo(MAX_COUNT), metres = upTo(MAX_METRES);
const bool = (v) => typeof v === "boolean";
const oneOf = (list) => (v) => list.includes(v);

// An object with no key outside `rules`, every key in `required` present, and every present value accepted.
function object(rules, required = []) {
  return (v) =>
    typeof v === "object" && v !== null && !Array.isArray(v) &&
    required.every((k) => Object.hasOwn(v, k)) &&
    Object.keys(v).every((k) => Object.hasOwn(rules, k) && rules[k](v[k]));
}
const array = (max, item) => (v) => Array.isArray(v) && v.length <= max && v.every(item);

const gaps = object({ n: count, total_s: secs, max_s: secs }, ["n", "total_s", "max_s"]);
const health = object({
  end: oneOf(END),
  rec_s: secs,
  points: secs, // one sample a second,
  coverage: (v) => typeof v === "number" && v >= 0 && v <= 1 && Number(v.toFixed(2)) === v,
  gaps,
  baro: bool,
  analysis: oneOf(ANALYSIS),
  mode: oneOf(MODE),
}, ["end", "analysis"]);
const totals = object({
  descents: count,
  lifts: count,
  ski_dist_m: metres,
  drop_m: metres,
  ski_s: secs,
  lift_s: secs,
  lift_rise_m: metres,
  max_kmh: (v) => v === null || (typeof v === "number" && v >= 0 && v <= MAX_KMH),
  falls: count,
  stops: object({ rest: count, queue: count, long: count }),
  offpiste: object({ n: count, drop_m: metres, dist_m: metres }),
});
const itemShape = object({ k: oneOf(KIND), n: array(MAX_KEYS, (v) => typeof v === "string"), s: secs, cut: (v) => v === true }, ["k", "n", "s"]);
const item = (v) => itemShape(v) && v.n.every((key) => (v.k === "lift" ? LIFT : PISTE).test(key));
const summary = object({ v: (v) => v === 1, health, totals, seq: array(MAX_SEQ, item), seq_more: bool }, ["v", "health", "totals", "seq"]);

/** The version of the recording card the person accepted: a whole number, 1 or more. Sent beside the summary, not in it. */
export function allowedDisclosure(v) {
  return Number.isSafeInteger(v) && v >= 1;
}

/** True only for a summary in exactly the allowed shape and size. */
export function allowedSummary(v) {
  return summary(v) && new TextEncoder().encode(JSON.stringify(v)).length <= MAX_BYTES;
}
