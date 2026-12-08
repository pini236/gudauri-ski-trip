/* Sound and haptics of the Yaniv prototype. Everything is synthesised in the browser: it proves timing, size and meaning,
   not material (see SOUND-HAPTICS-PRINCIPLES.md, section 12). Key: D major pentatonic. */
var AU = (function () {
  'use strict';
  var ctx = null, master, small, noise, on = true, hap = true, last = {};
  var N = { D3: 146.83, A3: 220, D4: 293.66, Fs4: 369.99, A4: 440, B4: 493.88, D5: 587.33, E5: 659.25, Fs5: 739.99, A5: 880, B5: 987.77, D6: 1174.66 };
  function ac() {
    if (ctx) { if (ctx.state === 'suspended') ctx.resume(); return ctx; }
    try { ctx = new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { return null; }
    var comp = ctx.createDynamicsCompressor(); comp.threshold.value = -14; comp.ratio.value = 4; comp.connect(ctx.destination);
    master = ctx.createGain(); master.gain.value = 0.9; master.connect(comp);
    small = ctx.createGain(); small.gain.value = 1; small.connect(master);                 // touch and move sounds: ducked under a moment
    var n = ctx.sampleRate, b = ctx.createBuffer(1, n, n), d = b.getChannelData(0); for (var i = 0; i < n; i++) d[i] = Math.random() * 2 - 1; noise = b;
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
    /* the score displays of the test copy: one tick family per material (wood, flap, snow, pencil) */
    tickUp: function (k) { tn(0, 560 + Math.min(k || 0, 24) * 16, 0.03, { type: 'triangle', g: 0.085 }); nz(0, 0.012, { f: 2300, q: 1.6, g: 0.05 }); },
    tickDn: function (k) { tn(0, Math.max(300, 920 - (k || 0) * 36), 0.03, { type: 'triangle', g: 0.08 }); nz(0, 0.012, { f: 2000, q: 1.6, g: 0.045 }); },
    flap: function () { var v = vary(); nz(0, 0.016, { type: 'highpass', f: 2100 * v, g: 0.13 }); tn(0, 240 * v, 0.03, { f2: 130, g: 0.12 }); },
    flapEnd: function () { nz(0, 0.022, { type: 'highpass', f: 1700, g: 0.2 }); tn(0, 190, 0.07, { f2: 90, g: 0.3 }); nz(0.055, 0.016, { type: 'highpass', f: 2400, g: 0.1 }); },
    snowStep: function (k) { nz(0, 0.05, { type: 'lowpass', f: 700 + Math.min(k || 0, 20) * 22, q: 0.6, g: 0.17, at: 0.008 }); nz(0, 0.03, { f: 3800, q: 0.9, g: 0.03 }); },
    snowPat: function () { tn(0, 120, 0.12, { f2: 60, g: 0.34 }); nz(0, 0.09, { type: 'lowpass', f: 520, g: 0.26, at: 0.01 }); },
    avalanche: function () { nz(0, 0.75, { type: 'lowpass', f: 1500, f2: 180, q: 0.5, g: 0.34, at: 0.06, moment: true }); nz(0.05, 0.5, { f: 3200, f2: 900, q: 0.6, g: 0.07, at: 0.1, moment: true }); tn(0.1, 90, 0.5, { f2: 45, g: 0.22, moment: true }); },
    scratch: function (dur) { dur = dur || 0.15; var n = Math.max(2, Math.round(dur / 0.045)); for (var i = 0; i < n; i++) nz(i * dur / n, 0.04, { f: 3400 * vary() + (i % 2) * 700, q: 1.1, g: 0.075, at: 0.008 }); },
    penTap: function () { tn(0, 820, 0.022, { f2: 420, g: 0.1 }); nz(0, 0.012, { f: 2600, q: 1.4, g: 0.06 }); },
    sortS: function () { nz(0, 0.3, { f: 900, f2: 1700, q: 0.8, g: 0.09, at: 0.1 }); },
    /* the number wheels: a paper drum on a detent. One click per point, a lower knock when the next wheel moves, a heavy knock for each ten of a penalty */
    drumTick: function (k) { var v = vary(); nz(0, 0.012, { type: 'highpass', f: 3000 * v, g: 0.11 }); tn(0, (700 + Math.min(k || 0, 30) * 7) * v, 0.022, { type: 'triangle', f2: 480, g: 0.1 }); },
    drumTok: function () { var v = vary(); nz(0, 0.016, { f: 1500 * v, q: 1.1, g: 0.14 }); tn(0, 330 * v, 0.05, { f2: 190, g: 0.24 }); },
    drumDn: function (k) { nz(0, 0.014, { f: Math.max(900, 2600 - (k || 0) * 45), q: 1.4, g: 0.1 }); tn(0, Math.max(260, 640 - (k || 0) * 11), 0.024, { type: 'triangle', f2: 240, g: 0.085 }); },
    drumStop: function () { tn(0, 215, 0.09, { f2: 96, g: 0.36 }); nz(0, 0.024, { type: 'highpass', f: 1500, g: 0.2 }); nz(0.07, 0.014, { type: 'highpass', f: 2600, g: 0.08 }); },
    drumTen: function (k) { duck(0.25); tn(0, 150, 0.16, { f2: 58, g: 0.7 + Math.min(k || 0, 3) * 0.08, moment: true }); nz(0, 0.05, { type: 'lowpass', f: 1100, g: 0.4, moment: true }); nz(0, 0.02, { f: 2800, q: 1.5, g: 0.16, moment: true }); },
    drumLock: function () { tn(0, 180, 0.12, { f2: 70, g: 0.4 }); nz(0, 0.03, { f: 900, q: 0.9, g: 0.25 }); nz(0.09, 0.02, { f: 2200, q: 1.5, g: 0.12 }); },
    lose: function () { note(0, N.A4, 0.5, 0.14, true); note(0.16, N.Fs4, 0.5, 0.14, true); note(0.32, N.D4, 0.9, 0.16, true); }
  };
  var H = { tick: [8], thump: [18], double: [16, 74, 16], slam: [70, 36, 170], rise: [9, 95, 14, 95, 24], soft: [12] };
  return {
    notes: N,
    play: function (name, a, b) { if (!on || !S[name]) return; var t = performance.now(); if (name !== 'flip' && last[name] && t - last[name] < 18) return; last[name] = t; try { S[name](a, b); } catch (e) {} },
    vib: function (name) { if (!hap) return; try { if (navigator.vibrate) navigator.vibrate(H[name] || H.tick); } catch (e) {} },
    setSound: function (v) { on = v; if (v) ac(); }, setHaptic: function (v) { hap = v; },
    unlock: function () { if (on) ac(); }, names: Object.keys(S), haptics: H
  };
})();
