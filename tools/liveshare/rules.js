/* Reference rules for group live location (docs/ARCHITECTURE.md M-14 and M-15; server/CONTRACT.md, "Live location").
   The server enforces them (server/supabase/migrations/20261215120000_live_share.sql); this file says the same in
   plain functions, writes tools/fixtures/live-share.json (test.js --write), and each app proves its own code on that
   file. An app never decides who may see whom: it draws what the server returned; `visible` here is what the server
   returns, and `state` is how the app draws one returned point.
   The rules in words: tools/fixtures/README.md, section "Live location". */
'use strict';
(function (root) {
  /* The Gudauri box: site/data/terrain.json bounds plus 1 km, rounded outward, in 1e-4 degrees. */
  var BOX = { lat_min_e4: 424310, lat_max_e4: 425890, lon_min_e4: 443878, lon_max_e4: 445922 };
  var RATE_S = 5, STALE_S = 60, GONE_S = 600, CONSENT_DAYS = 30, CONSENT_MAX_DAYS = 60, ACC_MAX = 200;

  /* On the phone, before sending: degrees to 1e-4 (about 11 m), accuracy up to the next 10 m (at least 10).
     Worse than 200 m, or outside the box: nothing is sent. */
  function point(lat, lon, acc) {
    if (!(acc >= 0) || acc > ACC_MAX) return { send: false, reason: 'poor_accuracy' };
    var la = Math.round(lat * 1e4), lo = Math.round(lon * 1e4);
    if (la < BOX.lat_min_e4 || la > BOX.lat_max_e4 || lo < BOX.lon_min_e4 || lo > BOX.lon_max_e4) {
      return { send: false, reason: 'outside_area' };
    }
    return { send: true, lat_e4: la, lon_e4: lo, acc_m: Math.max(10, Math.ceil(acc / 10) * 10) };
  }

  /* The server's answer to a position write. w: { sharing, prev_age_s (null: no row yet), lat_e4, lon_e4, acc_m }. */
  function write(w) {
    if (!w.sharing) return 'not_sharing';
    if (!(w.acc_m >= 0) || w.acc_m > ACC_MAX) return 'invalid_input';
    if (w.lat_e4 < BOX.lat_min_e4 || w.lat_e4 > BOX.lat_max_e4 || w.lon_e4 < BOX.lon_min_e4 || w.lon_e4 > BOX.lon_max_e4) {
      return 'outside_area';
    }
    if (w.prev_age_s !== null && w.prev_age_s < RATE_S) return 'rate_limited';
    return 'ok';
  }

  function active(s) { return s && !s.paused && s.ends_in_s > 0; }
  function blocked(c, a, b) {
    return (c.blocks || []).some(function (x) { return (x[0] === a && x[1] === b) || (x[0] === b && x[1] === a); });
  }

  /* What the server returns to `viewer`: my own point, plus each other member's point when, in some group, both of us
     have an active share (consented, not paused, consent not ended), neither blocked the other, and the point is less
     than 10 minutes old. Shares exist only for members (a removed member has none). Sorted by user. */
  function visible(c) {
    var me = c.viewer, out = [];
    (c.positions || []).forEach(function (p) {
      if (p.user === me) { out.push(p.user); return; }
      if (p.age_s >= GONE_S) return;
      if (blocked(c, me, p.user)) return;
      var ok = (c.shares || []).some(function (mine) {
        if (mine.user !== me || !active(mine)) return false;
        return (c.shares || []).some(function (them) {
          return them.user === p.user && them.group === mine.group && active(them);
        });
      });
      if (ok) out.push(p.user);
    });
    return out.sort();
  }

  /* How the app draws one returned point: live up to 60 s, then "last seen N min ago" (whole minutes, at least 1). */
  function state(ageS) {
    if (ageS <= STALE_S) return { state: 'live' };
    return { state: 'last_seen', minutes: Math.max(1, Math.floor(ageS / 60)) };
  }

  /* My share's state, as an app shows it (from live_shares): active, paused, or consent_ended (consent_until passed;
     also when the 60-day cap ended it before a distant trip): then the group's card again. */
  function shareState(s) {
    if (s.ends_in_s <= 0) return 'consent_ended';
    return s.paused ? 'paused' : 'active';
  }

  /* The consent's end, for a yes given at `now` (ms): the day after the group's end date (00:00 UTC), or 30 days
     later without an end date; never more than 60 days. A trip that already ended: refused (trip_ended). */
  function consentUntil(nowMs, endsOn) {
    var until = endsOn === null ? nowMs + CONSENT_DAYS * 864e5 : Date.parse(endsOn + 'T00:00:00Z') + 864e5;
    if (until <= nowMs) return { error: 'trip_ended' };
    return { until: Math.min(until, nowMs + CONSENT_MAX_DAYS * 864e5) };
  }


  /* The consent card (round 2 and 3, docs/ARCHITECTURE.md 17.12 verdicts): ONE card lists every due group, each row
     checked when it opens. A group is due when my share there was read (never guess), is missing or its consent ended,
     the group's trip has not ended, and no mark from this phone stands. Marks are kept on the phone only (there is no
     server decline): "not now" marks every listed group, and a group left unchecked at the press is marked too. A mark
     stands until a consent of mine there ends after it (the next trip). So a group declined at a press is never shown
     checked on a later card. `also`: how many of my groups are already active (the later card's line).
     c: { groups: [{ id, read (default true), trip_ended }], shares: { id: { ends_in_s, paused } }, marks: { id: ago_s } } */
  function card(c) {
    var due = [], also = 0;
    (c.groups || []).forEach(function (g) {
      var s = (c.shares || {})[g.id];
      if (s && active(s)) also++;
      if (g.read === false || g.trip_ended) return;
      var ended = s && s.ends_in_s <= 0;
      if (s && !ended) return;
      var m = (c.marks || {})[g.id];
      if (m === undefined || (ended && s.ends_in_s > -m)) due.push(g.id);
    });
    return { groups: due, checked: due.slice(), also: due.length ? also : 0 };
  }

  /* What the card's buttons do to that state (the app's side; nothing reaches the server before the press).
     press: one consent per checked group (an active share), a mark for each unchecked one. not_now: a mark for every
     listed group, nothing to the server. join: a group joined later. */
  function step(c, st) {
    var shown = card(c).groups;
    c.shares = Object.assign({}, c.shares); c.marks = Object.assign({}, c.marks);
    if (st.press) shown.forEach(function (id) {
      if (st.press.indexOf(id) >= 0) c.shares[id] = { ends_in_s: 86400, paused: false }; else c.marks[id] = 0;
    });
    if (st.not_now) shown.forEach(function (id) { c.marks[id] = 0; });
    if (st.join) c.groups = c.groups.concat([{ id: st.join }]);
    if (st.time_s) {
      Object.keys(c.marks).forEach(function (id) { c.marks[id] += st.time_s; });
      Object.keys(c.shares).forEach(function (id) { c.shares[id] = Object.assign({}, c.shares[id], { ends_in_s: c.shares[id].ends_in_s - st.time_s }); });
    }
    return c;
  }

  var api = { BOX: BOX, RATE_S: RATE_S, STALE_S: STALE_S, GONE_S: GONE_S, CONSENT_DAYS: CONSENT_DAYS,
              CONSENT_MAX_DAYS: CONSENT_MAX_DAYS, ACC_MAX: ACC_MAX,
              point: point, write: write, shareState: shareState, visible: visible, state: state, consentUntil: consentUntil,
              card: card, step: step };
  if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.LiveShare = api;
})(this);
