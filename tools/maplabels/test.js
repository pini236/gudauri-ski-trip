#!/usr/bin/env node
/* Tests of the map label rules, and the writer of the two shared fixtures.
     node tools/maplabels/test.js            check the hand-written expectations, compare with the fixtures on disk
     node tools/maplabels/test.js --write    check, then (re)write tools/fixtures/map-flags.json and food-clusters.json
   Each case carries hand-checked values (`hand`); the full expected values are written from rules.js after they pass.
   Each platform's test reads the two JSON files and proves the same values. */
'use strict';
var fs = require('fs'), path = require('path');
var R = require('./rules.js');
var FIX = path.join(__dirname, '..', 'fixtures'), WRITE = process.argv.indexOf('--write') >= 0;
var fails = 0, checks = 0;
function ok(c, m) { checks++; if (!c) { fails++; console.log('FAIL ' + m); } }
/* every key of `part` must equal the same key in `full` (deep) */
function has(full, part, m) {
  Object.keys(part).forEach(function (k) { ok(JSON.stringify(full[k]) === JSON.stringify(part[k]), m + ' ' + k + ': ' + JSON.stringify(full[k]) + ' != ' + JSON.stringify(part[k])); });
}

var S = { w: 390, h: 844 }, LIFT = 452, SHELF = 574;
function L(name, anchor, w, more, hand) {   /* a lift flag over the lift sheet (half, 452) */
  var c = { name: name, kind: 'lift', screen: S, topLimit: 100, sheetTop: LIFT, flag: { w: w, h: 32 }, anchor: anchor, aboveInModel: true };
  Object.keys(more || {}).forEach(function (k) { c[k] = more[k]; }); c.hand = hand; return c;
}
function T(name, anchor, w, more, hand) {   /* a run tag over the shelf (574) */
  var c = L(name, anchor, w, more, hand); c.kind = 'run'; c.sheetTop = more && more.sheetTop || SHELF; return c;
}
var flags = [
  L('normal: above the top station, centred', { x: 200, y: 300 }, 160, null, { side: 'above', flag: { x: 120, y: 258, w: 160, h: 32 }, stem: { x: 200, y1: 290, y2: 300 }, slid: false, lifted: false }),
  L('near the top (pill top 88, within 100): flips below', { x: 200, y: 130 }, 160, null, { side: 'below', flag: { x: 120, y: 140, w: 160, h: 32 }, stem: { x: 200, y1: 130, y2: 140 } }),
  L('pill top exactly 100: stays above', { x: 200, y: 142 }, 160, null, { side: 'above', flag: { x: 120, y: 100, w: 160, h: 32 } }),
  L('above would leave the model: flips below', { x: 200, y: 300 }, 160, { aboveInModel: false }, { side: 'below', flag: { x: 120, y: 310, w: 160, h: 32 } }),
  L('top station under the sheet: anchors to the highest visible point of the line', { x: 200, y: 500 }, 160,
    { line: [[200, 500], [180, 420], [150, 330], [120, 250]] }, { anchored: 'line', anchor: { x: 120, y: 250 }, side: 'above', flag: { x: 40, y: 208, w: 160, h: 32 } }),
  L('whole line under the sheet: no flag', { x: 200, y: 600 }, 160, { line: [[200, 600], [150, 480]] }, { show: false }),
  L('near the left side: slides, keeps 16, stem stays over the station', { x: 40, y: 300 }, 160, null, { flag: { x: 16, y: 258, w: 160, h: 32 }, stem: { x: 40, y1: 290, y2: 300 }, slid: true }),
  L('station closer to the side than the pill radius: stem stops at the pill end', { x: 20, y: 300 }, 160, null, { flag: { x: 16, y: 258, w: 160, h: 32 }, stem: { x: 32, y1: 290, y2: 300 }, slid: true }),
  L('near the right side: slides, keeps 16', { x: 350, y: 300 }, 160, null, { flag: { x: 214, y: 258, w: 160, h: 32 }, stem: { x: 350, y1: 290, y2: 300 }, slid: true }),
  L('long English name: the pill grows and stays centred', { x: 195, y: 300 }, 300, null, { flag: { x: 45, y: 258, w: 300, h: 32 }, slid: false }),
  L('long English name near the left: slides', { x: 100, y: 300 }, 300, null, { flag: { x: 16, y: 258, w: 300, h: 32 }, stem: { x: 100, y1: 290, y2: 300 }, slid: true }),
  L('pill wider than the screen less the margins: starts at 16, never cut', { x: 195, y: 300 }, 380, null, { flag: { x: 16, y: 258, w: 380, h: 32 } }),
  L('below would pass the sheet top minus 12: held at 408, stem hidden', { x: 200, y: 420 }, 160, { aboveInModel: false }, { side: 'below', flag: { x: 120, y: 408, w: 160, h: 32 }, stem: null, lifted: true }),
  L('station just above the sheet, above fits', { x: 200, y: 440 }, 160, null, { side: 'above', flag: { x: 120, y: 398, w: 160, h: 32 }, lifted: false }),
  L('near the top and near the right corner: below and slid', { x: 380, y: 110 }, 200, null, { side: 'below', flag: { x: 174, y: 120, w: 200, h: 32 }, stem: { x: 358, y1: 110, y2: 120 }, slid: true }),
  T('run tag: same rule over the shelf', { x: 250, y: 200 }, 120, null, { side: 'above', flag: { x: 190, y: 158, w: 120, h: 32 } }),
  T('run tag: run top just above the shelf', { x: 200, y: 560 }, 120, null, { side: 'above', flag: { x: 140, y: 518, w: 120, h: 32 }, lifted: false }),
  T('run tag: run top under the shelf, line rises into view', { x: 200, y: 640 }, 120, { line: [[200, 640], [230, 560], [260, 470]] }, { anchored: 'line', anchor: { x: 260, y: 470 }, flag: { x: 200, y: 428, w: 120, h: 32 } })
];
function C(name, onScreen, target, hand) {
  return { name: name, screen: S, chipTop: 108, sheetTop: SHELF, chip: { w: 150, h: 44 }, onScreen: onScreen, target: target, hand: hand };
}
var chips = [
  C('run above, 10 percent on screen: chip under the top pill', 0.1, { x: 200, y: -150 }, { show: true, edge: 'top', chip: { x: 125, y: 108, w: 150, h: 44 }, clamped: false }),
  C('exactly 20 percent on screen: no chip', 0.2, { x: 200, y: -150 }, { show: false }),
  C('19 percent: chip', 0.19, { x: 200, y: -150 }, { show: true, edge: 'top' }),
  C('run below: chip 12 over the shelf', 0.05, { x: 100, y: 900 }, { show: true, edge: 'bottom', chip: { x: 25, y: 518, w: 150, h: 44 }, clamped: false }),
  C('run above and far right: clamped 16 from the side', 0, { x: 380, y: -50 }, { show: true, edge: 'top', chip: { x: 224, y: 108, w: 150, h: 44 }, clamped: true }),
  C('run below and far left: clamped 16 from the side', 0, { x: -300, y: 1200 }, { show: true, edge: 'bottom', chip: { x: 16, y: 518, w: 150, h: 44 }, clamped: true }),
  C('run off the left side at mid height', 0.1, { x: -200, y: 300 }, { show: true, edge: 'left', chip: { x: 16, y: 278, w: 150, h: 44 }, clamped: false }),
  C('run off the right side near the top: held at 108', 0.1, { x: 600, y: 120 }, { show: true, edge: 'right', chip: { x: 224, y: 108, w: 150, h: 44 }, clamped: true }),
  C('little on screen but its middle is in view: no chip', 0.05, { x: 200, y: 300 }, { show: false })
];

