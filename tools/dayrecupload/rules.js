/* The app-side decision for one day file: upload it now, wait, or never (server/CONTRACT.md, "Ski-day recordings
   upload"). The reference for the shared fixture tools/fixtures/dayrec-upload.json; each app has its own copy of
   these rules and runs the same cases.

   Input: { sent, finished, before_version, flag, kb, network, attempts }
     sent            the recording was already uploaded, or the server answered too_big (never try again)
     finished        false while this recording is active (being written)
     before_version  recorded before the first app version with this feature (made under the phone-only promise)
     flag            what the server said in this run: 'on' (no `off` answer), 'off' (begin answered `off`),
                     'unreadable' (begin got no readable answer). There is no separate flag to read.
     kb              all files as they will be sent, KB of 1024 bytes, rounded up
     network         'wifi' | 'mobile' | 'none'
     attempts        tries so far. It never changes the decision (no giving up); it only spaces the tries (back-off) */
'use strict';
var MOBILE_MAX_KB = 1536;

function decide(x) {
  if (x.sent) return 'done';
  if (!x.finished) return 'skip_active';
  if (x.before_version) return 'skip_old';
  if (x.flag !== 'on') return 'skip_off';
  if (x.network === 'none') return 'wait_conn';
  if (x.network !== 'wifi' && x.kb > MOBILE_MAX_KB) return 'wait_wifi';
  return 'upload';
}

module.exports = { MOBILE_MAX_KB: MOBILE_MAX_KB, decide: decide };
