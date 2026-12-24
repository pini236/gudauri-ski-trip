# Checkpoints: rules for the Android and iPhone builders

The contract is `server/CONTRACT.md`, "Checkpoints" (it wins over this list); the verdicts are follow-ups 8 and 10 in `docs/ARCHITECTURE.md`. **No app sends `running` before the server part is live.**

**Sending**
1. The usual summary with `health.end` `running`, under the same `rec_id` as the final summary; same `dayrec_day_put`, no new action.
2. Every 15 minutes, only if the summary changed since the last one taken. At stop: the final summary with its real `end`.
3. Read-only copy of the day file, outside the recorder, its service and its thread; no lock or write in its folder; drop a half-written last line. Android: a separate job. iPhone: a timer on its own queue.
4. `dayrec_config` `summary: true` first, as for the final summary.
5. Never after the final summary was sent, and never after the recording (or everything) was deleted: a checkpoint after a delete would create the row again, the server does not stop it.

**Answers to a checkpoint**

| Answer | Checkpoints | The final summary |
|---|---|---|
| network error, timeout, server error | drop it, next tick; no retry | not affected |
| `bad_shape` | stop for this recording | still sent, once |
| `rate_limited` | stop until the next UTC day | still sent (it has 30 sends of its own past the 150) |
| `off` | stop until `dayrec_config` says `summary: true` | its own rule |

A checkpoint never changes the final summary's upload mark: not its tries, its waiting time or "sent". The only thing they share is the `rec_id`, kept from the first checkpoint on.

**Mapping** (`tools/fixtures/dayrec-summary.json` and `tools/dayrec/summary.py`, owned by the Android builder)
- `running` joins `ENDS` but not `CLEAN_ENDS`; today it would become `unknown`. The item still going on then gets `cut: true`.
- Cases to add: running in the middle of a descent; running between two items; running with no result yet.

**Event** (`docs/GROWTH.md`, `dayrec_upload`): `phase: running`, only the first `ok` of a recording and one `failed` per recording and `reason`; no `attempts`, never `off` or `no_conn`. The final summary's event has no `phase`.

**Tests to have:** a final summary goes out after a checkpoint got `bad_shape` and after `rate_limited`; the recording file is byte-identical with checkpoints on and off; nothing is sent after a delete; an unchanged summary is not sent.

**Identity (architect follow-up 13, 24.12.2026, verdict (c)):** someone with no server identity gets the anonymous identity when the FIRST CHECKPOINT is due (about 15 minutes into a recording), not at record start or app open. (1) Only the upload worker creates it, through the one existing create function; never the recorder; it never blocks or delays recording. (2) Only with `dayrec_config` `summary: true` and the checkpoint switch on; a recording lost before its first checkpoint gets none (accepted). (3) Offline or `rate_limited` on the sign-in (30 an hour per IP, unchanged): skip that checkpoint, try at the next tick, no retry loop. (4) iPhone has the same rule. No server change, no policy text or store label change (the approved text already says reports are sent during recording and a random identifier is created when a report is sent without sign-up).
