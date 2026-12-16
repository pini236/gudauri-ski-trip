/* People on the mountain (group live location, docs/ARCHITECTURE.md M-15, design note 3 of
   design/handoff/2026-12-15-group-location/README.md): where member circles, stacks and names go.
   Pure function on screen px; both apps implement the same rule and prove it on tools/fixtures/people-marks.json
   (written by test.js --write). Who is drawn at all is the server's answer, never decided here. */
(function (root) {
  var STALE = 60, GONE = 600;      // seconds since the point's last write (server time)
  var ME_R = 24, SLIDE = 20;       // a member closer than ME_R to my dot slides SLIDE px away from it
  var TOUCH = 30;                  // two circles closer than this (strictly) stack
  var NW = 90, NH = 22, NDY = 26;  // a name's box, centred NDY px under its circle
  function r1(v) { return Math.round(v * 10) / 10; }
  function d(p, q) { return Math.hypot(p.x - q.x, p.y - q.y); }
  function byId(p, q) { return p.id < q.id ? -1 : p.id > q.id ? 1 : 0; }
  function inside(p, v) { return p.x >= v.x0 && p.x <= v.x1 && p.y >= v.y0 && p.y <= v.y1; }
  function hit(a, b) { return Math.abs(a.x - b.x) < (a.w + b.w) / 2 && Math.abs(a.y - b.y) < (a.h + b.h) / 2; }

  /* c = { view {x0,y0,x1,y1}, centre {x,y}, me {x,y} or null, members [{id, x, y, age}], blocks [{x,y,w,h}] (a chosen lift's flag wins) } */
  function people(c) {
    var gone = [], off = [], live = [];
    c.members.forEach(function (m) {
      if (m.age >= GONE) { gone.push(m.id); return; }
      var p = { id: m.id, x: m.x, y: m.y, stale: m.age >= STALE, slid: false };
      if (c.me) {
        var dd = d(p, c.me);
        if (dd < ME_R) {
          var ux = dd > 0 ? (p.x - c.me.x) / dd : 1, uy = dd > 0 ? (p.y - c.me.y) / dd : 0;
          p.x = r1(p.x + ux * SLIDE); p.y = r1(p.y + uy * SLIDE); p.slid = true;
        }
      }
      if (!inside(p, c.view)) { off.push(p.id); return; }
      live.push(p);
    });
    live.sort(function (p, q) { return d(p, c.centre) - d(q, c.centre) || byId(p, q); });
    var left = live.slice(), marks = [], boxes = (c.blocks || []).slice();
    while (left.length) {
      var seed = left[0];
      var g = left.filter(function (p) { return d(p, seed) < TOUCH; });
      left = left.filter(function (p) { return g.indexOf(p) < 0; });
      var m = { front: seed.id, ids: g.map(function (p) { return p.id; }), n: g.length, x: r1(seed.x), y: r1(seed.y),
                stale: g.every(function (p) { return p.stale; }), slid: seed.slid, named: false };
      var box = { x: m.x, y: m.y + NDY, w: NW, h: NH };
      if (boxes.every(function (b) { return !hit(b, box); })) { m.named = true; boxes.push(box); }
      marks.push(m);
    }
    // drawing order: stale under live, then nearer the bottom on top; my dot is always last (on top)
    var order = marks.slice().sort(function (p, q) { return (p.stale === q.stale ? 0 : p.stale ? -1 : 1) || p.y - q.y || (p.front < q.front ? -1 : 1); })
                     .map(function (m) { return m.front; });
    if (c.me) order.push('me');
    return { marks: marks, order: order, off: off, gone: gone };
  }

  var api = { people: people, STALE: STALE, GONE: GONE, ME_R: ME_R, SLIDE: SLIDE, TOUCH: TOUCH, NW: NW, NH: NH, NDY: NDY };
  if (typeof module !== 'undefined') module.exports = api; else root.PeopleMarks = api;
})(this);
