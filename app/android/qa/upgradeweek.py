#!/usr/bin/env python3
"""A week of ski days for the upgrade test (the manager, 27.12.2026; Pini: someone who skied a whole week must not lose any).

usage: upgradeweek.py <live.jsonl> <live file name> <full_day fixture> <out dir>

The old store build recorded ONE real day through its own screens (<live.jsonl>, as the recorder wrote it). This makes six more
days with other dates, so the phone holds a week (nine recordings on seven dates):
  out/early/  four copies of the real recording, 1 to 4 days earlier (other hour each), and two more on days that already hold one
              (the day itself, and the one 2 days earlier): the old app opens its list and works them out
  out/late/   two more, never opened in the old app: the synthetic full day (3.5 hours, a big file) 5 days earlier, and a copy of the
              real recording cut in the middle of a line, 6 days earlier, as a phone killed in the cold leaves it
Only the time keys of each line move (t, start, end: 13-digit epoch milliseconds); the place, heights and the rest stay. A file is
named day-<start>.jsonl, like the recorder names it. Prints the manifest, one line per file: name, size, lines.
"""
import os
import re
import sys

DAY = 86_400_000
TIME = re.compile(r'"(t|start|end)":(\d{13})')


def shift(text, delta):
    return TIME.sub(lambda m: '"%s":%d' % (m.group(1), int(m.group(2)) + delta), text)


def start_of(name):
    m = re.fullmatch(r"day-(\d+)\.jsonl", name)
    if not m:
        sys.exit("not a recording file name: " + name)
    return int(m.group(1))


def write(folder, start, text):
    os.makedirs(folder, exist_ok=True)
    name = "day-%d.jsonl" % start
    with open(os.path.join(folder, name), "w", encoding="utf-8", newline="") as f:
        f.write(text)
    lines = text.count("\n") + (0 if text.endswith("\n") else 1)
    print("week file %s/%s: %d bytes, %d lines" % (os.path.basename(folder), name, len(text.encode()), lines))


def main():
    live_path, live_name, full_path, out = sys.argv[1:5]
    live = open(live_path, encoding="utf-8", newline="").read()
    t0 = start_of(live_name)
    for k in (1, 2, 3, 4):  # a day earlier each, the start an hour and a bit later each time
        d = -k * DAY + k * 2_220_000
        write(os.path.join(out, "early"), t0 + d, shift(live, d))
    # two days hold TWO recordings (a skier stops and starts again): the day of the real recording (3 hours earlier, the same date
    # in Tbilisi) and the day 2 days earlier (90 minutes after its first one)
    write(os.path.join(out, "early"), t0 - 3 * 3_600_000, shift(live, -3 * 3_600_000))
    d2 = -2 * DAY + 2 * 2_220_000 + 5_400_000
    write(os.path.join(out, "early"), t0 + d2, shift(live, d2))
    full = open(full_path, encoding="utf-8", newline="").read()
    first = int(re.search(r'"start":(\d{13})', full).group(1))
    target = t0 - 5 * DAY
    write(os.path.join(out, "late"), target, shift(full, target - first))
    d = -6 * DAY
    cut = shift(live, d)
    cut = cut[: int(len(cut) * 0.62)]  # in the middle of a line, no closing line
    if cut.endswith("\n"):
        cut = cut[:-1]
    write(os.path.join(out, "late"), t0 + d, cut)
    with open(os.path.join(out, "cut.txt"), "w", encoding="utf-8") as f:  # the name of the cut one, for the checks
        f.write("day-%d.jsonl" % (t0 + d))


main()