flags.forEach(function (c) { has(R.flag(c), c.hand, 'flag ' + c.name); });
chips.forEach(function (c) { has(R.chip(c), c.hand, 'chip ' + c.name); });
ok(flags.length + chips.length >= 15, 'at least 15 flag and chip cases');

/* ---- food ---- */
var V = { x0: 0, y0: 108, x1: 390, y1: 452 }, CEN = { x: 195, y: 280 };
function P(id, x, y, area) { return { id: id, x: x, y: y, area: area || 'village' }; }
/* scale: px a metre on the ground at the village; the first cases are far (the whole-mountain overview, 0.08), as before L-5 */
function F(name, chip, pins, hand, scale) { return { name: name, chip: chip, centre: CEN, view: V, scale: scale === undefined ? 0.08 : scale, pins: pins, hand: hand }; }
var foods = [
  F('exactly three close pins: one counted cluster', 'all', [P('a', 100, 200), P('b', 110, 205), P('c', 105, 215), P('d', 300, 300)],
    { clusters: [{ ids: ['c', 'b', 'a'], n: 3, x: 105, y: 206.7 }], plain: ['d'], named: ['d'] }),
  F('exactly two close pins: plain dots, no names', 'all', [P('a', 100, 200), P('b', 115, 200), P('c', 300, 300)],
    { clusters: [], plain: ['c', 'b', 'a'], named: ['c'] }),
  F('exactly 30 px apart: not merged (strictly closer); a box edge at 30 does not collide', 'all', [P('a', 195, 280), P('b', 225, 280), P('c', 195, 250)],
    { clusters: [], plain: ['a', 'b', 'c'], named: ['a', 'c'] }),
  F('29 px apart: merged', 'all', [P('a', 195, 280), P('b', 224, 280), P('c', 195, 251)],
    { clusters: [{ ids: ['a', 'b', 'c'], n: 3, x: 204.7, y: 270.3 }], plain: [], named: [] }),
  F('a chain 14 px apart: distance to the seed, not single linkage', 'all', [P('a', 195, 280), P('b', 209, 280), P('c', 223, 280), P('d', 237, 280)],
    { clusters: [{ ids: ['a', 'b', 'c'], n: 3, x: 209, y: 280 }], plain: ['d'], named: ['d'] }),
  F('a chain 25 px apart: pairs only', 'all', [P('a', 195, 280), P('b', 220, 280), P('c', 245, 280), P('d', 270, 280)],
    { clusters: [], plain: ['a', 'b', 'c', 'd'], named: [] }),
  F('names in a row 50 px apart: every other name', 'all', [P('a', 195, 280), P('b', 245, 280), P('c', 295, 280)],
    { named: ['a', 'c'] }),
  F('names one above the other 35 px apart: both', 'all', [P('a', 195, 280), P('b', 195, 315)],
    { named: ['a', 'b'] }),
  F('nearest the centre is named first', 'all', [P('p', 150, 280), P('q', 210, 280)],
    { plain: ['q', 'p'], named: ['q'] }),
  F('equal distance from the centre: id order', 'all', [P('z', 165, 280), P('y', 225, 280)],
    { plain: ['y', 'z'], named: ['y'] }),
  F('village chip: mountain places are quiet, never clustered or named', 'village',
    [P('v1', 195, 280), P('v2', 300, 200), P('m1', 120, 380, 'mountain'), P('m2', 125, 385, 'mountain'), P('m3', 130, 378, 'mountain')],
    { clusters: [], named: ['v1', 'v2'], quiet: ['m1', 'm2', 'm3'] }),
  F('mountain chip leaves most places quiet', 'mountain',
    [P('v1', 190, 280), P('v2', 195, 282), P('v3', 200, 279), P('v4', 205, 285), P('v5', 150, 250), P('v6', 240, 300), P('v7', 260, 260), P('v8', 170, 320),
     P('m1', 80, 150, 'mountain'), P('m2', 330, 420, 'mountain')],
    { clusters: [], plain: ['m1', 'm2'], named: ['m1', 'm2'], quiet: ['v1', 'v2', 'v3', 'v4', 'v5', 'v6', 'v7', 'v8'] }),
  F('a quiet place inside a group does not count toward the cluster', 'village',
    [P('v1', 195, 280), P('v2', 205, 285), P('m1', 200, 275, 'mountain')],
    { clusters: [], plain: ['v1', 'v2'], named: [], quiet: ['m1'] }),
  F('places outside the free area are off (drawn by the stage, not clustered or named)', 'all',
    [P('a', 195, 280), P('b', 200, 90), P('c', 200, 500), P('d', -10, 300)],
    { plain: ['a'], named: ['a'], off: ['b', 'c', 'd'] }),
  F('two clusters and a pair', 'all',
    [P('a', 100, 150), P('b', 110, 155), P('c', 105, 165), P('d', 300, 400), P('e', 310, 395), P('f', 305, 410), P('g', 305, 405), P('h', 200, 300), P('i', 215, 300)],
    { clusters: [{ ids: ['c', 'b', 'a'], n: 3, x: 105, y: 156.7 }, { ids: ['d', 'e', 'g', 'f'], n: 4, x: 305, y: 402.5 }], plain: ['h', 'i'], named: [] }),
  /* L-5 (Pini, 13.12.2026): no clusters unless really far. Not far (scale 0.12 and up): a group of 3 or more is plain pins, unnamed */
  F('not far (the opening, 0.2): three close pins stay plain pins, no names', 'all', [P('a', 100, 200), P('b', 110, 205), P('c', 105, 215), P('d', 300, 300)],
    { clusters: [], plain: ['d', 'c', 'b', 'a'], named: ['d'] }, 0.2),
  F('exactly at the threshold (0.12): not far, no cluster', 'all', [P('a', 195, 280), P('b', 224, 280), P('c', 195, 251)],
    { clusters: [], plain: ['a', 'b', 'c'], named: [] }, 0.12),
  F('just under the threshold (0.119): far, one cluster', 'all', [P('a', 195, 280), P('b', 224, 280), P('c', 195, 251)],
    { clusters: [{ ids: ['a', 'b', 'c'], n: 3, x: 204.7, y: 270.3 }], plain: [], named: [] }, 0.119),
  F('not far, close in (0.6): two groups and a pair are all plain pins', 'all',
    [P('a', 100, 150), P('b', 110, 155), P('c', 105, 165), P('d', 300, 400), P('e', 310, 395), P('f', 305, 410), P('g', 305, 405), P('h', 200, 300), P('i', 215, 300)],
    { clusters: [], plain: ['h', 'i', 'c', 'b', 'a', 'd', 'e', 'g', 'f'], named: [] }, 0.6),
  F('not far, village chip: quiet places stay quiet, the village pins plain', 'village',
    [P('v1', 195, 280), P('v2', 200, 284), P('v3', 205, 279), P('m1', 120, 380, 'mountain'), P('m2', 125, 385, 'mountain'), P('m3', 130, 378, 'mountain')],
    { clusters: [], plain: ['v1', 'v2', 'v3'], named: [], quiet: ['m1', 'm2', 'm3'] }, 0.3),
  F('not far, a far-off place outside the view is still off', 'all', [P('a', 195, 280), P('b', 200, 90)],
    { clusters: [], plain: ['a'], named: ['a'], off: ['b'] }, 0.3)
];
ok(R.FAR === 0.12, 'the far threshold is 0.12 px a metre');
foods.forEach(function (c) { has(R.food(c), c.hand, 'food ' + c.name); });
ok(foods.length >= 21, 'at least 21 food cases');

