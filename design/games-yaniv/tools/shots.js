#!/usr/bin/env node
/* One still per scene of tools/scenes.js, from the built prototype. node tools/shots.js <out dir> [name ...] */
const path = require('path'), fs = require('fs'); const { open } = require('./play.js'); const SC = require('./scenes.js');
(async () => {
  const out = process.argv[2], names = (process.argv.length > 3 ? process.argv.slice(3) : Object.keys(SC)).filter(n => n !== '__lobby'); fs.mkdirSync(out, { recursive: true });
  if (names.indexOf('specimen') >= 0) {                      // the whole deck and the stamps on the cloth, one wide picture for the language board
    const { b, p } = await open(2, 'try{localStorage.clear()}catch(e){}', { width: 1180, height: 640 });
    await p.evaluate(() => {
      const Y = window.Yaniv, F = window.__yv.face, card = (c, back) => { const f = F(c); return '<div class="cd' + (back ? ' down' : '') + '" style="position:relative;margin:0;--k:' + f.k + '"><div class="in"><div class="f front ' + f.cls + '">' + f.h + '</div><div class="f back"></div></div></div>'; };
      let h = '<div style="position:fixed;inset:0;z-index:999;overflow:hidden"><div id="cloth"></div><div id="shade" style="background:radial-gradient(ellipse 700px 420px at 50% 50%,rgba(255,196,122,.2),rgba(5,8,24,.45))"></div><div style="position:absolute;left:40px;top:44px;display:grid;grid-template-columns:repeat(13,68px);gap:10px 9px">';
      'SHDC'.split('').forEach(s => 'A23456789TJQK'.split('').forEach(r => { h += card(r + s); }));
      h += '</div><div style="position:absolute;left:1052px;top:44px;display:grid;grid-template-columns:68px;gap:10px">' + card('X1') + card('X2') + card('AS', true) + '</div>';
      h += '<div style="position:absolute;left:40px;right:40px;top:488px;display:flex;gap:30px;align-items:center;direction:rtl"><div class="stamp fill" style="transform:rotate(-3deg)"><span>יניב</span></div><div class="stamp rough" style="height:84px;font-size:62px;border-width:5px;border-radius:17px;padding:0 32px 5px;transform:rotate(-5deg);background:rgba(13,22,66,.86)"><span>יניב</span></div><div class="stamp a rough" style="height:98px;font-size:74px;border-width:6px;border-radius:19px;padding:0 34px 6px;transform:rotate(6deg)"><span>אסף!</span></div><div class="stamp fill" style="transform:rotate(4deg)"><span>הדבק!</span></div><div class="stamp fill rough" style="height:84px;font-size:56px;border-radius:17px;padding:0 28px 5px;transform:rotate(-4deg)"><span>ניצחת</span></div></div></div>';
      document.body.insertAdjacentHTML('beforeend', h);
    });
    await p.waitForTimeout(700); await p.screenshot({ path: path.join(out, 'specimen.png') }); console.log('specimen ok'); await b.close();
  }
  for (const n of names.filter(x => x !== 'specimen')) {
    const s = SC[n], { b, p, errs } = await open(2, `try{localStorage.clear()}catch(e){};window.__yvStop=${JSON.stringify(s.stop || null)};`);
    await p.evaluate(l => { window.__yv.pref.sound = false; window.__lobby = l; }, SC.__lobby || ''); if (s.pre) await p.evaluate(s.pre);
    if (s.scene) await p.evaluate(o => window.__yv.scene(o), s.scene);
    await p.waitForTimeout(250); if (s.run) await s.run(p); await p.waitForTimeout(s.wait || 450);
    await p.screenshot({ path: path.join(out, n + '.png') }); console.log(n, errs.length ? 'ERRORS ' + errs.join(' | ') : 'ok'); await b.close();
  }
})();
