#!/usr/bin/env python3
"""Builds design/games-yaniv/audio/: the recorded card-room sounds, cut, cleaned and encoded small, and audio/SOURCES.md.

Every file comes from a CC0 recording pack by Kenney (the packs are not kept in the repo; download them from the pages in PACKS and
unzip). Nothing here is synthesised: what no recording covers stays synthesis in the prototype (casino/SOUND.md).

Usage: python3 design/games-yaniv/casino/tools/make_audio.py CASINO_DIR IMPACT_DIR RPG_DIR
  each DIR is the unzipped pack's Audio/ folder (or any folder holding its .ogg files).
Needs ffmpeg with libopus."""
import os, sys, subprocess, hashlib
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, '..', '..', 'audio'))
SR = 48000

PACKS = {
    'casino': dict(name='Casino Audio 1.1', author='Kenney (Kenney Vleugels, kenney.nl)',
                   page='https://kenney.nl/assets/casino-audio',
                   got='https://opengameart.org/sites/default/files/kenney_casino-audio.zip (OpenGameArt page https://opengameart.org/content/54-casino-sound-effects-cards-dice-chips)'),
    'impact': dict(name='Impact Sounds 1.0', author='Kenney (kenney.nl)',
                   page='https://kenney.nl/assets/impact-sounds', got='the download on that page'),
    'rpg': dict(name='RPG Audio', author='Kenney (Kenney Vleugels, kenney.nl)',
                page='https://kenney.nl/assets/rpg-audio', got='the download on that page'),
}
LICENCE = 'CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/); License.txt in each pack; credit not required, given anyway'

# The shaping presets. felt: the packs were recorded on a hard table; on cloth over a pad the top is duller and the body a little fuller.
EQ = {
    None: '',
    'felt': 'highshelf=f=6500:g=-3.5,equalizer=f=240:t=q:w=1.2:g=1.5',
    'pad': 'lowpass=f=5200',
    'brass': 'highpass=f=280,lowpass=f=7000',
    'sleeve': 'highpass=f=160,highshelf=f=7000:g=-4',
}

