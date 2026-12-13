/* Reference rules for the map labels of the launch feedback build (L-1, L-2, L-3; decision 109).
   One placement rule for the lift name flag, the run tag and the edge chip (architect condition 2), and the food map's
   clusters, plain pins, quiet dots and names (condition 3). Pure functions on screen px; both apps implement the same
   rules and prove them on tools/fixtures/map-flags.json and tools/fixtures/food-clusters.json (written by test.js --write).
   The rules in words: tools/fixtures/README.md, section "Map labels". */
'use strict';
(function (root) {
  function r1(v) { return Math.round(v * 10) / 10; }
  function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }

  /* The name flag (lift) or tag (run). c: { screen: {w, h}, topLimit, sheetTop, flag: {w, h}, anchor: {x, y},
     line: [[x, y], ...] (the line on screen, optional), aboveInModel (default true) }.
     Constants: margin 16 from the sides, 12 above the sheet, stem 10. */
  function flag(c) {
    var W = c.screen.w, m = 16, gap = 12, stem = 10, w = c.flag.w, h = c.flag.h;
    var a = { x: c.anchor.x, y: c.anchor.y }, anchored = 'station';
    if (a.y >= c.sheetTop) {                       /* the station is under the sheet: the highest visible point of the line */
      var best = null;
      (c.line || []).forEach(function (p) {
        if (p[1] >= 0 && p[1] < c.sheetTop && p[0] >= 0 && p[0] <= W && (!best || p[1] < best[1])) best = p;
      });
      if (!best) return { show: false };
      a = { x: best[0], y: best[1] }; anchored = 'line';
    }
    var side = 'above', top = a.y - stem - h;
    if (top < c.topLimit || c.aboveInModel === false) { side = 'below'; top = a.y + stem; }
    var maxTop = c.sheetTop - gap - h, lifted = false;
    if (top > maxTop) { top = maxTop; lifted = true; }
    var left = a.x - w / 2, maxL = W - m - w;
    var slid = left < m || left > maxL;
    left = maxL < m ? m : clamp(left, m, maxL);
    var sx = clamp(a.x, left + h / 2, left + w - h / 2);
    var y1 = side === 'above' ? top + h : a.y, y2 = side === 'above' ? a.y : top;
    return { show: true, side: side, anchored: anchored, anchor: { x: r1(a.x), y: r1(a.y) },
      flag: { x: r1(left), y: r1(top), w: w, h: h }, stem: y2 > y1 ? { x: r1(sx), y1: r1(y1), y2: r1(y2) } : null,
      slid: slid, lifted: lifted };
  }

  /* The edge chip after a hand pan. c: { screen: {w, h}, chipTop, sheetTop, chip: {w, h}, onScreen (0..1, the share of the
     run's line on screen), target: {x, y} (the run's middle point on screen, may be off screen) }.
     Shows when less than 20 percent is on screen and the target is outside the free area (chipTop..sheetTop, 0..w). */
  function chip(c) {
    var W = c.screen.w, m = 16, gap = 12, w = c.chip.w, h = c.chip.h, t = c.target;
    var outside = t.x < 0 || t.x > W || t.y < c.chipTop || t.y > c.sheetTop;
    if (!(c.onScreen < 0.2) || !outside) return { show: false };
    var edge = t.y < c.chipTop ? 'top' : t.y > c.sheetTop ? 'bottom' : t.x < 0 ? 'left' : 'right';
    var lowest = c.sheetTop - gap - h, x, y, clamped = false;
    if (edge === 'top' || edge === 'bottom') {
      y = edge === 'top' ? c.chipTop : lowest;
      x = t.x - w / 2; var cx = clamp(x, m, W - m - w); clamped = cx !== x; x = cx;
    } else {
      x = edge === 'left' ? m : W - m - w;
      y = t.y - h / 2; var cy = clamp(y, c.chipTop, lowest); clamped = cy !== y; y = cy;
    }
    var deg = Math.atan2(t.y - (y + h / 2), t.x - (x + w / 2)) * 180 / Math.PI;
    return { show: true, edge: edge, chip: { x: r1(x), y: r1(y), w: w, h: h }, arrowDeg: Math.round(deg), clamped: clamped };
  }

  /* The food map. c: { pins: [{id, x, y, area: village|mountain}], chip: all|village|mountain, centre: {x, y},
     view: {x0, y0, x1, y1} (the free map area), scale (screen px per metre on the ground at the village, measured over
     100 m east and 100 m north, the larger) }. Constants: cluster radius 30 (strictly closer), 3 or more pins, clusters
     only when far (scale strictly under FAR = 0.12 px a metre, L-5), name box 78 x 30 centred on the pin point. */
  var FAR = 0.12;
  function food(c) {
    var R = 30, MIN = 3, BW = 78, BH = 30, v = c.view, far = c.scale < FAR;
    var focus = [], quiet = [], off = [];
    c.pins.forEach(function (p) {
      if (c.chip !== 'all' && p.area !== c.chip) quiet.push(p.id);
      else if (p.x < v.x0 || p.x > v.x1 || p.y < v.y0 || p.y > v.y1) off.push(p.id);
      else focus.push(p);
    });
    function d(p, q) { return Math.hypot(p.x - q.x, p.y - q.y); }
    focus.sort(function (p, q) { return d(p, c.centre) - d(q, c.centre) || (p.id < q.id ? -1 : p.id > q.id ? 1 : 0); });
    var left = focus.slice(), clusters = [], plain = [], named = [], boxes = [];
    while (left.length) {
      var seed = left.shift();
      var near = left.filter(function (p) { return d(p, seed) < R; });
      left = left.filter(function (p) { return near.indexOf(p) < 0; });
      var g = [seed].concat(near);
      if (far && g.length >= MIN) {
        var sx = 0, sy = 0; g.forEach(function (p) { sx += p.x; sy += p.y; });
        clusters.push({ ids: g.map(function (p) { return p.id; }), n: g.length, x: r1(sx / g.length), y: r1(sy / g.length) });
        continue;
      }
      g.forEach(function (p) {
        plain.push(p.id);
        if (g.length === 1 && boxes.every(function (b) { return Math.abs(b.x - p.x) >= BW || Math.abs(b.y - p.y) >= BH; })) {
          boxes.push(p); named.push(p.id);
        }
      });
    }
    return { clusters: clusters, plain: plain, named: named, quiet: quiet, off: off };
  }

  var api = { flag: flag, chip: chip, food: food, FAR: FAR };
  if (typeof module !== 'undefined') module.exports = api; else root.MapLabels = api;
})(this);