/* ---- write or compare ---- */
function strip(c) { var o = {}; Object.keys(c).forEach(function (k) { if (k !== 'hand') o[k] = c[k]; }); return o; }
var flagsFile = {
  schema: 1,
  note: 'One placement rule for the lift name flag, the run tag and the edge chip (decision 109, architect condition 2), written by tools/maplabels/test.js --write from tools/maplabels/rules.js. Screen px, origin top left. Rule in words: tools/fixtures/README.md, "Map labels". Flag: above the anchor (stem 10); below when the pill top would be under topLimit or above leaves the model; never lower than sheetTop - 12 - h; slides keeping 16 from the sides; stem x on the anchor, held inside the pill between h/2 from each end; a station under the sheet anchors to the highest visible line vertex. Chip: when onScreen < 0.2 and the target is outside the free area; top edge at chipTop, bottom 12 over the sheet, sides 16; x and y rounded to 0.1, arrowDeg to 1 (0 right, 90 down).',
  tol: 0.1,
  flags: flags.map(function (c) { var o = strip(c); o.expect = R.flag(c); return o; }),
  chips: chips.map(function (c) { var o = strip(c); o.expect = R.chip(c); return o; })
};
var foodFile = {
  schema: 1,
  far: 0.12,
  note: 'The food map: clusters, plain pins, names and quiet dots (decision 109, architect condition 3), written by tools/maplabels/test.js --write from tools/maplabels/rules.js. Recomputed when the camera rests. scale is the screen px a metre on the ground at the village (the larger of 100 m east and 100 m north); clusters only when far, scale strictly under FAR = 0.12 (L-5). Places outside the chip are quiet; in-focus places outside the view are off; the rest are taken nearest the centre first (ties by id); each seed takes every remaining place strictly closer than 30 px to it; when far, 3 or more make a counted cluster at their mean; otherwise plain pins, and a single place is named unless its 78 x 30 box (centred on the pin) overlaps a name already placed. Lists keep that order; x and y rounded to 0.1.',
  tol: 0.1,
  cases: foods.map(function (c) { var o = strip(c); o.expect = R.food(c); return o; })
};
var out = [['map-flags.json', flagsFile], ['food-clusters.json', foodFile]];
if (fails === 0 && WRITE) out.forEach(function (f) { fs.writeFileSync(path.join(FIX, f[0]), JSON.stringify(f[1], null, 1) + '\n'); });
out.forEach(function (f) {
  var p = path.join(FIX, f[0]);
  ok(fs.existsSync(p) && fs.readFileSync(p, 'utf8') === JSON.stringify(f[1], null, 1) + '\n', f[0] + ' matches rules.js (run with --write)');
});
console.log((fails ? 'FAILED ' + fails + ' of ' : 'ok ') + checks + ' checks');
process.exit(fails ? 1 : 0);