# (file in audio/, pack, file in the pack, what it is used for, options)
#   keep: the longest piece kept after the onset (ms); rate: played slower or faster before encoding (pitch and length change together)
T = [
    ('card-tick-1.ogg', 'casino', 'card-slide-1.ogg', 'a card touched or lifted in the hand; a key on the score pad', dict(pre=8, keep=130, eq='felt')),
    ('card-tick-2.ogg', 'casino', 'card-place-1.ogg', 'the same, second take', dict(pre=8, keep=140, eq='felt')),
    ('card-deal-1.ogg', 'casino', 'card-slide-2.ogg', 'one card dealt: the flick and its landing on the cloth', dict(keep=330, eq='felt')),
    ('card-deal-2.ogg', 'casino', 'card-slide-3.ogg', 'the same, another take', dict(keep=330, eq='felt')),
    ('card-deal-3.ogg', 'casino', 'card-slide-5.ogg', 'the same, another take', dict(keep=330, eq='felt')),
    ('card-deal-4.ogg', 'casino', 'card-slide-6.ogg', 'the same, another take', dict(keep=330, eq='felt')),
    ('card-deal-5.ogg', 'casino', 'card-slide-8.ogg', 'the same, another take', dict(keep=330, eq='felt')),
    ('card-slide-1.ogg', 'casino', 'card-shove-1.ogg', 'cards pushed across the cloth: the hand gathered, the pile cleared, a sheet opening', dict(keep=620, eq='felt')),
    ('card-slide-2.ogg', 'casino', 'card-shove-2.ogg', 'the same, another take', dict(keep=620, eq='felt')),
    ('card-slide-3.ogg', 'casino', 'card-shove-3.ogg', 'the same, another take', dict(keep=620, eq='felt')),
    ('card-slide-4.ogg', 'casino', 'card-shove-4.ogg', 'the same, another take', dict(keep=620, eq='felt')),
    ('card-lay-1.ogg', 'casino', 'card-place-1.ogg', 'a card laid on the pile; with a second take a few ms later for a set of cards', dict(pre=30, keep=260, eq='felt')),
    ('card-lay-2.ogg', 'casino', 'card-place-2.ogg', 'the same, another take', dict(pre=30, keep=260, eq='felt')),
    ('card-lay-3.ogg', 'casino', 'card-place-3.ogg', 'the same, another take', dict(pre=30, keep=300, eq='felt')),
    ('card-lay-4.ogg', 'casino', 'card-place-4.ogg', 'the same, another take', dict(pre=30, keep=300, eq='felt')),
    ('card-take-1.ogg', 'casino', 'card-slide-4.ogg', 'a card drawn off the deck or the pile', dict(keep=420, eq='felt')),
    ('card-take-2.ogg', 'casino', 'card-slide-7.ogg', 'the same, another take', dict(keep=520, eq='felt')),
    ('deck-riffle.ogg', 'casino', 'card-fan-2.ogg', 'the riffle shuffle (the two halves sprung into each other)', dict(keep=1250, eq='felt')),
    ('hand-fan.ogg', 'casino', 'card-fan-1.ogg', 'a hand fanned open; the hand turned face up', dict(keep=720, eq='felt')),
    ('deck-shuffle.ogg', 'casino', 'card-shuffle.ogg', 'an overhand shuffle (not used by the card room; kept for the other styles)', dict(keep=3000, eq='felt')),
    ('deck-square-1.ogg', 'rpg', 'bookPlace3.ogg', 'the deck knocked square on the table (a book set down, played faster: a smaller, denser block)', dict(keep=200, rate=1.3, eq='felt')),
    ('deck-square-2.ogg', 'rpg', 'bookPlace1.ogg', 'the cut: half the deck set down', dict(keep=200, rate=1.35, eq='felt')),
    ('wood-tap-1.ogg', 'impact', 'impactWood_light_000.ogg', 'the token landing on its route; a tick of the count', dict(keep=120)),
    ('wood-tap-2.ogg', 'impact', 'impactWood_light_001.ogg', 'the same, another take', dict(keep=120)),
    ('wood-tap-3.ogg', 'impact', 'impactWood_light_002.ogg', 'the same, another take', dict(keep=120)),
    ('brass-1.ogg', 'impact', 'impactMetal_light_000.ogg', 'the ring of the brass plate set down (Yaniv, Assaf); played lower, a heavier plate', dict(keep=320, rate=0.74, eq='brass')),
    ('brass-2.ogg', 'impact', 'impactMetal_light_003.ogg', 'the same, another take', dict(keep=420, rate=0.7, eq='brass')),
    ('pad-soft-1.ogg', 'impact', 'impactSoft_medium_000.ogg', 'a plate or a palm meeting the padded cloth: the body under the brass, the stamp of the catcher', dict(keep=180, eq='pad')),
    ('pad-soft-2.ogg', 'impact', 'impactSoft_medium_001.ogg', 'the same, another take', dict(keep=200, eq='pad')),
    ('pad-heavy.ogg', 'impact', 'impactSoft_heavy_001.ogg', 'Assaf: a heavy hand on the padded table', dict(keep=520, eq='pad')),
    ('sleeve-1.ogg', 'rpg', 'cloth1.ogg', 'a sleeve swept over the cloth at the call', dict(keep=600, eq='sleeve')),
    ('sleeve-2.ogg', 'rpg', 'cloth2.ogg', 'the same, another take', dict(keep=420, eq='sleeve')),
]
NOT_TAKEN = ('From Casino Audio only the card files were taken. Its chip, dice and die files (chips-*, dice-*, die-*) and, from RPG Audio, '
             'handleCoins* were left out on purpose: no chips, coins or dice in the game (decisions 76 and 95). No bell or glass impact is used.')


def load(p):
    b = subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(b, dtype=np.float32).copy()


def env_db(x, ms=2):
    n = int(SR * ms / 1000); k = len(x) // n
    return 20 * np.log10(np.sqrt((x[:k * n].reshape(k, n) ** 2).mean(1) + 1e-12)), n


def shape(x, keep, pre=None):
    e, n = env_db(x)
    if pre is None:
        on = int(np.argmax(e > e.max() - 30)) * n                 # the first sound 30 dB under the peak, with 4 ms of air before it
        a = max(0, on - int(0.004 * SR))
    else:                                                           # a snap: the loudest hit starts the file, with pre ms of its lead-in
        on = int(np.argmax(e > e.max() - 5)) * n
        a = max(0, on - int(pre / 1000 * SR))
    tail = np.where(e > e.max() - 48)[0]
    b = min(len(x), (tail[-1] + 1) * n + int(0.01 * SR), a + int(keep / 1000 * SR))
    y = x[a:b].astype(np.float64)
    fi = min(len(y), int(0.002 * SR)); y[:fi] *= np.linspace(0, 1, fi)
    fo = min(len(y), int(0.03 * SR)); y[-fo:] *= np.linspace(1, 0, fo) ** 2
    return y / (np.abs(y).max() + 1e-9) * 10 ** (-3 / 20)            # peak at -3 dBFS (SOUND-HAPTICS-PRINCIPLES.md, 12); levels are set per event in the player


