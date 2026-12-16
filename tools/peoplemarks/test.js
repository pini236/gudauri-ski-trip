/* node tools/peoplemarks/test.js [--write]: checks the cases against rules.js; --write regenerates the fixture. */
var fs = require('fs'), path = require('path'), R = require('./rules.js');
var file = path.join(__dirname, '..', 'fixtures', 'people-marks.json');
var V = { x0: 0, y0: 108, x1: 390, y1: 452 }, C = { x: 195, y: 280 };
function m(id, x, y, age) { return { id: id, x: x, y: y, age: age || 0 }; }
var cases = [
  { name: 'one member, live, named', me: null, members: [m('a', 100, 200)] },
  { name: 'stale at 61 s, live at exactly 60', me: null, members: [m('a', 100, 200, 61), m('b', 300, 300, 60)] },
  { name: 'gone at exactly 600 s, kept at 599', me: null, members: [m('a', 100, 200, 600), m('b', 300, 300, 599)] },
  { name: 'two touching: one stack, front nearest the centre', me: null, members: [m('a', 180, 270), m('b', 200, 285)] },
  { name: 'exactly 30 apart do not stack', me: null, members: [m('a', 150, 280), m('b', 180, 280)] },
  { name: 'three in a chain: only the seed\'s neighbours join', me: null, members: [m('a', 195, 280), m('b', 220, 280), m('c', 245, 280)] },
  { name: 'a member under my dot slides 20 px away', me: { x: 195, y: 280 }, members: [m('a', 205, 280)] },
  { name: 'a member exactly on my dot slides right', me: { x: 195, y: 280 }, members: [m('a', 195, 280)] },
  { name: 'at 24 px from me no slide', me: { x: 195, y: 280 }, members: [m('a', 219, 280)] },
  { name: 'outside the view is off (edge chip)', me: null, members: [m('a', 100, 80), m('b', 420, 300)] },
  { name: 'names collide: the one nearer the centre keeps it', me: null, members: [m('a', 190, 280), m('b', 250, 290)] },
  { name: 'a chosen lift flag wins over a name', me: null, members: [m('a', 195, 280)], blocks: [{ x: 195, y: 306, w: 120, h: 28 }] },
  { name: 'a stack of stale and live is live; a stack of stale is stale', me: null, members: [m('a', 100, 200, 90), m('b', 110, 205, 10), m('c', 300, 400, 70), m('d', 305, 410, 80)] },
  { name: 'order: stale under live, lower on top, me last', me: { x: 50, y: 440 }, members: [m('a', 100, 200), m('b', 300, 400), m('c', 200, 350, 120)] }
];
cases.forEach(function (c) { c.view = V; c.centre = C; c.blocks = c.blocks || []; c.expect = R.people(c); });
var out = { schema: 1, stale: R.STALE, gone: R.GONE, meR: R.ME_R, slide: R.SLIDE, touch: R.TOUCH, name: { w: R.NW, h: R.NH, dy: R.NDY },
  note: 'People on the mountain (M-15), written by tools/peoplemarks/test.js --write from tools/peoplemarks/rules.js; words in tools/fixtures/README.md, "People on the mountain". Screen px; x and y rounded to 0.1; age in seconds.',
  tol: 0.1, cases: cases };
var text = JSON.stringify(out, null, 1) + '\n';
if (process.argv.indexOf('--write') >= 0) { fs.writeFileSync(file, text); console.log('wrote', cases.length, 'cases'); }
else { var ok = fs.readFileSync(file, 'utf8') === text; console.log(ok ? 'ok ' + cases.length + ' cases' : 'MISMATCH: run --write'); process.exit(ok ? 0 : 1); }
