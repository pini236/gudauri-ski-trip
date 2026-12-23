"""Every pose once, in parallel, to numpy files."""
import numpy as np, sys, os
from multiprocessing import Pool
import skier as K
from path import FPS, TURN
import terrain as T
N = int(FPS * TURN)


def one(a):
    name, kw, h, seed = a
    J = K.pose(**kw)
    sit = kw.get('sit', False)
    out = {}
    for k, (v, f) in K.body(J, h, seed, sit, not sit).items():
        out['v_' + k], out['t_' + k] = v.astype('f4'), f.astype('i4')
    for k, B in K.kit(J, sit).items():
        v, f, _ = B.arrays()
        out['v_' + k] = v.astype('f4')
        for g in f: out[('q_' if g.shape[1] == 4 else 't_') + k] = g.astype('i4')
    np.savez(f'{T.D}/people/{name}.npz', **out)


if __name__ == '__main__':
    os.makedirs(T.D + '/people', exist_ok=True)
    J = [(f'hero{i:03d}', dict(phase=2 * np.pi * i / N, lean=.78), .0105, 0) for i in range(N)]
    J += [(f'ext{i}', dict(phase=2 * np.pi * i / 8, lean=.5, amp=.8), .017, 3 + i) for i in range(8)]
    J += [(f'sit{i}', dict(phase=0., sit=True), .016, 20 + i) for i in range(3)]
    J += [(f'stand{i}', dict(phase=.6 * i, amp=.12), .017, 30 + i) for i in range(3)]
    J = [j for j in J if not os.path.exists(f'{T.D}/people/{j[0]}.npz')]
    with Pool(4) as p:
        for i, _ in enumerate(p.imap_unordered(one, J)): pass
    print('people', len(J))