def encode(y, out, rate, eq):
    af = ['highpass=f=25']                                           # no DC and no rumble under the fades
    if rate and rate != 1: af.append('asetrate=%d,aresample=%d' % (int(SR * rate), SR))
    if EQ[eq]: af.append(EQ[eq])
    af.append('alimiter=limit=0.89:level=false')
    cmd = ['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-af', ','.join(af),
           '-c:a', 'libopus', '-b:a', '40k', '-vbr', 'on', '-application', 'audio', '-frame_duration', '10', '-map_metadata', '-1', out]
    subprocess.run(cmd, input=y.astype(np.float32).tobytes(), check=True)


def main(dirs):
    os.makedirs(OUT, exist_ok=True)
    rows = []
    for name, pack, src, use, o in T:
        p = os.path.join(dirs[pack], src)
        y = shape(load(p), o['keep'], o.get('pre'))
        out = os.path.join(OUT, name)
        encode(y, out, o.get('rate'), o.get('eq'))
        ms = round(len(load(out)) / SR * 1000)
        sha = hashlib.sha256(open(p, 'rb').read()).hexdigest()[:12]
        proc = ['mono 48 kHz', ('cut %d ms before the hit' % o['pre'] if o.get('pre') is not None else 'cut from the onset') + ', %d ms kept, faded out' % o['keep'], 'peak -3 dBFS']
        if o.get('rate'): proc.append('played at x%.2f (pitch and length)' % o['rate'])
        if o.get('eq'): proc.append('"%s" shaping (%s)' % (o['eq'], EQ[o['eq']]))
        proc.append('high-pass 25 Hz, Opus 40 kbps')
        rows.append((name, ms, os.path.getsize(out), pack, src, sha, use, '; '.join(proc)))
        print('%-20s %5d ms %6d B  <- %s/%s' % (name, ms, os.path.getsize(out), pack, src))
    write_sources(rows)


def write_sources(rows):
    L = ['# The card room\'s recorded sounds: sources', '',
         'Written by `casino/tools/make_audio.py` (do not edit by hand; change the table there and run it again).',
         'Every file is a real recording, cut and cleaned here. **All are CC0** (public domain dedication): no attribution is required, '
         'and it is given below anyway. The packs were downloaded on 3.12.2026 and are not kept in the repo; to rebuild, unzip them and run the tool.', '',
         '## Packs', '']
    for k, v in PACKS.items():
        L.append('- **%s** by %s. Page: %s. Taken from: %s. Licence: %s.' % (v['name'], v['author'], v['page'], v['got'], LICENCE))
    L += ['', NOT_TAKEN, '', '## Files', '',
          '| File | Length | Size | Pack | Source file (sha-256, first 12) | Used for | Processing |', '|---|---|---|---|---|---|---|']
    for name, ms, size, pack, src, sha, use, proc in rows:
        L.append('| `%s` | %d ms | %.1f KB | %s | `%s` (`%s`) | %s | %s |' % (name, ms, size / 1024, PACKS[pack]['name'], src, sha, use, proc))
    total = sum(r[2] for r in rows)
    L += ['', 'Total: %d files, %.0f KB.' % (len(rows), total / 1024), '',
          '## Formats', '',
          'Ogg Opus, mono, 48 kHz: Android (`SoundPool`, `MediaPlayer`) and the web play it as is. iPhone does not play Ogg: the iOS build converts '
          'these files to CAF Opus or AAC (`afconvert`), the same sound. The prototype page carries AAC copies made from these files when it is built, '
          'so Safari plays them too.', '',
          '## What is not recorded', '',
          'The musical notes (the call, a clean hand, the win, the loss, the rejoin, the slap\'s warning) and the bowed bass of Assaf stay synthesised: '
          'no CC0 recording of a vibraphone or a bass was found. The lamp\'s chain at Assaf is synthesised too. See `casino/SOUND.md` for the full table '
          'and for what to buy to replace them.', '']
    open(os.path.join(OUT, 'SOURCES.md'), 'w', encoding='utf-8').write('\n'.join(L))


if __name__ == '__main__':
    if len(sys.argv) != 4: sys.exit(__doc__)
    main(dict(zip(('casino', 'impact', 'rpg'), sys.argv[1:])))
