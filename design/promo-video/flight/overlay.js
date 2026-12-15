// Captions of the season flight (season-flight.html). Flight.overlay(el, lang) returns { seek(t) }.
// Rules: every line sits between y 210 and 800; after its 0.4 s entry a line does not move (the exit is a fade only);
// a counting number is set in fixed-width cells (Heebo's digits are proportional); the cover is complete at t = 0 (the poster).
(function () {
'use strict';
const F = window.Flight = window.Flight || {};
const B = s => `<span dir="ltr">${s}</span>`, STAR = '<svg viewBox="0 0 24 24"><path fill="#fff" d="M12 0c1 7 4 11 12 12-8 1-11 5-12 12-1-7-4-11-12-12 8-1 11-5 12-12z"/></svg>';
const TX = {
  he: { dir: 'rtl', isNew: 'חדש', built: `בהקמה, לפי ${B('MTA')}`, approx: 'הקו משוער',
    cover: ['גודאורי · ' + B('26/27'), 'חדש העונה', '2 מסלולים חדשים · 3 מעליות חדשות', 'תאורת לילה · 7.5 ק״מ שלג מלאכותי', `מעליות ותאורה בהקמה, לפי ${B('MTA')}`, 'פתיחת העונה: ' + B('20.12')],
    tatra: [B('Tatra 3'), 3, 'ק״מ', 'מסלול כחול חדש'], lifts: ['3 מעליות חדשות', '2 מעליות גרירה ומסוע מקורה'], night: ['תאורת לילה', `במדרון ${B('New Goodaura')}`],
    snow: ['שלג מלאכותי', 7.5, 'ק״מ חדשים', `ב-${B('Soliko')} וב-${B('Kikilo')}`], kobi: [B('Kobi 3'), 3, 'ק״מ', `מסלול כחול חדש בצד ${B('Kobi')}`],
    cams: ['מצלמות מההר', `${B('Soliko')} ו-${B('Kudebi')}`, 'צופים בהן בתוך האפליקציה'], end: 'באנדרואיד ובאייפון' },
  en: { dir: 'ltr', isNew: 'New', built: 'Being built, per MTA', approx: 'Approximate line',
    cover: ['Gudauri · 26/27', 'New this season', '2 new runs · 3 new lifts', 'Night lighting · 7.5 km of snowmaking', 'Lifts and lighting being built, per MTA', 'Season opens 20.12'],
    tatra: ['Tatra 3', 3, 'km', 'New blue run'], lifts: ['3 new lifts', '2 T-bars and a covered carpet'], night: ['Night lighting', 'On the New Goodaura slope'],
    snow: ['Snowmaking', 7.5, 'km new', 'On Soliko and Kikilo'], kobi: ['Kobi 3', 3, 'km', 'New blue run on the Kobi side'],
    cams: ['Mountain cameras', 'Soliko and Kudebi', 'Watch them inside the app'], end: 'On Android and iPhone' },
};
const cl = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), eo = k => 1 - Math.pow(1 - cl(k), 3);
F.overlay = function (root, lang) {
  const T = TX[lang] || TX.he, beats = Object.fromEntries(F.BEATS.map(b => [b[0], b])), groups = [], nums = [];
  root.dir = T.dir; root.innerHTML = '<div class="dim"></div><div class="scrim"></div>';
  const dim = root.firstChild, scrim = root.children[1];
  const group = (name, cls) => { const g = document.createElement('div'); g.className = 'g ' + (cls || ''); root.appendChild(g); const G = { name, el: g, lines: [], t0: beats[name][1], t1: beats[name][2] }; groups.push(G); return G; };
  const line = (G, y, cls, html) => { const d = document.createElement('div'); d.className = 'ln ' + cls; d.style.top = y + 'px'; d.innerHTML = cls ? `<span>${html}</span>` : html; G.el.appendChild(d); G.lines.push(d); return d; };
  const chip = `<span class="chip">${STAR}${T.isNew}</span>`, pill = s => `<span class="pill">${s}</span>`;
  // a number in fixed cells: the width of the widest digit, so counting never shifts anything
  const mc = document.createElement('canvas').getContext('2d'); mc.font = '300 168px H'; const dw = Math.ceil(Math.max(...'0123456789'.split('').map(c => mc.measureText(c).width))), pw = Math.ceil(mc.measureText('.').width) + 4;
  const number = (G, d, val) => { const s = val.toFixed(1), sp = document.createElement('span'); sp.className = 'num'; sp.innerHTML = s.split('').map(c => `<i style="width:${c === '.' ? pw : dw}px">${c}</i>`).join(''); d.prepend(sp); nums.push({ G, val, cells: [...sp.children] }); };
  let G = group('cover', 'cov'); line(G, 222, 'top', T.cover[0]); line(G, 286, 'ttl', T.cover[1]); line(G, 486, 'sub', T.cover[2]); line(G, 556, 'sub', T.cover[3]); line(G, 640, 'note', T.cover[4]); line(G, 716, '', pill(T.cover[5]));
  const run = (name) => { const X = T[name]; G = group(name); line(G, 222, '', chip); line(G, 306, 'ttl', X[0]); number(G, line(G, 452, '', `<span class="unit">${X[2]}</span>`), X[1]); line(G, 640, 'sub', X[3]); line(G, 722, '', pill(`<span class="hollow"></span>${T.approx}`)); };
  run('tatra');
  G = group('lifts'); line(G, 222, '', chip); line(G, 316, 'ttl', T.lifts[0]); line(G, 478, 'sub', T.lifts[1]); line(G, 568, '', pill(T.built));
  G = group('night'); line(G, 222, '', chip); line(G, 316, 'ttl', T.night[0]); line(G, 478, 'sub', T.night[1]); line(G, 568, '', pill(T.built));
  { const X = T.snow; G = group('snow'); line(G, 222, '', chip); line(G, 306, 'ttl', X[0]); number(G, line(G, 452, '', `<span class="unit">${X[2]}</span>`), X[1]); line(G, 640, 'sub', X[3]); }
  run('kobi');
  G = group('cams'); line(G, 236, 'ttl', T.cams[0]); line(G, 400, 'sub', T.cams[1]); line(G, 476, 'sub', T.cams[2]);
  const tiles = [['soliko', 'Soliko', 70, 660], ['kudebi', 'Kudebi', 558, 760]].map(([id, nm, x, y]) => { const d = document.createElement('div'); d.className = 'tile'; d.style.left = x + 'px'; d.style.top = y + 'px'; d.innerHTML = `<img src="out/flight/tile-${id}.jpg" alt=""><div class="pl"></div><div class="nm">${nm}</div>`; G.el.appendChild(d); return d; });
  G = group('end'); const icon = document.createElement('img'); icon.className = 'icon'; icon.src = '../../app/ios/Gudi/Assets.xcassets/AppIcon.appiconset/icon-1024.png'; G.el.appendChild(icon); line(G, 850, 'name', 'Gudi'); line(G, 1100, 'sub', T.end);
  // fit every title to one line
  root.querySelectorAll('.ttl').forEach(d => { let fs = parseFloat(getComputedStyle(d).fontSize); const w = () => { const r = document.createRange(); r.selectNodeContents(d); return r.getBoundingClientRect().width; }; while (w() > 940 && fs > 60) { fs -= 4; d.style.fontSize = fs + 'px'; } });
  const DIM = { cams: .34, end: .46 }, SCR = { cover: .66, tatra: .9, lifts: .9, night: .55, snow: .7, kobi: .9, cams: .5, end: 0 };
  const seek = t => {
    let dimA = 0, scrA = 0;
    for (const G of groups) {
      const on = t >= G.t0 - 1e-6 && t < G.t1 - 1e-6; G.el.style.display = on ? 'block' : 'none'; if (!on) continue;
      const first = G.name === 'cover', last = G.name === 'end', out = last ? 1 : cl((G.t1 - t) / .22), inn = first ? 1 : cl((t - G.t0) / .3);
      dimA = (DIM[G.name] || 0) * inn * out; scrA = SCR[G.name] * (first ? 1 : cl((t - G.t0) / .25)) * out;
      G.lines.forEach((d, i) => { const k = first ? 1 : cl((t - G.t0 - .1 - i * .07) / .4), e = eo(k); d.style.opacity = (e * out).toFixed(4); d.style.transform = k < 1 ? `translateY(${((1 - e) * 26).toFixed(2)}px)` : 'none'; });
      if (G.name === 'cams') tiles.forEach((d, i) => { const k = cl((t - G.t0 - .45 - i * .18) / .5), e = eo(k); d.style.opacity = (e * out).toFixed(4); d.style.transform = k < 1 ? `translateY(${((1 - e) * 60).toFixed(2)}px)` : 'none'; d.firstChild.style.transform = `scale(${(1.1 - .1 * cl((t - G.t0) / (G.t1 - G.t0))).toFixed(4)})`; });
      if (last) { const k = cl((t - G.t0 - .05) / .5), e = eo(k); icon.style.opacity = e.toFixed(4); icon.style.transform = k < 1 ? `scale(${(.86 + .14 * e).toFixed(4)})` : 'none'; }
    }
    for (const n of nums) { if (t < n.G.t0 || t >= n.G.t1) continue; const v = n.val * eo((t - n.G.t0 - .3) / 1.1), s = v.toFixed(1); n.cells.forEach((c, i) => { if (c.textContent !== s[i]) c.textContent = s[i]; }); }
    dim.style.opacity = dimA.toFixed(4); scrim.style.opacity = scrA.toFixed(4);
  };
  return { seek };
};
})();
