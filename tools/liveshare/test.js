#!/usr/bin/env node
/* Tests of the live location rules, and the writer of the shared fixture.
     node tools/liveshare/test.js            check the hand-written expectations, compare with the fixture on disk
     node tools/liveshare/test.js --write    check, then (re)write tools/fixtures/live-share.json
   Each case carries its expected value written by hand; rules.js must agree before the file is written.
   The server proves the visibility and write cases against the real database (server/tests/live.test.ts);
   each app proves `points` and `states` (and draws what the server returns). */
'use strict';
var fs = require('fs'), path = require('path');
var R = require('./rules.js');
var OUT = path.join(__dirname, '..', 'fixtures', 'live-share.json'), WRITE = process.argv.indexOf('--write') >= 0;
var fails = 0, checks = 0;
function ok(c, m) { checks++; if (!c) { fails++; console.log('FAIL ' + m); } }
function same(a, b, m) { ok(JSON.stringify(a) === JSON.stringify(b), m + ': ' + JSON.stringify(a) + ' != ' + JSON.stringify(b)); }

/* Who sees whom. Groups: members per group. shares: { user, group, paused?, ends_in_s } (consent_until = now + ends_in_s).
   positions: { user, age_s }. blocks: [blocker, blocked]. expect: the users whose points the server returns to viewer. */
function S(user, group, endsIn, paused) { return { user: user, group: group, paused: !!paused, ends_in_s: endsIn === undefined ? 86400 : endsIn }; }
function P(user, age) { return { user: user, age_s: age }; }
var G = { ski: ['a', 'b', 'c', 'd'], work: ['a', 'b'] };
var visibility = [
  { name: 'both said yes: I see them, they see me', viewer: 'a', groups: G, shares: [S('a', 'ski'), S('b', 'ski')], positions: [P('a', 5), P('b', 10)], expect: ['a', 'b'] },
  { name: 'they declined (no share): not seen', viewer: 'a', groups: G, shares: [S('a', 'ski')], positions: [P('a', 5)], expect: ['a'] },
  { name: 'I declined: I see no one (reciprocity)', viewer: 'a', groups: G, shares: [S('b', 'ski'), S('c', 'ski')], positions: [P('b', 10), P('c', 10)], expect: [] },
  { name: 'they paused: not seen', viewer: 'a', groups: G, shares: [S('a', 'ski'), S('b', 'ski', 86400, true), S('c', 'ski')], positions: [P('a', 5), P('c', 10)], expect: ['a', 'c'] },
  { name: 'I paused: I see no one, my own point only if still there', viewer: 'a', groups: G, shares: [S('a', 'ski', 86400, true), S('b', 'ski')], positions: [P('b', 10)], expect: [] },
  { name: 'their consent ended (the day after the trip): not seen', viewer: 'a', groups: G, shares: [S('a', 'ski'), S('b', 'ski', -1)], positions: [P('a', 5), P('b', 10)], expect: ['a'] },
  { name: 'my consent ended: I see no one', viewer: 'a', groups: G, shares: [S('a', 'ski', -1), S('b', 'ski')], positions: [P('a', 5), P('b', 10)], expect: ['a'] },
  { name: 'stale: 60 s live, 61 s last seen, 599 s still returned', viewer: 'a', groups: G, shares: [S('a', 'ski'), S('b', 'ski'), S('c', 'ski'), S('d', 'ski')], positions: [P('a', 5), P('b', 60), P('c', 61), P('d', 599)], expect: ['a', 'b', 'c', 'd'] },
  { name: 'gone 10 minutes after the last send', viewer: 'a', groups: G, shares: [S('a', 'ski'), S('b', 'ski'), S('c', 'ski')], positions: [P('a', 5), P('b', 600), P('c', 3600)], expect: ['a'] },
  { name: 'I blocked them: hidden from me', viewer: 'a', groups: G, shares: [S('a', 'ski'), S('b', 'ski'), S('c', 'ski')], blocks: [['a', 'b']], positions: [P('a', 5), P('b', 10), P('c', 10)], expect: ['a', 'c'] },
  { name: 'they blocked me: hidden from me too', viewer: 'a', groups: G, shares: [S('a', 'ski'), S('b', 'ski'), S('c', 'ski')], blocks: [['b', 'a']], positions: [P('a', 5), P('b', 10), P('c', 10)], expect: ['a', 'c'] },
  { name: 'the one blocked sees nothing of the blocker either', viewer: 'b', groups: G, shares: [S('a', 'ski'), S('b', 'ski'), S('c', 'ski')], blocks: [['a', 'b']], positions: [P('a', 5), P('b', 10), P('c', 10)], expect: ['b', 'c'] },
  { name: 'removed from the group: the share went with the membership, not seen', viewer: 'a', groups: { ski: ['a', 'c', 'd'], work: ['a'] }, shares: [S('a', 'ski'), S('c', 'ski')], positions: [P('a', 5), P('b', 10), P('c', 10)], expect: ['a', 'c'] },
  { name: 'a newcomer before their yes: not seen, and sees no one', viewer: 'd', groups: G, shares: [S('a', 'ski'), S('b', 'ski')], positions: [P('a', 5), P('b', 10)], expect: [] },
  { name: 'a newcomer after their yes: a dot like everyone', viewer: 'a', groups: G, shares: [S('a', 'ski'), S('b', 'ski'), S('d', 'ski')], positions: [P('a', 5), P('b', 10), P('d', 3)], expect: ['a', 'b', 'd'] },
  { name: 'the newcomer after their yes sees the others', viewer: 'd', groups: G, shares: [S('a', 'ski'), S('b', 'ski'), S('d', 'ski')], positions: [P('a', 5), P('b', 10), P('d', 3)], expect: ['a', 'b', 'd'] },
  { name: 'yes in different groups only: not seen (the same group is needed)', viewer: 'a', groups: G, shares: [S('a', 'work'), S('b', 'ski')], positions: [P('a', 5), P('b', 10)], expect: ['a'] },
  { name: 'paused in one group, active together in another: seen', viewer: 'a', groups: G, shares: [S('a', 'ski'), S('a', 'work'), S('b', 'ski', 86400, true), S('b', 'work')], positions: [P('a', 5), P('b', 10)], expect: ['a', 'b'] },
  { name: 'their capped consent (60 days) ended before a distant trip: not seen until they say yes again', viewer: 'a', groups: G, trip_ends_in_days: 10, shares: [S('a', 'ski'), S('b', 'ski', -1)], positions: [P('a', 5), P('b', 10)], expect: ['a'] },
  { name: 'my capped consent ended before a distant trip: I see no one', viewer: 'a', groups: G, trip_ends_in_days: 10, shares: [S('a', 'ski', -1), S('b', 'ski')], positions: [P('b', 10)], expect: [] },
  { name: 'not in any group with them: never seen', viewer: 'a', groups: { ski: ['a', 'b'], other: ['c', 'd'] }, shares: [S('a', 'ski'), S('b', 'ski'), S('c', 'other'), S('d', 'other')], positions: [P('a', 5), P('c', 10)], expect: ['a'] }
];
visibility.forEach(function (c) {
  /* the shares in a case are only for members of that group */
  c.shares.forEach(function (s) { ok(c.groups[s.group].indexOf(s.user) >= 0, c.name + ': share of a non-member'); });
  same(R.visible(c), c.expect, 'visible: ' + c.name);
});

