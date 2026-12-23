// The allow-list of the ski-day summary (server/CONTRACT.md, "Ski-day day summaries"). The ONE place it is defined:
// the function imports it, and tools/dayrecday/ writes tools/fixtures/dayrec-day.json with it. Anything that is not
// listed here is refused: nothing with a place or a clock time may reach the table.

export const MAX_BYTES = 16384; // of the summary, as sent; the table checks the same
export const MAX_SEQ = 200;
export const MAX_KEYS = 20;
const MAX_INT = 1000000; // also keeps a timestamp (13 digits) out of any number

const END = ["user", "idle", "outside", "crash_recovery", "full", "auto", "unknown"];
const ANALYSIS = ["ok", "no_points", "failed", "unknown"];
const MODE = ["day", "run"];
const KIND = ["lift", "run", "rest", "queue", "long", "walk", "ascent", "drive"];
// Our own keys (site/data/runs-and-lifts.json): a lift's numeric id, a piste's key ("Soliko 1", "New Goodaura",
// "u473280432"). A pattern, not a list: a newer app may know a run this server does not.
const LIFT = /^[0-9]{1,12}$/;
const PISTE = /^(u[0-9]{1,12}|[A-Z][a-z]{1,15}( [A-Z][a-z]{1,15})?( [0-9]{1,2})?)$/;

const int = (v) => Number.isInteger(v) && v >= 0 && v <= MAX_INT;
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

const gaps = object({ n: int, total_s: int, max_s: int }, ["n", "total_s", "max_s"]);
const health = object({
  end: oneOf(END),
  rec_s: int,
  points: int,
  coverage: (v) => typeof v === "number" && v >= 0 && v <= 1 && Number(v.toFixed(2)) === v,
  gaps,
  baro: bool,
  analysis: oneOf(ANALYSIS),
  mode: oneOf(MODE),
}, ["end", "analysis"]);
const totals = object({
  descents: int,
  lifts: int,
  ski_dist_m: int,
  drop_m: int,
  ski_s: int,
  lift_s: int,
  lift_rise_m: int,
  max_kmh: (v) => v === null || (typeof v === "number" && v >= 0 && v <= 300),
  falls: int,
  stops: object({ rest: int, queue: int, long: int }),
  offpiste: object({ n: int, drop_m: int, dist_m: int }),
});
const itemShape = object({ k: oneOf(KIND), n: array(MAX_KEYS, (v) => typeof v === "string"), s: int, cut: (v) => v === true }, ["k", "n", "s"]);
const item = (v) => itemShape(v) && v.n.every((key) => (v.k === "lift" ? LIFT : PISTE).test(key));
const summary = object({ v: (v) => v === 1, health, totals, seq: array(MAX_SEQ, item) }, ["v", "health", "totals", "seq"]);

/** True only for a summary in exactly the allowed shape and size. */
export function allowedSummary(v) {
  return summary(v) && new TextEncoder().encode(JSON.stringify(v)).length <= MAX_BYTES;
}
