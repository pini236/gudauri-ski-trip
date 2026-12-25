#!/usr/bin/env node
/* Cases for the ski-day summary shape, and the writer of the shared fixture. The allow-list itself is
   server/supabase/functions/api/dayrec_allow.mjs.
     node tools/dayrecday/test.js            check the hand-written expectations, compare with the fixture on disk
     node tools/dayrecday/test.js --write    check, then (re)write tools/fixtures/dayrec-day.json */
'use strict';
const fs = require('fs'), path = require('path');
const OUT = path.join(__dirname, '..', 'fixtures', 'dayrec-day.json'), WRITE = process.argv.includes('--write');

const full = () => ({
  v: 1,
  health: { end: 'user', rec_s: 21600, points: 20900, coverage: 0.97, gaps: { n: 2, total_s: 90, max_s: 60 },
    baro: true, analysis: 'ok', mode: 'day' },
  totals: { descents: 9, lifts: 8, ski_dist_m: 21400, drop_m: 4100, ski_s: 5400, lift_s: 4300, lift_rise_m: 3900,
    max_kmh: 61.4, falls: 1, stops: { rest: 2, queue: 3, long: 1 }, offpiste: { n: 1, drop_m: 120, dist_m: 640 } },
  seq: [
    { k: 'lift', n: ['158744059'], s: 420 },
    { k: 'run', n: ['Soliko 1', 'New Goodaura', 'u473280432'], s: 260 },
    { k: 'rest', n: [], s: 900 },
    { k: 'run', n: [], s: 80, cut: true }
  ]
});
const least = () => ({ v: 1, health: { end: 'unknown', analysis: 'no_points' }, totals: {}, seq: [] });

const cases = [];
function C(name, ok, change, base) {
  const summary = (base || full)();
  if (change) change(summary);
  cases.push({ name, ok, summary });
}
C('a full day', true);
C('only what is required', true, null, least);
C('a cut day, no maximum speed', true, (s) => { s.health.end = 'crash_recovery'; s.totals.max_kmh = null; });
C('still running', true, (s) => { s.health.end = 'running'; });
C('still running, before the first reading', true, (s) => { s.health.end = 'running'; }, least);
C('still running, with a coordinate', false, (s) => { s.health.end = 'running'; s.health.lat = 42.47; });
C('still running, with the time of the checkpoint', false, (s) => { s.health.end = 'running'; s.health.at = 1800000000000; });
C('running in another spelling', false, (s) => { s.health.end = 'Running'; });
C('200 items', true, (s) => { s.seq = Array.from({ length: 200 }, () => ({ k: 'walk', n: [], s: 1 })); });
C('more items than were kept', true, (s) => { s.seq_more = true; });
C('seq_more not a boolean', false, (s) => { s.seq_more = 1; });
C('at the bounds', true, (s) => { s.health.rec_s = 86400; s.totals.lifts = 10000; s.totals.drop_m = 200000; s.totals.max_kmh = 200; });
C('seconds over a day', false, (s) => { s.health.rec_s = 86401; });
C('a count over 10000', false, (s) => { s.totals.falls = 10001; });
C('metres over the bound', false, (s) => { s.totals.ski_dist_m = 200001; });
C('too fast', false, (s) => { s.totals.max_kmh = 201; });
C('nine keys on one item', false, (s) => { s.seq[1].n = Array(9).fill('Soliko 1'); });
C('201 items', false, (s) => { s.seq = Array.from({ length: 201 }, () => ({ k: 'walk', n: [], s: 1 })); });
C('over 16 KB', false, (s) => {
  s.seq = Array.from({ length: 200 }, () => ({ k: 'run', n: Array(8).fill('New Goodaura 1'), s: 1 }));
});
C('a coordinate at the top', false, (s) => { s.lat = 42.47; });
C('a coordinate in health', false, (s) => { s.health.lon = 44.48; });
C('where the maximum was', false, (s) => { s.totals.max_at = [42.47, 44.48]; });
C('a fall position', false, (s) => { s.totals.falls = [{ lat: 42.47, lon: 44.48 }]; });
C('a clock time on an item', false, (s) => { s.seq[0].t = 1800000000000; });
C('a start time', false, (s) => { s.health.start = '2027-01-11T09:00:00Z'; });
C('a timestamp as a number of seconds', false, (s) => { s.seq[0].s = 1800000000000; });
C('a device model', false, (s) => { s.health.device = 'Pixel 9'; });
C('user text', false, (s) => { s.note = 'x'; });
C('moments', false, (s) => { s.totals.moments = ['text']; });
C('text with other marks as a run key', false, (s) => { s.seq[1].n = ['a@b.com']; });
C('a key of 41 characters', false, (s) => { s.seq[1].n = ['a'.repeat(41)]; });
C('a run this server does not know yet', true, (s) => { s.seq[1].n = ['Tatra 3', 'Kobi 2']; });
C('samples up to a day of seconds', true, (s) => { s.health.points = 86400; });
C('more samples than that', false, (s) => { s.health.points = 86401; });
C('a run name as a lift key', false, (s) => { s.seq[0].n = ['Soliko 1']; });
C('a number, not a string, as a lift key', false, (s) => { s.seq[0].n = [158744059]; });
C('coordinates as a key', false, (s) => { s.seq[1].n = ['42.47,44.48']; });
C('cut false', false, (s) => { s.seq[0].cut = false; });
C('an unknown kind', false, (s) => { s.seq[0].k = 'ski'; });
C('an unknown end', false, (s) => { s.health.end = 'battery'; });
C('no end', false, (s) => { delete s.health.end; });
C('an item without n', false, (s) => { delete s.seq[0].n; });
C('a fraction of a second', false, (s) => { s.seq[0].s = 1.5; });
C('a negative count', false, (s) => { s.totals.lifts = -1; });
C('coverage with three decimals', false, (s) => { s.health.coverage = 0.975; });
C('half a gaps object', false, (s) => { delete s.health.gaps.max_s; });
C('version 2', false, (s) => { s.v = 2; });
C('no seq', false, (s) => { delete s.seq; });