/* How an app draws a returned point, by its age in seconds. */
var states = [
  { age_s: 0, expect: { state: 'live' } }, { age_s: 60, expect: { state: 'live' } },
  { age_s: 61, expect: { state: 'last_seen', minutes: 1 } }, { age_s: 119, expect: { state: 'last_seen', minutes: 1 } },
  { age_s: 120, expect: { state: 'last_seen', minutes: 2 } }, { age_s: 599, expect: { state: 'last_seen', minutes: 9 } }
];
states.forEach(function (s) { same(R.state(s.age_s), s.expect, 'state ' + s.age_s); });

/* My share's state as an app shows it. trip_ends_in_days: the group's trip is still ahead (the 60-day cap ended it). */
var shareStates = [
  { name: 'consented, not paused', paused: false, ends_in_s: 86400, expect: 'active' },
  { name: 'paused', paused: true, ends_in_s: 86400, expect: 'paused' },
  { name: 'the day after the trip passed', paused: false, ends_in_s: -1, expect: 'consent_ended' },
  { name: 'capped at 60 days, the trip still 10 days away: consent ended, show the card again', paused: false, ends_in_s: -1, trip_ends_in_days: 10, expect: 'consent_ended' },
  { name: 'capped and paused: consent ended wins', paused: true, ends_in_s: -1, trip_ends_in_days: 10, expect: 'consent_ended' }
];
shareStates.forEach(function (c) { same(R.shareState(c), c.expect, 'share state: ' + c.name); });

