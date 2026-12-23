"""Wind, edges biting, the lift humming overhead. All synthesised from track.npz, so every turn is heard on its frame.  python sound.py OUT.wav"""
import numpy as np, sys
from scipy.signal import butter, sosfilt
from scipy.io import wavfile
import terrain as T
from path import FPS, DUR, T0, T1, W, ski_su, run_xyz
SR = 48000; n = int(SR * DUR); t = np.arange(n) / SR; r = np.random.default_rng(1)
Q = np.load(T.D + '/track.npz'); tf = np.arange(len(Q['speed'])) / FPS
sp = np.interp(t, tf, Q['speed']); ds = np.interp(t, tf, np.linalg.norm(Q['eye'][:, 1] - Q['sk'][:, 1], axis=1))
ss = lambda a, b, x: (lambda q: q * q * (3 - 2 * q))(np.clip((x - a) / (b - a), 0, 1))
bp = lambda x, a, b: sosfilt(butter(2, [a, b], 'band', fs=SR, output='sos'), x)
def wind(seed):
    q = np.random.default_rng(seed).normal(size=n); g = 1 + .35 * np.sin(t * 2.1 + seed) * np.sin(t * .83)
    f = np.clip(sp / 70, .15, 1.6)
    return (bp(q, 90, 420) * 1.5 * f + bp(q, 420, 1500) * .9 * f ** 1.6 + bp(q, 1500, 5200) * .28 * f ** 2.2) * g
def edges(seed):
    q = np.random.default_rng(seed + 50).normal(size=n); a = np.abs(np.sin(W * t)) ** 1.8
    grit = .7 + .6 * np.abs(np.interp(t, np.arange(0, DUR, .011), np.random.default_rng(7).normal(size=len(np.arange(0, DUR, .011)))))
    near = np.clip(6 / np.maximum(ds, 4), 0, 1.2) ** 1.5
    return (bp(q, 700, 2600) * a + bp(q, 2600, 9000) * .8 * a ** 1.5 + bp(q, 200, 700) * .30) * grit * near * ss(T0 - 1.2, T0, t)
L = [wind(1) * .16 + edges(1) * .34, wind(2) * .16 + edges(1) * .24 + edges(2) * .10]
k = np.exp(-((t - 12.2) / .75) ** 2)                                        # passing under the rope
hum = (np.sin(2 * np.pi * (62 - 5 * np.tanh((t - 12.2) * 2)) * t) + .5 * np.sin(2 * np.pi * 124 * t)) * .05 + bp(r.normal(size=n), 300, 900) * .10
o = np.stack([L[0] + hum * k, L[1] + hum * k * .8], -1)
o *= (ss(0, .25, t) * (1 - ss(DUR - .7, DUR, t)))[:, None]
o = np.tanh(o / np.percentile(np.abs(o), 99.7) * .8) * .82
wavfile.write(sys.argv[1], SR, (o * 32767).astype(np.int16)); print('rms dB', 20 * np.log10(np.sqrt((o ** 2).mean())), 'peak', np.abs(o).max())
