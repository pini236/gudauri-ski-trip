#!/usr/bin/env node
/* A proof sheet of the card-room deck, to look at it as a printer would: every face and the back at 4 x on one page, drawn by the page's own
   generator (CSS variables for the inks), and any single card larger.
     node design/games-yaniv/casino/tools/sheet.js <out.png> [--only KS,QH,back] [--zoom 4] [--src <folder with deck-club.js>] [--bg felt|grey|white] [--four] [--files]
   --files draws the stand-alone SVG files instead (plain colours), to check the export. Needs Playwright with Chromium. */
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path');
const A = process.argv.slice(2), out = A[0] || 'sheet.png'; function opt(n, d) { const i = A.indexOf('--' + n); return i < 0 ? d : (A[i + 1] === undefined || A[i + 1].startsWith('--') ? true : A[i + 1]); }
const src = opt('src', path.join(__dirname, '..', '..', 'prototype-casino', 'src')), zoom = +opt('zoom', 4), only = opt('only', ''), bg = { felt: '#0F4A38', grey: '#5b5f63', white: '#ffffff' }[opt('bg', 'felt')];
const js = fs.readFileSync(path.join(src, 'glyphs-club.js'), 'utf8') + '\n' + fs.readFileSync(path.join(src, 'deck-club.js'), 'utf8');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME || '/opt/pw-browsers/chromium' }); const p = await b.newPage({ viewport: { width: 1200, height: 800 }, deviceScaleFactor: 1 });
  const errs = []; p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); }); p.on('pageerror', e => errs.push('PAGE ' + e.message));
  await p.setContent('<!doctype html><meta charset="utf-8"><style>body{margin:0;background:' + bg + '}#g{display:grid;gap:' + (3 * zoom) + 'px;padding:' + (4 * zoom) + 'px;width:max-content}.c{position:relative;width:' + (68 * zoom) + 'px;height:' + (100 * zoom) + 'px;border-radius:' + (4 * zoom) + 'px;background:#FBF8EF;box-shadow:0 ' + zoom * .5 + 'px ' + zoom * 1.2 + 'px rgba(0,0,0,.45);overflow:hidden;--paper:#FBF8EF;--gi:#A97F2B;--gi2:#D2AE57}.c svg,.c img{position:absolute;inset:0;width:100%;height:100%;display:block}</style><div id="g"></div>');
  await p.addScriptTag({ content: js });
  const n = await p.evaluate(({ only, four, files }) => {
    const K = { S: '#16120F', H: '#B5121B', D: four ? '#1D4FB8' : '#B5121B', C: four ? '#0E7A45' : '#16120F', X1: '#B5121B', X2: '#16120F' };
    let codes = []; 'SHDC'.split('').forEach(s => 'A23456789TJQK'.split('').forEach(r => codes.push(r + s))); codes.push('X1', 'X2', 'back');
    if (only) codes = only.split(',');
    const g = document.getElementById('g'); g.style.gridTemplateColumns = 'repeat(' + Math.min(codes.length, 13) + ',max-content)';
    codes.forEach(c => { const d = document.createElement('div'); d.className = 'c'; d.style.setProperty('--k', c.charAt(0) === 'X' ? K[c] : K[c.charAt(1)]);
      if (files || c === 'back') { const im = new Image(); im.src = 'data:image/svg+xml,' + encodeURIComponent(c === 'back' && !files ? ClubDeck.back() : ClubDeck.file(c, four)); d.appendChild(im); } else d.innerHTML = ClubDeck.face(c);
      g.appendChild(d); });
    return codes.length;
  }, { only, four: !!opt('four', false), files: !!opt('files', false) });
  await p.waitForTimeout(400);
  const el = await p.$('#g'); await el.screenshot({ path: out }); console.log(out, n, 'cards', errs.length ? 'ERRORS ' + errs.join(' | ') : 'ok'); await b.close();
})();