/* On the phone, before sending (degrees and metres in, what is sent out). */
var points = [
  { name: 'the village: rounded to 1e-4', lat: 42.457849, lon: 44.479951, acc: 12.3, expect: { send: true, lat_e4: 424578, lon_e4: 444800, acc_m: 20 } },
  { name: 'half rounds up', lat: 42.50005, lon: 44.50005, acc: 10, expect: { send: true, lat_e4: 425001, lon_e4: 445001, acc_m: 10 } },
  { name: 'accuracy 0 counts as 10', lat: 42.5, lon: 44.5, acc: 0, expect: { send: true, lat_e4: 425000, lon_e4: 445000, acc_m: 10 } },
  { name: 'accuracy 200: sent', lat: 42.5, lon: 44.5, acc: 200, expect: { send: true, lat_e4: 425000, lon_e4: 445000, acc_m: 200 } },
  { name: 'accuracy 200.1: not sent', lat: 42.5, lon: 44.5, acc: 200.1, expect: { send: false, reason: 'poor_accuracy' } },
  { name: 'the box corner (south west): sent', lat: 42.431, lon: 44.3878, acc: 15, expect: { send: true, lat_e4: 424310, lon_e4: 443878, acc_m: 20 } },
  { name: 'the box corner (north east): sent', lat: 42.589, lon: 44.5922, acc: 15, expect: { send: true, lat_e4: 425890, lon_e4: 445922, acc_m: 20 } },
  { name: 'just south of the box: not sent', lat: 42.43094, lon: 44.48, acc: 15, expect: { send: false, reason: 'outside_area' } },
  { name: 'just east of the box: not sent', lat: 42.5, lon: 44.59226, acc: 15, expect: { send: false, reason: 'outside_area' } },
  { name: 'Tbilisi: not sent', lat: 41.7151, lon: 44.8271, acc: 15, expect: { send: false, reason: 'outside_area' } }
];
points.forEach(function (p) { same(R.point(p.lat, p.lon, p.acc), p.expect, 'point: ' + p.name); });

/* The server's answer to a direct write of my row (prev_age_s: seconds since my last write, null for the first). */
var V = { lat_e4: 424578, lon_e4: 444800, acc_m: 20 };
function W(name, sharing, prev, over, expect) {
  var w = { name: name, sharing: sharing, prev_age_s: prev, lat_e4: V.lat_e4, lon_e4: V.lon_e4, acc_m: V.acc_m, expect: expect };
  Object.keys(over || {}).forEach(function (k) { w[k] = over[k]; }); return w;
}
var writes = [
  W('first point while sharing', true, null, null, 'ok'),
  W('not sharing (declined, paused or ended)', false, null, null, 'not_sharing'),
  W('outside the box (south)', true, null, { lat_e4: 424309 }, 'outside_area'),
  W('outside the box (east)', true, null, { lon_e4: 445923 }, 'outside_area'),
  W('on the box edge', true, null, { lat_e4: 425890, lon_e4: 443878 }, 'ok'),
  W('4 s after the last: too fast', true, 4, null, 'rate_limited'),
  W('5 s after the last: fine', true, 5, null, 'ok'),
  W('accuracy over 200 m', true, null, { acc_m: 210 }, 'invalid_input')
];
writes.forEach(function (w) { same(R.write(w), w.expect, 'write: ' + w.name); });

/* When the consent ends (server; the apps only show consent_until). now is the time of the yes. */
var consent = [
  { name: 'the day after the trip, 00:00 UTC', now: '2027-01-05T10:00:00Z', ends_on: '2027-01-14', expect: { until: '2027-01-15T00:00:00Z' } },
  { name: 'the trip ends today: until tomorrow', now: '2027-01-14T21:00:00Z', ends_on: '2027-01-14', expect: { until: '2027-01-15T00:00:00Z' } },
  { name: 'no end date: 30 days', now: '2027-01-05T10:00:00Z', ends_on: null, expect: { until: '2027-02-04T10:00:00Z' } },
  { name: 'an end far away: capped at 60 days', now: '2027-01-05T10:00:00Z', ends_on: '2027-06-01', expect: { until: '2027-03-06T10:00:00Z' } },
  { name: 'the trip ended yesterday: refused', now: '2027-01-05T10:00:00Z', ends_on: '2027-01-03', expect: { error: 'trip_ended' } }
];
consent.forEach(function (c) {
  var r = R.consentUntil(Date.parse(c.now), c.ends_on);
  same(r.error ? r : { until: new Date(r.until).toISOString().replace('.000Z', 'Z') }, c.expect, 'consent: ' + c.name);
});


