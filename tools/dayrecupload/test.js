#!/usr/bin/env node
/* Tests of the ski-day upload decision, and the writer of the shared fixture.
     node tools/dayrecupload/test.js            check the hand-written expectations, compare with the fixture on disk
     node tools/dayrecupload/test.js --write    check, then (re)write tools/fixtures/dayrec-upload.json */
'use strict';
var fs = require('fs'), path = require('path');
var R = require('./rules.js');
var OUT = path.join(__dirname, '..', 'fixtures', 'dayrec-upload.json'), WRITE = process.argv.indexOf('--write') >= 0;

function C(name, change, expect) {
  var x = { sent: false, finished: true, before_version: false, flag: 'on', kb: 800, network: 'wifi', attempts: 0 };
  Object.keys(change).forEach(function (k) { x[k] = change[k]; });
  return { name: name, input: x, expect: expect };
}
var cases = [
  C('a finished day on Wi-Fi', {}, 'upload'),
  C('a finished day on mobile, small', { network: 'mobile' }, 'upload'),
  C('mobile, exactly 1536 KB: sent', { network: 'mobile', kb: 1536 }, 'upload'),
  C('mobile, over 1536 KB: waits for Wi-Fi', { network: 'mobile', kb: 1537 }, 'wait_wifi'),
  C('Wi-Fi, over 1536 KB', { kb: 3000 }, 'upload'),
  C('over the server cap: begin is still asked, and answers too_big before any byte', { kb: 5000 }, 'upload'),
  C('no connection', { network: 'none' }, 'wait_conn'),
  C('no connection, large', { network: 'none', kb: 3000 }, 'wait_conn'),
  C('a recording is being written', { finished: false }, 'skip_active'),
  C('active beats everything but sent', { finished: false, before_version: true, flag: 'off', network: 'none' }, 'skip_active'),
  C('recorded before this version: never', { before_version: true }, 'skip_old'),
  C('old, on mobile and large: still never', { before_version: true, network: 'mobile', kb: 3000 }, 'skip_old'),
  C('the server said off', { flag: 'off' }, 'skip_off'),
  C('the server gave no readable answer', { flag: 'unreadable' }, 'skip_off'),
  C('off and no connection', { flag: 'off', network: 'none' }, 'skip_off'),
  C('already sent', { sent: true }, 'done'),
  C('already sent, whatever else', { sent: true, flag: 'off', network: 'none', before_version: true }, 'done'),
  C('many tries: still tried', { attempts: 20 }, 'upload')
];

var fails = 0;
cases.forEach(function (c) {
  var got = R.decide(c.input);
  if (got !== c.expect) { fails++; console.log('FAIL ' + c.name + ': ' + got + ' != ' + c.expect); }
});
var text = JSON.stringify({
  schema: 1,
  note: 'Ski-day recording upload, the decision for one day file (server/CONTRACT.md, "Ski-day recordings upload"), written by tools/dayrecupload/test.js --write from tools/dayrecupload/rules.js. Rules in words: tools/fixtures/README.md, "Ski-day upload".',
  mobile_max_kb: R.MOBILE_MAX_KB,
  cases: cases
}, null, 1) + '\n';
if (!fails && WRITE) fs.writeFileSync(OUT, text);
else if (!fails && (!fs.existsSync(OUT) || fs.readFileSync(OUT, 'utf8') !== text)) { fails++; console.log('FAIL the fixture on disk is not current: run with --write'); }
console.log(cases.length + ' cases, ' + fails + ' failed');
process.exit(fails ? 1 : 0);
