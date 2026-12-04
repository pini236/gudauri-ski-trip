/* Sound and haptics of the Yaniv prototype. The cloth style is synthesised in the browser: it proves timing, size and meaning,
   not material (see SOUND-HAPTICS-PRINCIPLES.md, section 12). The card room plays real recordings (design/games-yaniv/audio/,
   SOURCES.md there) for everything a hand does to cards, wood, brass and cloth; only its musical notes stay synthesised
   (casino/SOUND.md). Key: D major pentatonic. */
var AU = (function () {
  'use strict';
  var ctx = null, master, small, noise, on = true, hap = true, last = {}, style = 'cloth';
  /* the recordings: the build puts every file named here into SD as a data URI (casino/tools/build_proto.py) */
  var FILES = /*SAMPLES*/['card-tick-1.ogg', 'card-tick-2.ogg', 'card-deal-1.ogg', 'card-deal-2.ogg', 'card-deal-3.ogg', 'card-deal-4.ogg', 'card-deal-5.ogg', 'card-slide-1.ogg', 'card-slide-2.ogg', 'card-slide-3.ogg', 'card-slide-4.ogg', 'card-lay-1.ogg', 'card-lay-2.ogg', 'card-lay-3.ogg', 'card-lay-4.ogg', 'card-take-1.ogg', 'card-take-2.ogg', 'deck-riffle.ogg', 'hand-fan.ogg', 'deck-square-1.ogg', 'deck-square-2.ogg', 'wood-tap-1.ogg', 'wood-tap-2.ogg', 'wood-tap-3.ogg', 'brass-1.ogg', 'brass-2.ogg', 'pad-soft-1.ogg', 'pad-soft-2.ogg', 'pad-heavy.ogg', 'sleeve-1.ogg', 'sleeve-2.ogg'];
  var SD = /*SAMPLE_DATA*/{};
  var BUF = {}, LV = {}, ready = 0, decoding = false, lastTake = {};
  /* groups of takes: one is picked at random, never the same twice running */
  var GR = { tick: ['card-tick-1', 'card-tick-2'], deal: ['card-deal-1', 'card-deal-2', 'card-deal-3', 'card-deal-4', 'card-deal-5'],
    slide: ['card-slide-1', 'card-slide-2', 'card-slide-3', 'card-slide-4'], lay: ['card-lay-1', 'card-lay-2', 'card-lay-3', 'card-lay-4'],
    take: ['card-take-1', 'card-take-2'], riffle: ['deck-riffle'], fan: ['hand-fan'], square: ['deck-square-1'], cut: ['deck-square-2'],
    wood: ['wood-tap-1', 'wood-tap-2', 'wood-tap-3'], brass: ['brass-1', 'brass-2'], pad: ['pad-soft-1', 'pad-soft-2'], heavy: ['pad-heavy'],
    sleeve: ['sleeve-1', 'sleeve-2'] };
  var N = { D3: 146.83, A3: 220, D4: 293.66, Fs4: 369.99, A4: 440, B4: 493.88, D5: 587.33, E5: 659.25, Fs5: 739.99, A5: 880, B5: 987.77, D6: 1174.66 };
  function ac() {
    if (ctx) { if (ctx.state === 'suspended') ctx.resume(); return ctx; }
    try { ctx = new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { return null; }
    var comp = ctx.createDynamicsCompressor(); comp.threshold.value = -14; comp.ratio.value = 4; comp.connect(ctx.destination);
    master = ctx.createGain(); master.gain.value = 0.9; master.connect(comp);
    small = ctx.createGain(); small.gain.value = 1; small.connect(master);                 // touch and move sounds: ducked under a moment
    var n = ctx.sampleRate, b = ctx.createBuffer(1, n, n), d = b.getChannelData(0); for (var i = 0; i < n; i++) d[i] = Math.random() * 2 - 1; noise = b;
    decode();
    return ctx;
  }
  /* decode once, on the first touch. Each take is levelled by its loudest 50 ms, so takes of one group sound equally near */
  function decode() {
    if (decoding || !ctx) return; decoding = true;
    Object.keys(SD).forEach(function (f) {
      var key = f.replace(/\.[a-z0-9]+$/, '');
      var urls = [].concat(SD[f]);                                    // the Ogg Opus file, then its MP3 copy for a browser that cannot decode Opus
      function bytes(url) { var bin = atob(url.split(',')[1]), u = new Uint8Array(bin.length); for (var i = 0; i < bin.length; i++) u[i] = bin.charCodeAt(i); return u.buffer; }
      function attempt(k) {
        if (k >= urls.length) return;
        var fail = function () { attempt(k + 1); };
        try { var pr = ctx.decodeAudioData(bytes(urls[k]), done, fail); if (pr && pr.catch) pr.catch(function () {}); } catch (e) { fail(); }
      }
      var done = function (buf) {
        var d = buf.getChannelData(0), w = Math.round(buf.sampleRate * 0.05), acc = 0, best = 0;
        for (var j = 0; j < d.length; j++) { acc += d[j] * d[j]; if (j >= w) acc -= d[j - w] * d[j - w]; if (acc > best) best = acc; }
        var db = 10 * Math.log10(best / w + 1e-12); LV[key] = Math.max(0.5, Math.min(3, Math.pow(10, (-17 - db) / 20)));
        if (!BUF[key]) ready++; BUF[key] = buf;
      };
      attempt(0);
    });
  }
  /* one recorded take: t seconds from now; g gain; rate (pitch and speed) with a little random spread; from: start offset in seconds;
     lp: a low-pass for a muffled take; moment: on the master bus, not ducked. Returns false when the take is not decoded yet */
  function smp(group, o) {
    var a = ac(); if (!a || !on) return true; o = o || {};
    var list = GR[group].filter(function (k) { return BUF[k]; }); if (!list.length) return false;
    if (list.length > 1) list = list.filter(function (k) { return k !== lastTake[group]; });
    var key = list[Math.floor(Math.random() * list.length)]; lastTake[group] = key;
    var src = a.createBufferSource(), g = a.createGain(), T = a.currentTime + (o.t || 0), node = src;
    src.buffer = BUF[key]; src.playbackRate.value = (o.rate || 1) * (1 + (Math.random() * 2 - 1) * (o.vr === undefined ? 0.035 : o.vr));
    if (o.lp) { var f = a.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = o.lp; src.connect(f); node = f; }
    g.gain.value = (o.g || 0.5) * LV[key]; node.connect(g); g.connect(o.moment ? master : small);
    var from = Math.max(0, Math.min(o.from || 0, src.buffer.duration - 0.05));
    if (o.len) { g.gain.setValueAtTime((o.g || 0.5) * LV[key], T + o.len - 0.03); g.gain.linearRampToValueAtTime(0.0001, T + o.len); src.start(T, from); src.stop(T + o.len + 0.01); }
    else src.start(T, from);
    return true;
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
    lose: function () { note(0, N.A4, 0.5, 0.14, true); note(0.16, N.Fs4, 0.5, 0.14, true); note(0.32, N.D4, 0.9, 0.16, true); }
  };
  /* The card room (design/games-yaniv/casino/SOUND.md): coated cards that click and snap, felt that hushes, a brass plate, a vibraphone for the notes.
     Only the events below change; every other event keeps the sound above. Synthesised stand-ins, as everything here. */
  function vb(t, f, dur, g, moment) { tn(t, f, dur, { g: g, moment: moment }); tn(t, f * 1.004, dur, { g: g * 0.5, moment: moment }); tn(t, f * 4, dur * 0.22, { g: g * 0.1, moment: moment }); }
  var S2 = {
    pick: function () { var v = vary(); nz(0, 0.018, { type: 'highpass', f: 5200 * v, g: 0.11 }); tn(0, 2300 * v, 0.014, { f2: 1500, g: 0.035 }); },
    join: function () { vb(0, N.A5, 0.3, 0.06); nz(0, 0.016, { type: 'highpass', f: 5200, g: 0.08 }); },
    drop: function () { nz(0, 0.03, { f: 2600 * vary(), q: 1.2, g: 0.07 }); },
    slide: function () { nz(0, 0.15, { type: 'lowpass', f: 1500 * vary(), g: 0.075, at: 0.04 }); },
    deal: function (i) { nz(0, 0.04, { type: 'highpass', f: 3800 * (1 + (i || 0) * 0.01), g: 0.09 }); nz(0.05, 0.07, { type: 'lowpass', f: 900, g: 0.05, at: 0.02 }); },
    cut: function () { tn(0, 220, 0.05, { f2: 120, g: 0.2 }); nz(0, 0.03, { f: 1800, q: 1, g: 0.08 }); },
    riffle: function (dur) { var n = Math.max(12, Math.round((dur || 0.35) / 0.0085)); for (var i = 0; i < n; i++) nz(i * (dur || 0.35) / n, 0.011, { type: 'highpass', f: 4200 + i * 28, g: 0.05 }); },
    square: function () { nz(0, 0.09, { type: 'highpass', f: 3000, f2: 6200, g: 0.065, at: 0.03 }); tn(0.1, 180, 0.06, { f2: 90, g: 0.3 }); nz(0.1, 0.02, { f: 2200, q: 1.2, g: 0.1 }); },
    flip: function (sum) { var f = 560 + Math.min(sum || 0, 50) * 16; tn(0, f * 2.2, 0.022, { f2: f, g: 0.15 }); nz(0, 0.012, { type: 'highpass', f: 5000, g: 0.12 }); },
    put: function (n) { var v = vary(); tn(0, 120 * v, 0.09, { f2: 60, g: 0.3 }); nz(0, 0.06, { type: 'lowpass', f: 700, g: 0.2 }); if (n > 1) nz(0.012, 0.03, { type: 'highpass', f: 4200, g: 0.06 }); },
    take: function () { nz(0, 0.07, { type: 'lowpass', f: 1600 * vary(), g: 0.06, at: 0.02 }); nz(0.17, 0.014, { type: 'highpass', f: 5200, g: 0.14 }); tn(0.17, 1900, 0.018, { f2: 1100, g: 0.05 }); },
    slap: function () { duck(0.3); nz(0, 0.06, { type: 'lowpass', f: 900, g: 0.8, moment: true }); tn(0, 110, 0.17, { f2: 44, g: 0.85, moment: true }); nz(0, 0.018, { type: 'highpass', f: 4800, g: 0.3, moment: true }); },
    whoosh: function () { nz(0, 0.4, { type: 'lowpass', f: 1500, f2: 480, g: 0.15, at: 0.03, moment: true }); },
    sign: function () { tn(0, 260, 0.09, { f2: 140, g: 0.3, moment: true }); tn(0, 1960, 0.22, { g: 0.045, moment: true }); nz(0, 0.02, { f: 2600, q: 1.4, g: 0.12, moment: true }); },
    call: function () { duck(1.2); vb(0, N.D5, 0.9, 0.16, true); vb(0.12, N.Fs5, 0.9, 0.16, true); vb(0.24, N.A5, 1.5, 0.2, true); nz(0.22, 0.7, { type: 'highpass', f: 7500, g: 0.028, at: 0.2, moment: true }); },
    assaf: function () {                                              // a heavy hand on the padded table, a bowed bass falling, the lamp's chain
      duck(1.7);
      tn(0, 110, 0.5, { f2: 38, gl: 0.28, g: 1.0, moment: true }); nz(0, 0.08, { type: 'lowpass', f: 520, g: 0.7, moment: true }); nz(0, 0.03, { f: 1600, q: 0.8, g: 0.3, moment: true });
      tn(0.08, 73.4, 1.1, { type: 'triangle', f2: 49, gl: 1.0, g: 0.5, lp: 620, moment: true }); tn(0.1, N.D4, 0.9, { type: 'triangle', f2: 110, gl: 0.85, g: 0.14, moment: true });
      for (var i = 0; i < 8; i++) { var t = 0.14 + i * 0.075 + Math.random() * 0.02; nz(t, 0.02, { type: 'highpass', f: 6500, g: 0.05 * (1 - i / 9), moment: true }); tn(t, 3100 + Math.random() * 700, 0.03, { g: 0.02 * (1 - i / 9), moment: true }); }
    },
    stamp: function () { tn(0, 120, 0.18, { f2: 50, g: 0.6, moment: true }); nz(0, 0.04, { type: 'lowpass', f: 600, g: 0.4, moment: true }); },
    clean: function () { duck(1.5); [N.D5, N.Fs5, N.A5, N.D6].forEach(function (f, i) { vb(i * 0.08, f, 1.6 - i * 0.1, 0.14, true); }); nz(0, 1.0, { type: 'highpass', f: 7500, g: 0.03, at: 0.25, moment: true }); },
    win: function () { duck(2); [N.D4, N.A4, N.D5, N.Fs5, N.A5, N.D6].forEach(function (f, i) { vb(i * 0.085, f, 2.0 - i * 0.1, 0.13, true); }); nz(0.3, 1.3, { type: 'highpass', f: 7500, g: 0.03, at: 0.3, moment: true }); },
    lose: function () { vb(0, N.A4, 0.7, 0.12, true); vb(0.18, N.Fs4, 0.7, 0.12, true); vb(0.36, N.D4, 1.2, 0.14, true); }
  };
  /* The card room, recorded (casino/SOUND.md has the table). Each returns false while its takes are still decoding, and S2 plays instead */
  var R2 = {
    pick: function () { return smp('tick', { g: 0.32, vr: 0.06 }); },
    drop: function () { return smp('tick', { g: 0.2, rate: 0.88 }); },
    join: function () { if (!BUF['card-tick-1']) return false; vb(0, N.A5, 0.3, 0.05); return smp('tick', { g: 0.28, rate: 1.08 }); },
    slide: function () { return smp('slide', { g: 0.36 }); },
    deal: function () { return smp('deal', { g: 0.3, vr: 0.05 }); },
    cut: function () { return smp('cut', { g: 0.42, lp: 6000 }); },
    riffle: function (dur) { var d = Math.max(0.25, dur || 0.35), L = BUF['deck-riffle'] ? BUF['deck-riffle'].duration : 1.15; return smp('riffle', { g: 0.5, vr: 0.02, rate: 1.06, from: Math.max(0, L - d * 1.15) }); },   // the end of the riffle, as long as the halves take to fall
    square: function () { if (!smp('square', { g: 0.42 })) return false; smp('square', { t: 0.1, g: 0.3, rate: 1.06 }); return true; },
    flip: function (sum) { if (!smp('lay', { g: 0.22, rate: 1.12, len: 0.12 })) return false; var f = 560 + Math.min(sum || 0, 50) * 16; tn(0, f * 2.2, 0.022, { f2: f, g: 0.07 }); return true; },
    put: function (n) { if (!smp('lay', { g: 0.5 })) return false; if (n > 1) smp('lay', { t: 0.016, g: 0.32, rate: 1.05 }); if (n > 2) smp('lay', { t: 0.034, g: 0.22, rate: 0.96 }); return true; },
    take: function () { return smp('take', { g: 0.36 }); },
    slap: function () { if (!BUF['pad-soft-1']) return false; duck(0.3); smp('lay', { g: 0.8, rate: 0.82, moment: true }); return smp('pad', { g: 0.7, moment: true }); },
    tick: function (strong) { return smp('wood', { g: strong ? 0.4 : 0.24, rate: strong ? 1.25 : 1.5, vr: 0.01 }); },
    whoosh: function () { return smp('sleeve', { g: 0.5, moment: true }); },
    sign: function () { if (!BUF['brass-1']) return false; smp('pad', { g: 0.55, moment: true }); return smp('brass', { t: 0.004, g: 0.24, moment: true }); },
    stamp: function () { if (!BUF['brass-1']) return false; smp('pad', { g: 0.75, moment: true }); return smp('brass', { t: 0.006, g: 0.16, rate: 0.9, moment: true }); },
    assaf: function () {                                              // the heavy hand, the plates jumping, the bowed bass falling (synth), the lamp's chain (synth)
      if (!BUF['pad-heavy']) return false; duck(1.7);
      smp('heavy', { g: 1, moment: true, vr: 0 }); smp('brass', { t: 0.03, g: 0.18, rate: 0.84, moment: true }); smp('brass', { t: 0.09, g: 0.1, rate: 0.95, moment: true });
      tn(0.08, 73.4, 1.1, { type: 'triangle', f2: 49, gl: 1.0, g: 0.45, lp: 620, moment: true }); tn(0.1, N.D4, 0.9, { type: 'triangle', f2: 110, gl: 0.85, g: 0.12, moment: true });
      for (var i = 0; i < 8; i++) { var t = 0.14 + i * 0.075 + Math.random() * 0.02; nz(t, 0.02, { type: 'highpass', f: 6500, g: 0.045 * (1 - i / 9), moment: true }); tn(t, 3100 + Math.random() * 700, 0.03, { g: 0.018 * (1 - i / 9), moment: true }); }
      return true;
    },
    cable: function (dur) {                                           // the token running along its route: small wood taps, a little higher each
      if (!BUF['wood-tap-1']) return false; var n = Math.max(3, Math.round(dur / 0.07));
      for (var i = 0; i < n; i++) smp('wood', { t: i * dur / n, g: 0.16, rate: 1.45 + i * 0.025, vr: 0.01 });
      return true;
    },
    clunk: function () { return smp('wood', { g: 0.5, rate: 0.92 }); },
    fan: function () { return smp('fan', { g: 0.4 }); }
  };
  var H = { tick: [8], thump: [18], double: [16, 74, 16], slam: [70, 36, 170], rise: [9, 95, 14, 95, 24], soft: [12] };
  return {
    notes: N,
    play: function (name, a, b) {
      if (!on) return; var t = performance.now(); if (name !== 'flip' && name !== 'deal' && last[name] && t - last[name] < 18) return; last[name] = t;
      try { if (style === 'club' && R2[name] && R2[name](a, b) !== false) return; } catch (e) {}
      var fn = (style === 'club' && S2[name]) || S[name]; if (!fn) return; try { fn(a, b); } catch (e) {}
    },
    vib: function (name) { if (!hap) return; try { if (navigator.vibrate) navigator.vibrate(H[name] || H.tick); } catch (e) {} },
    setStyle: function (v) { style = v; }, setSound: function (v) { on = v; if (v) ac(); }, setHaptic: function (v) { hap = v; },
    unlock: function () { if (on) ac(); }, names: Object.keys(S), haptics: H,
    get recorded() { return ready; }
  };
})();