/* The consent card: which groups one card lists (all checked on open), and sequences of cards (two in a row). */
var cards = [
  { name: 'four due groups: one card with all four, all checked', groups: [{ id: 'ski' }, { id: 'work' }, { id: 'fam' }, { id: 'old' }], shares: {}, marks: {},
    expect: { groups: ['ski', 'work', 'fam', 'old'], checked: ['ski', 'work', 'fam', 'old'], also: 0 } },
  { name: 'not read yet: not listed', groups: [{ id: 'ski', read: false }, { id: 'work' }], shares: {}, marks: {}, expect: { groups: ['work'], checked: ['work'], also: 0 } },
  { name: 'the trip ended: not listed', groups: [{ id: 'ski', trip_ended: true }], shares: {}, marks: {}, expect: { groups: [], checked: [], also: 0 } },
  { name: 'already sharing or paused: not listed', groups: [{ id: 'ski' }, { id: 'work' }], shares: { ski: { ends_in_s: 3600, paused: false }, work: { ends_in_s: 3600, paused: true } }, marks: {}, expect: { groups: [], checked: [], also: 0 } },
  { name: 'a not now mark stands', groups: [{ id: 'ski' }], shares: {}, marks: { ski: 600 }, expect: { groups: [], checked: [], also: 0 } },
  { name: 'my consent ended after the mark (next trip): listed again, checked', groups: [{ id: 'ski' }], shares: { ski: { ends_in_s: -60, paused: false } }, marks: { ski: 86400 }, expect: { groups: ['ski'], checked: ['ski'], also: 0 } },
  { name: 'my consent ended before the mark: the mark stands', groups: [{ id: 'ski' }], shares: { ski: { ends_in_s: -86400, paused: false } }, marks: { ski: 600 }, expect: { groups: [], checked: [], also: 0 } },
  { name: 'a group joined later: its own card, with the count already shared', groups: [{ id: 'ski' }, { id: 'work' }, { id: 'new' }], shares: { ski: { ends_in_s: 3600, paused: false }, work: { ends_in_s: 3600, paused: false } }, marks: {},
    expect: { groups: ['new'], checked: ['new'], also: 2 } }
];
cards.forEach(function (c) { same(R.card(c), c.expect, 'card: ' + c.name); });

var cardRuns = [
  { name: 'two cards in a row: a group left out at the press is never listed (so never checked) on the later card',
    start: { groups: [{ id: 'ski' }, { id: 'work' }, { id: 'fam' }], shares: {}, marks: {} },
    steps: [
      { do: { press: ['ski', 'fam'] }, expect: { groups: [], checked: [], also: 0 } },
      { do: { join: 'new' }, expect: { groups: ['new'], checked: ['new'], also: 2 } },
      { do: { press: ['new'] }, expect: { groups: [], checked: [], also: 0 } }
    ] },
  { name: 'not now records only a local mark: no card again this trip; a group joined later still gets its own card',
    start: { groups: [{ id: 'ski' }, { id: 'work' }], shares: {}, marks: {} },
    steps: [
      { do: { not_now: true }, expect: { groups: [], checked: [], also: 0 } },
      { do: { time_s: 3600 }, expect: { groups: [], checked: [], also: 0 } },
      { do: { join: 'new' }, expect: { groups: ['new'], checked: ['new'], also: 0 } }
    ] },
  { name: 'the next trip: a consent that ends after the mark lists the group again, checked',
    start: { groups: [{ id: 'ski' }, { id: 'work' }], shares: {}, marks: {} },
    steps: [
      { do: { press: ['ski'] }, expect: { groups: [], checked: [], also: 0 } },
      { do: { time_s: 90000 }, expect: { groups: ['ski'], checked: ['ski'], also: 0 } }
    ] }
];
cardRuns.forEach(function (r) {
  var c = JSON.parse(JSON.stringify(r.start));
  r.steps.forEach(function (s, i) { c = R.step(c, s.do); same(R.card(c), s.expect, 'card run: ' + r.name + ' step ' + (i + 1)); });
});

var fixture = {
  schema: 1,
  note: 'Group live location (docs/ARCHITECTURE.md M-14, M-15), written by tools/liveshare/test.js --write from tools/liveshare/rules.js. ' +
    'visibility: the users whose points the server returns to the viewer (the server proves it on the real database). ' +
    'share_states: my share as an app shows it (consent_ended also when the 60-day cap ended it before a distant trip). states: how an app draws a returned point by its age. points: what the phone sends (or not). ' +
    'writes: the server\'s answer to a direct write of my own row. consent: when a yes ends (server only). cards: which groups the one consent card lists (all checked on open). card_runs: card sequences (press, not now, a group joined later, time passing). Rules in words: tools/fixtures/README.md, "Live location".',
  box: R.BOX, rate_s: R.RATE_S, stale_s: R.STALE_S, gone_s: R.GONE_S, acc_max_m: R.ACC_MAX,
  consent_days: R.CONSENT_DAYS, consent_max_days: R.CONSENT_MAX_DAYS,
  visibility: visibility, share_states: shareStates, states: states, points: points, writes: writes, consent: consent,
  cards: cards, card_runs: cardRuns
};
var text = JSON.stringify(fixture, null, 1) + '\n';
if (fails) { console.log(fails + ' of ' + checks + ' checks failed'); process.exit(1); }
if (WRITE) { fs.writeFileSync(OUT, text); console.log('wrote ' + OUT); }
else if (!fs.existsSync(OUT) || fs.readFileSync(OUT, 'utf8') !== text) { console.log('FAIL ' + OUT + ' differs: run with --write'); process.exit(1); }
console.log('ok: ' + checks + ' checks');