// The `disclosure` param of dayrec_day_put, beside `summary`. A case without the key: the param is not sent.
const disclosures = [
  { name: 'the first card', ok: true, disclosure: 1 },
  { name: 'a later card', ok: true, disclosure: 2 },
  { name: 'not sent (a build without the card)', ok: false },
  { name: 'null', ok: false, disclosure: null },
  { name: 'zero', ok: false, disclosure: 0 },
  { name: 'negative', ok: false, disclosure: -1 },
  { name: 'a fraction', ok: false, disclosure: 1.5 },
  { name: 'a number as text', ok: false, disclosure: '1' },
  { name: 'a boolean', ok: false, disclosure: true },
  { name: 'a list', ok: false, disclosure: [1] }
];

(async () => {
  const allow = await import('../../server/supabase/functions/api/dayrec_allow.mjs');
  let fails = 0;
  for (const c of cases) {
    if (allow.allowedSummary(c.summary) !== c.ok) { fails++; console.log('FAIL ' + c.name + ': expected ' + c.ok); }
  }
  for (const c of disclosures) {
    if (allow.allowedDisclosure(c.disclosure) !== c.ok) { fails++; console.log('FAIL disclosure, ' + c.name + ': expected ' + c.ok); }
  }
  const text = JSON.stringify({
    schema: 1,
    note: 'Ski-day summary shape (server/CONTRACT.md, "Ski-day day summaries"), written by tools/dayrecday/test.js --write. ok: the server takes it; else bad_shape. disclosures: the same for the disclosure param beside it.',
    max_bytes: allow.MAX_BYTES,
    cases,
    disclosures
  }) + '\n';
  if (!fails && WRITE) fs.writeFileSync(OUT, text);
  else if (!fails && (!fs.existsSync(OUT) || fs.readFileSync(OUT, 'utf8') !== text)) { fails++; console.log('FAIL the fixture on disk is not current: run with --write'); }
  console.log(cases.length + disclosures.length + ' cases, ' + fails + ' failed');
  process.exit(fails ? 1 : 0);
})();
