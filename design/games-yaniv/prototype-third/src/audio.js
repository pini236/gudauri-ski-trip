/* Sound and haptics of the Yaniv prototype. Everything is synthesised in the browser: it proves timing, size and meaning,
   not material (see SOUND-HAPTICS-PRINCIPLES.md, section 12). Key: D major pentatonic.
   Midnight (setStyle('night'), design/games-yaniv/third/SOUND.md): the card sounds are real recordings (CC0, design/games-yaniv/audio/,
   made by the card-room session), brightened for bare wood instead of felt, with a wood knock under each card laid; the call is
   struck glass; Assaf is a thump, a low fall and the fire crackling. A recording that cannot be decoded falls back to the synthesis. */
var AU = (function () {
  'use strict';
  var ctx = null, master, small, noise, on = true, hap = true, last = {}, style = 'cloth', BUF = {}, decoding = false;
  var N = { D3: 146.83, A3: 220, D4: 293.66, Fs4: 369.99, A4: 440, B4: 493.88, D5: 587.33, E5: 659.25, Fs5: 739.99, A5: 880, B5: 987.77, D6: 1174.66 };
  function ac() {
    if (ctx) { if (ctx.state === 'suspended') ctx.resume(); return ctx; }
    try { ctx = new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { return null; }
    var comp = ctx.createDynamicsCompressor(); comp.threshold.value = -14; comp.ratio.value = 4; comp.connect(ctx.destination);
    master = ctx.createGain(); master.gain.value = 0.9; master.connect(comp);
    small = ctx.createGain(); small.gain.value = 1; small.connect(master);                 // touch and move sounds: ducked under a moment
    var n = ctx.sampleRate, b = ctx.createBuffer(1, n, n), d = b.getChannelData(0); for (var i = 0; i < n; i++) d[i] = Math.random() * 2 - 1; noise = b;
    if (style === 'night') decodeAll();
    return ctx;
  }
  function vary() { return 1 + (Math.random() * 0.06 - 0.03); }
  /* a burst of filtered noise: paper, wood skin, air */
  function nz(t, dur, o) {
    var a = ac(); if (!a || !on) return; o = o || {};
    var s = a.createBufferSource(), f = a.createBiquadFilter(), g = a.createGain(), T = a.currentTime + t;
    s.buffer = noise; s.loop = true; f.type = o.type || 'bandpass'; f.frequency.setValueAtTime(o.f || 2000, T); if (o.f2) f.frequency.exponentialRampToValueAtTime(o.f2, T + dur);
    f.Q.value = o.q || 0.8; g.gain.setValueAtTime(0.0001, T); g.gain.linearRampToValueAtTime(o.g || 0.1, T + (o.at || 0.004)); g.gain.exponentialRampToValueAtTime(0.0001, T + dur);
    s.connect(f); f.connect(g); g.connect(o.moment ? master : small); s.start(T, Math.random() * 0.5); s.stop(T + dur + 0.03);
  }
  /* a tone with a pitch glide: thumps, the drum, the fall */
  function tn(t, f, dur, o) {
    var a = ac(); if (!a || !on) return; o = o || {};
    var s = a.createOscillator(), g = a.createGain(), T = a.currentTime + t, dst = o.moment ? master : small;
    s.type = o.type || 'sine'; s.frequency.setValueAtTime(f, T); if (o.f2) s.frequency.exponentialRampToValueAtTime(o.f2, T + (o.gl || dur));
    g.gain.setValueAtTime(0.0001, T); g.gain.linearRampToValueAtTime(o.g || 0.2, T + (o.at || 0.004)); g.gain.exponentialRampToValueAtTime(0.0001, T + dur);
    if (o.lp) { var l = a.createBiquadFilter(); l.type = 'lowpass'; l.frequency.setValueAtTime(o.lp, T); if (o.lp2) l.frequency.exponentialRampToValueAtTime(o.lp2, T + dur); s.connect(l); l.connect(g); } else s.connect(g);
    g.connect(dst); s.start(T); s.stop(T + dur + 0.03);
  }
  /* a struck note: a fundamental, a quick octave and a quicker bright partial */
  function note(t, f, dur, g, moment) {
    tn(t, f, dur, { g: g, moment: moment }); tn(t, f * 2, dur * 0.45, { g: g * 0.32, moment: moment }); tn(t, f * 3.01, dur * 0.2, { type: 'triangle', g: g * 0.12, moment: moment });
  }
  /* the recordings: decoded once, the first time the cabin is heard */
  function decodeAll() {
    if (decoding || !ctx || !window.NIGHT_SOUNDS) return; decoding = true;
    Object.keys(window.NIGHT_SOUNDS).forEach(function (k) {
      try {
        var bin = atob(window.NIGHT_SOUNDS[k]), u = new Uint8Array(bin.length); for (var i = 0; i < bin.length; i++) u[i] = bin.charCodeAt(i);
        var pr = ctx.decodeAudioData(u.buffer, function (b) { BUF[k] = b; }, function () {}); if (pr && pr.catch) pr.catch(function () {});
      } catch (e) {}
    });
  }
  function pickOf(base, n) { return base + '-' + (1 + Math.floor(Math.random() * n)); }
  /* play a recording: o.g gain, o.rate, o.hs a high shelf in dB at 4.5 kHz (felt to wood), o.lp a low pass; false if it is not ready */
  function smp(name, t, o) {
    var a = ac(); if (!a || !on) return true; o = o || {}; var b = BUF[name]; if (!b) return false;
    var s = a.createBufferSource(), g = a.createGain(), T = a.currentTime + (t || 0), node = s;
    s.buffer = b; s.playbackRate.value = (o.rate || 1) * (o.vary === false ? 1 : vary());
    if (o.hs) { var h = a.createBiquadFilter(); h.type = 'highshelf'; h.frequency.value = 4500; h.gain.value = o.hs; node.connect(h); node = h; }
    if (o.lp) { var l = a.createBiquadFilter(); l.type = 'lowpass'; l.frequency.value = o.lp; node.connect(l); node = l; }
    g.gain.value = o.g === undefined ? 0.8 : o.g; node.connect(g); g.connect(o.moment ? master : small); s.start(T); return true;
  }
  /* struck glass: partials of a small bell, the upper ones gone first */
  function glass(t, f, dur, g, moment) {
    [[1, 1, 1], [2.76, 0.42, 0.55], [5.4, 0.2, 0.3], [8.93, 0.08, 0.16]].forEach(function (p) { tn(t, f * p[0], dur * p[2], { g: g * p[1], moment: moment, at: 0.002 }); });
  }
  function crackle(t, dur, g) { for (var i = 0; i < 30; i++) { var u = Math.pow(Math.random(), 1.6), k = 1 - u; nz(t + u * dur, 0.006 + Math.random() * 0.016, { f: 1400 + Math.random() * 3200, q: 2.2, g: g * k * (0.35 + Math.random() * 0.65), moment: true }); } }
  function duck(sec) { var a = ac(); if (!a) return; var T = a.currentTime; small.gain.cancelScheduledValues(T); small.gain.setTargetAtTime(0.25, T, 0.02); small.gain.setTargetAtTime(1, T + sec, 0.15); }
  var S = {
    pick: function () { var v = vary(); nz(0, 0.03, { type: 'highpass', f: 3200 * v, g: 0.1 }); tn(0, 1500 * v, 0.025, { f2: 1000, g: 0.03 }); },
    join: function () { note(0, N.A5, 0.16, 0.07); nz(0, 0.03, { type: 'highpass', f: 3200, g: 0.07 }); },
    drop: function () { nz(0, 0.04, { f: 1500 * vary(), q: 1, g: 0.07 }); },
    slide: function (i) { nz(0, 0.11, { f: 2300 * vary() * (1 + (i || 0) * 0.012), q: 0.7, g: 0.085, at: 0.03 }); },
    deal: function (i) { nz(0, 0.07, { f: 2000 * (1 + (i || 0) * 0.014), q: 0.9, g: 0.08, at: 0.012 }); },
    riffle: function () { for (var i = 0; i < 14; i++) nz(i * 0.022, 0.03, { type: 'highpass', f: 2400 + i * 90, g: 0.05 }); },
    flip: function (sum) { var f = 520 + Math.min(sum || 0, 50) * 16; tn(0, f * 1.9, 0.04, { f2: f, g: 0.16 }); nz(0, 0.02, { f: 2600, q: 1.2, g: 0.1 }); },
    put: function (n) { var v = vary(); tn(0, 150 * v, 0.1, { f2: 68, g: 0.42 }); nz(0, 0.05, { type: 'lowpass', f: 950, g: 0.22 }); if (n > 1) nz(0.012, 0.05, { f: 2400, q: 0.8, g: 0.07 }); },
    take: function () { nz(0, 0.1, { f: 2600 * vary(), q: 0.7, g: 0.08, at: 0.03 }); nz(0.09, 0.03, { f: 1400, q: 1, g: 0.06 }); },
    slapIn: function () { note(0, N.E5, 0.14, 0.09); note(0.07, N.A5, 0.2, 0.09); },
    slap: function () { duck(0.3); nz(0, 0.055, { type: 'highpass', f: 380, g: 0.8, moment: true }); tn(0, 125, 0.16, { f2: 48, g: 0.85, moment: true }); nz(0, 0.025, { f: 3200, q: 2, g: 0.35, moment: true }); },
    tick: function (strong) { tn(0, N.A4, 0.035, { type: 'triangle', g: strong ? 0.2 : 0.11 }); nz(0, 0.012, { f: 2200, q: 1.5, g: strong ? 0.1 : 0.05 }); },
    whoosh: function () { nz(0, 0.3, { f: 380, f2: 2600, q: 0.9, g: 0.12, at: 0.12, moment: true }); },
    sign: function () { tn(0, 330, 0.06, { f2: 170, g: 0.3, moment: true }); nz(0, 0.02, { f: 2000, q: 1.2, g: 0.16, moment: true }); },
    call: function () { duck(1.1); note(0, N.D5, 0.5, 0.2, true); note(0.11, N.Fs5, 0.5, 0.2, true); note(0.22, N.A5, 1.0, 0.24, true); nz(0.2, 0.5, { type: 'highpass', f: 6500, g: 0.025, moment: true }); },
    heart: function () { tn(0, 62, 0.16, { f2: 44, g: 0.5, moment: true }); tn(0.19, 58, 0.2, { f2: 40, g: 0.38, moment: true }); },
    assaf: function () {                                              // the drum, then the fall; a mid layer so a phone speaker carries it
      duck(1.6);
      tn(0, 128, 0.55, { f2: 40, gl: 0.3, g: 1.0, moment: true }); nz(0, 0.07, { f: 900, q: 0.7, g: 0.7, moment: true }); nz(0, 0.3, { type: 'lowpass', f: 300, g: 0.5, moment: true });
      tn(0.1, N.D3, 1.0, { type: 'sawtooth', f2: 55, gl: 0.9, g: 0.3, lp: 900, lp2: 140, moment: true });
      tn(0.1, N.D4, 0.9, { type: 'triangle', f2: 110, gl: 0.85, g: 0.16, moment: true });
    },
    stamp: function () { tn(0, 140, 0.2, { f2: 52, g: 0.7, moment: true }); nz(0, 0.04, { f: 1100, q: 0.8, g: 0.4, moment: true }); },
    clean: function () { duck(1.4); [N.D5, N.Fs5, N.A5, N.D6].forEach(function (f, i) { note(i * 0.07, f, 1.3 - i * 0.1, 0.17, true); }); nz(0, 0.9, { type: 'highpass', f: 7000, g: 0.03, at: 0.2, moment: true }); },
    cable: function (dur) {                                            // the token running along the route: wooden ticks that climb
      var n = Math.max(3, Math.round(dur / 0.065));
      for (var i = 0; i < n; i++) { var t = i * dur / n; tn(t, 560 + i * 16, 0.03, { type: 'triangle', g: 0.085 }); nz(t, 0.012, { f: 2300, q: 1.6, g: 0.05 }); }
    },
    clunk: function () { tn(0, 300 * vary(), 0.07, { f2: 150, g: 0.3 }); nz(0, 0.02, { f: 1800, q: 1.2, g: 0.14 }); },
    back: function () { note(0, N.D6, 0.5, 0.16, true); note(0.02, N.A5, 0.6, 0.12, true); tn(0.12, 900, 0.55, { f2: 420, g: 0.1, moment: true }); },
    dark: function () { tn(0, 196, 0.7, { f2: 82, gl: 0.6, g: 0.3, moment: true }); nz(0, 0.5, { type: 'lowpass', f: 260, g: 0.25, moment: true }); },
    win: function () { duck(2); [N.D4, N.A4, N.D5, N.Fs5, N.A5, N.D6].forEach(function (f, i) { note(i * 0.075, f, 1.8 - i * 0.1, 0.16, true); }); nz(0.3, 1.2, { type: 'highpass', f: 7000, g: 0.03, at: 0.3, moment: true }); },
    lose: function () { note(0, N.A4, 0.5, 0.14, true); note(0.16, N.Fs4, 0.5, 0.14, true); note(0.32, N.D4, 0.9, 0.16, true); }
  };
  /* Midnight: what differs from the cloth deck. A recording missing (not decoded yet, or a browser that cannot) falls back to S. */
  var S2 = {
    pick: function () { if (!smp(pickOf('card-tick', 2), 0, { g: 0.5, hs: 4 })) S.pick(); },
    drop: function () { if (!smp(pickOf('card-tick', 2), 0, { g: 0.3, hs: 2, rate: 0.9 })) S.drop(); },
    deal: function (i) { if (!smp(pickOf('card-deal', 5), 0, { g: 0.62, hs: 3 })) return S.deal(i); smp(pickOf('wood-tap', 3), 0.085, { g: 0.1, rate: 1.15 }); },
    slide: function () { if (!smp(pickOf('card-slide', 4), 0, { g: 0.55, hs: 3 })) S.slide(); },
    put: function (n) {
      if (!smp(pickOf('card-lay', 4), 0, { g: 0.85, hs: 5 })) return S.put(n);
      smp(pickOf('wood-tap', 3), 0.004, { g: 0.32, rate: 0.82, lp: 2400 });                 // the knock of the board under the card
      if (n > 1) smp(pickOf('card-lay', 4), 0.016, { g: 0.45, hs: 4 });
    },
    take: function () { if (!smp(pickOf('card-take', 2), 0, { g: 0.75, hs: 3 })) S.take(); },
    riffle: function () { if (!smp('deck-riffle', 0, { g: 0.75, hs: 2 })) return S.riffle(); var b = BUF['deck-riffle']; smp(pickOf('deck-square', 2), b ? b.duration * 0.92 : 0.6, { g: 0.55 }); },
    flip: function (sum) { var f = 520 + Math.min(sum || 0, 50) * 16; tn(0, f * 1.9, 0.04, { f2: f, g: 0.13 }); if (!smp(pickOf('card-tick', 2), 0, { g: 0.4, hs: 4 })) nz(0, 0.02, { f: 2600, q: 1.2, g: 0.1 }); },
    sign: function () { if (!smp(pickOf('card-lay', 4), 0, { g: 0.7, hs: 3, moment: true })) return S.sign(); smp(pickOf('wood-tap', 3), 0.003, { g: 0.3, rate: 0.9, moment: true }); glass(0.02, N.D6, 0.6, 0.035, true); },
    call: function () { duck(1.2); glass(0, N.D5, 1.5, 0.2, true); glass(0.11, N.Fs5, 1.5, 0.2, true); glass(0.22, N.A5, 2.2, 0.24, true); nz(0.2, 0.7, { type: 'highpass', f: 7000, g: 0.02, at: 0.2, moment: true }); },
    assaf: function () {                                                // the seal: a thump into the table, the low fall, the fire answering
      duck(1.8);
      if (!smp('pad-heavy', 0, { g: 1.0, rate: 0.78, moment: true })) { nz(0, 0.07, { f: 900, q: 0.7, g: 0.7, moment: true }); }
      tn(0, 118, 0.5, { f2: 42, gl: 0.28, g: 0.95, moment: true }); nz(0, 0.3, { type: 'lowpass', f: 280, g: 0.45, moment: true });
      tn(0.1, N.D3, 1.0, { type: 'sawtooth', f2: 55, gl: 0.9, g: 0.26, lp: 800, lp2: 130, moment: true });
      tn(0.1, N.D4, 0.9, { type: 'triangle', f2: 110, gl: 0.85, g: 0.14, moment: true });
      nz(0.12, 1.3, { type: 'lowpass', f: 700, g: 0.05, at: 0.15, moment: true }); crackle(0.14, 1.5, 0.26);
    },
    stamp: function () { if (!smp('pad-heavy', 0, { g: 0.6, rate: 1.05, moment: true })) S.stamp(); else crackle(0.05, 0.5, 0.12); },
    clunk: function () { if (!smp(pickOf('wood-tap', 3), 0, { g: 0.42 })) S.clunk(); },
    clean: function () { duck(1.5); [N.D5, N.Fs5, N.A5, N.D6].forEach(function (f, i) { glass(i * 0.07, f, 1.6 - i * 0.12, 0.15, true); }); nz(0, 0.9, { type: 'highpass', f: 7000, g: 0.025, at: 0.2, moment: true }); },
    back: function () { glass(0, N.D6, 0.8, 0.14, true); glass(0.03, N.A5, 0.9, 0.1, true); tn(0.12, 900, 0.55, { f2: 420, g: 0.08, moment: true }); },
    win: function () { duck(2); [N.D4, N.A4, N.D5, N.Fs5, N.A5, N.D6].forEach(function (f, i) { glass(i * 0.075, f, 2.0 - i * 0.12, 0.14, true); }); nz(0.3, 1.2, { type: 'highpass', f: 7000, g: 0.025, at: 0.3, moment: true }); }
  };
  var H = { tick: [8], thump: [18], double: [16, 74, 16], slam: [70, 36, 170], rise: [9, 95, 14, 95, 24], soft: [12] };
  return {
    notes: N,
    play: function (name, a, b) { var fn = (style === 'night' && S2[name]) || S[name]; if (!on || !fn) return; var t = performance.now(); if (name !== 'flip' && last[name] && t - last[name] < 18) return; last[name] = t; try { fn(a, b); } catch (e) {} },
    setStyle: function (v) { style = v; if (v === 'night' && ctx) decodeAll(); }, ready: function () { return Object.keys(BUF).length; },
    vib: function (name) { if (!hap) return; try { if (navigator.vibrate) navigator.vibrate(H[name] || H.tick); } catch (e) {} },
    setSound: function (v) { on = v; if (v) ac(); }, setHaptic: function (v) { hap = v; },
    unlock: function () { if (on) ac(); }, names: Object.keys(S), haptics: H
  };
})();
