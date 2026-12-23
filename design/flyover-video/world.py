"""Builds everything in Blender. True scale, metres, x east, y north, heights above sea level minus 2000."""
import numpy as np, bpy, os, glob
from lib import *
import terrain as T, props as P, skier as K
import lib
OZ = 2000.
O = np.array([-85., -3950., OZ])                              # scene origin on the run: far from zero, 32 bit floats lose the finest snow relief
SUN_AZ, SUN_EL = np.radians(90 - 231), np.radians(12.)      # compass 231, a late January afternoon


def snow_material():
    m, t = material('snow')
    if not t: return m
    s, u, g = t.attr('s'), t.attr('u'), t.attr('g')
    bare, tree = t.attr('bare'), t.attr('tree')
    cam = t.n('ShaderNodeCameraData').outputs['View Distance']
    img = bpy.data.images.load(T.D + '/tracks.png'); img.colorspace_settings.name = 'Non-Color'
    tx = t.n('ShaderNodeTexImage', {0: t.vec(t.m('ADD', t.m('DIVIDE', u, 60.), .5), t.m('DIVIDE', s, float(T.LEN)))}, interpolation='Cubic', extension='EXTEND')
    tx.image = img
    h = tx.outputs[0]
    pos = t.pos
    flat = t.rng(t.m('ABSOLUTE', t.m('SUBTRACT', h, .5)), .012, .05, 1., 0.)
    near = t.rng(cam, 5., 24., 1., 0.)
    wob = t.m('MULTIPLY', t.noise(pos, .12, 2), .5)
    cord = t.m('MULTIPLY', t.m('SINE', t.m('MULTIPLY', t.m('ADD', u, wob), 2 * np.pi / .045)), t.m('MULTIPLY', t.m('MULTIPLY', flat, g), near))
    passes = t.m('MULTIPLY', t.m('SMOOTH_MIN', t.m('PINGPONG', t.m('ADD', u, wob), 2.4), .16, .05), g)       # seams between machine passes
    crumb = t.m('MULTIPLY', t.noise(pos, 26., 5, .72), t.m('ADD', t.m('MULTIPLY', g, .55), .45))
    chunk = t.m('MULTIPLY', t.rng(t.noise(pos, 5.5, 4, .6), .56, .72), t.m('MULTIPLY', t.m('SUBTRACT', 1., flat), g))
    x, y, z = t.xyz(pos)
    wind = t.noise(t.vec(t.m('MULTIPLY', t.m('ADD', x, y), .55), t.m('MULTIPLY', t.m('SUBTRACT', y, x), 1.9), 0.), 1.2, 6, .62, .6)
    H = t.m('MULTIPLY', t.m('SUBTRACT', h, .5), .24)
    H = t.m('ADD', H, t.m('MULTIPLY', cord, .0026))
    H = t.m('ADD', H, t.m('MULTIPLY', passes, .10))
    H = t.m('ADD', H, t.m('MULTIPLY', crumb, .034))
    H = t.m('ADD', H, t.m('MULTIPLY', chunk, .05))
    H = t.m('ADD', H, t.m('MULTIPLY', wind, t.m('MULTIPLY', t.m('SUBTRACT', 1., g), .24)))
    b = t.bump(H, 1., .85)
    big = t.noise(pos, .012, 5, .6)
    col = t.mix(big, (.86, .89, .935), (.93, .945, .965))
    col = t.mix(t.m('MULTIPLY', t.rng(h, .47, .38), .35), col, (.72, .80, .90))
    # rock and forest where the satellite saw them in winter; the edge is broken up below its 10 m pixels
    brk = t.m('ADD', t.m('MULTIPLY', t.noise(pos, .06, 8, .68), .8), t.m('MULTIPLY', t.noise(pos, .5, 5, .7), .35))
    k = t.rng(t.m('ADD', bare, t.m('SUBTRACT', brk, .58)), .46, .62)
    rock = t.mix(t.noise(pos, .11, 8, .7), (.060, .052, .046), (.20, .18, .16))
    wood = t.mix(t.noise(pos, .22, 6, .75), (.020, .021, .017), (.115, .098, .080))
    dark = t.mix(t.rng(tree, .2, .6), rock, wood)
    dark = t.mix(t.rng(t.noise(pos, .16, 6, .7), .60, .72), dark, (.78, .82, .87))
    col = t.mix(k, col, dark)
    bs = t.n('ShaderNodeBsdfPrincipled', {'Base Color': col, 'Roughness': t.m('ADD', .48, t.m('MULTIPLY', k, .4)), 'Normal': b, 'Specular IOR Level': .32})
    t.out(bs.outputs[0])
    return m


def land(name, x, y, near, mat, keep=None, zfun=None, drop=0.):
    X, Y = np.meshgrid(x, y, indexing='ij')
    if zfun is None:
        z, g, s, u, bare = T.height(X, Y, near, True)
        tree = T.samp(T.TREE, X, Y)
    else:
        z = zfun(X, Y); g = s = u = tree = np.zeros_like(z); bare = np.zeros_like(z)
        gx, gy = np.gradient(z, x, y); bare = ss(.42, .75, np.hypot(gx, gy)) * .8 + ss(1750, 1350, z) * .7; tree = ss(2000, 1700, z)
    f = grid_faces(len(x), len(y))
    if keep is not None:
        c = np.stack([X, Y], -1).reshape(-1, 2)[f].mean(1); f = f[keep(c)]
    A = dict(g=g.ravel(), s=s.ravel(), u=np.clip(u, -500, 500).ravel(), bare=bare.ravel(), tree=tree.ravel())
    return obj(mesh(name, np.stack([X - O[0], Y - O[1], z - OZ - drop], -1).reshape(-1, 3), f, [mat], A, smooth=True))


def people(name, mats):
    q = np.load(f'{T.D}/people/{name}.npz'); v, tri, quad, mt, mq, n, ml = [], [], [], [], [], 0, []
    for k in [i[2:] for i in q.files if i.startswith('v_')]:
        for p, L, M in (('t_', tri, mt), ('q_', quad, mq)):
            if p + k in q: L.append(q[p + k] + n); M.append(np.full(len(q[p + k]), len(ml)))
        v.append(q['v_' + k]); n += len(v[-1]); ml.append(mats[k])
    fs = [np.concatenate(tri)] + ([np.concatenate(quad)] if quad else [])
    return mesh(name, np.concatenate(v), fs, ml, mat_index=np.concatenate(mt + mq), smooth=True)


def frame(o, p, f, n, fr=None):
    p = p - O; f = unit(f); s = unit(np.cross(n, f)); u = np.cross(f, s)
    M = Matrix(np.array([[f[0], s[0], u[0], p[0]], [f[1], s[1], u[1], p[1]], [f[2], s[2], u[2], p[2]], [0, 0, 0, 1]]).tolist())
    o.location, o.rotation_quaternion = M.to_translation(), M.to_quaternion()
    if fr is not None:
        o.keyframe_insert('location', frame=fr); o.keyframe_insert('rotation_quaternion', frame=fr)


def scene(spp, w, h):
    lib._tree = None
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; r, c = sc.render, sc.cycles
    r.engine, c.device, c.samples = 'CYCLES', 'CPU', spp
    c.use_adaptive_sampling, c.adaptive_threshold, c.adaptive_min_samples = True, .03, 12
    c.use_denoising, c.denoiser, c.denoising_input_passes, c.denoising_prefilter = True, 'OPENIMAGEDENOISE', 'RGB_ALBEDO_NORMAL', 'FAST'
    c.max_bounces, c.diffuse_bounces, c.glossy_bounces, c.transmission_bounces, c.transparent_max_bounces, c.volume_bounces = 3, 2, 2, 2, 8, 0
    c.caustics_reflective = c.caustics_refractive = False; c.sample_clamp_indirect, c.blur_glossy = 5, .5
    r.resolution_x, r.resolution_y, r.resolution_percentage = w, h, 100
    r.use_persistent_data = True; r.use_motion_blur, r.motion_blur_shutter, r.motion_blur_position = True, .5, 'CENTER'
    r.fps = 24; r.threads_mode = 'AUTO'
    v = sc.view_layers[0]; v.use_pass_z = True; v.use_pass_diffuse_color = True
    f = r.image_settings
    if hasattr(f, 'media_type'): f.media_type = 'MULTI_LAYER_IMAGE'
    f.file_format, f.color_depth, f.exr_codec = 'OPEN_EXR_MULTILAYER', '16', 'DWAA'
    r.use_file_extension = False
    return sc


class World:
    def __init__(s, spp=40, w=1080, h=1920):
        s.sc = scene(spp, w, h)
        s.T = dict(np.load(T.D + '/track.npz'))
        sky(SUN_AZ, SUN_EL, 4.4, .095, color=(1., .80, .60), haze=1.0, clouds=.42, cloud_col=(6, 5.9, 5.9))
        m = snow_material()
        nx, ny = (-420., 700.), (-4560., -3120.)
        inn = lambda c, b=3.: (c[:, 0] > nx[0] + b) & (c[:, 0] < nx[1] - b) & (c[:, 1] > ny[0] + b) & (c[:, 1] < ny[1] - b)
        cor = np.abs(T.su(*np.meshgrid(np.arange(*nx, 10.), np.arange(*ny, 10.), indexing='ij'))[1])
        near = lambda c: cor[np.clip(((c[:, 0] - nx[0]) / 10).astype(int), 0, cor.shape[0] - 1), np.clip(((c[:, 1] - ny[0]) / 10).astype(int), 0, cor.shape[1] - 1)] < 60
        land('run', np.arange(nx[0], nx[1] + .1, .6), np.arange(ny[0], ny[1] + .1, .6), True, m, near)
        land('around', np.arange(nx[0], nx[1] + .1, 2.), np.arange(ny[0], ny[1] + .1, 2.), True, m, drop=0.0, keep=lambda c: ~near(c))
        mx, my = (-3000., 3000.), (-7500., -500.)
        land('mid', np.arange(mx[0], mx[1] + 1, 8.), np.arange(my[0], my[1] + 1, 8.), False, m, lambda c: ~inn(c, 0))
        land('block', np.arange(-8900, 8900, 20.), np.arange(-11900, 7900, 20.), False, m, lambda c: ~((np.abs(c[:, 0]) < 2990) & (c[:, 1] > -7490) & (c[:, 1] < -510)), drop=1.)
        land('horizon', np.arange(-39000, 39000, 110.), np.arange(-54000, 12000, 110.), False, m, lambda c: ~((np.abs(c[:, 0]) < 8700) & (c[:, 1] > -11700) & (c[:, 1] < 7700)), T.far_height, 6.)
        s.trees()
        s.mt = [K.mats(i) for i in range(len(K.KITS))]
        L = P.Lift(); s.lift = L; L.o.location = -O
        L.chairs([people(f'sit{i % 3}', s.mt[i]) for i in range(7)])
        az = np.arctan2(P.LE[1], P.LE[0])
        for d, sg in ((-4., 1), (P.LL + 4, -1)):
            q = P.LIFT[0] + P.LE * d; P.station((q[0] - O[0], q[1] - O[1], float(T.height(*q)) - OZ), az)
        g = xy_([42.471146, 44.492189]); P.station((g[0] - O[0], g[1] - O[1], float(T.height(*g)) - OZ), np.radians(88))
        n0 = set(bpy.data.objects)
        D, lat = P.village(); P.cars_and_lamps(D, lat); P.markers()
        for o in set(bpy.data.objects) - n0: o.location = Vector(o.location) - Vector(O)
        s.crowd()
        s.hero = bpy.data.objects.new('hero', people('hero000', s.mt[0])); s.sc.collection.objects.link(s.hero); s.hero.rotation_mode = 'QUATERNION'; s.hero.cycles.use_motion_blur = True
        c = bpy.data.cameras.new('eye'); s.cam = obj(c, 'eye', blur=True); s.cam.rotation_mode = 'QUATERNION'; s.sc.camera = s.cam
        c.sensor_fit, c.sensor_width, c.angle_x, c.clip_start, c.clip_end = 'HORIZONTAL', 36, np.radians(60), .1, 90000
        s.heromesh = None

    def trees(s):
        """The gorge forest: bare and conifer crowns where the satellite shows winter trees."""
        r = np.random.default_rng(2)
        n = 420000; x, y = r.uniform(-4500, 5200, n), r.uniform(-11000, -3000, n)
        k = r.random(n) < T.samp(T.TREE, x, y) * .8; x, y = x[k], y[k]
        M = []
        for i in range(5):
            B = Build(); con = i < 2; mt = plain('con' if con else 'dec', (.012, .022, .014) if con else (.075, .060, .048), .95, .3, .5)
            if con:
                for z0, w in ((.12, .24), (.34, .19), (.55, .135), (.75, .08)): B.lathe([(w, z0), (w * .55, z0 + .12), (.01, z0 + .28)], 7, start=i + z0 * 9)
            else:
                for _ in range(26):
                    a, e = r.uniform(0, 6.28), r.uniform(.25, 1.0); d = np.array([np.cos(a) * .34 * e, np.sin(a) * .34 * e, r.uniform(.55, 1.)])
                    B.tube([[0, 0, .1], d * [.35, .35, .55], d], [.022, .013, .005], 3)
            M.append(B.mesh(f'tr{i}', [mt]))
        z = T.height(x, y, False) - OZ
        scatter('forest', M, np.stack([x - O[0], y - O[1], z - .3], -1), r.uniform(0, 6.28, len(x)), r.uniform(7, 15, len(x)), np.where(r.random(len(x)) < .22, r.integers(0, 2, len(x)), r.integers(2, 5, len(x))))
        print('@@ trees', len(x), flush=True)

    def crowd(s):
        r = np.random.default_rng(12)
        s.sk = []
        me = {(i, k): None for i in range(8) for k in range(1, 7)}
        for i in range(8):
            for k in range(1, 7): me[i, k] = people(f'ext{i}', s.mt[k])
        s.me = me
        for i in range(44):
            o = obj(me[0, 1], f'sk{i}', blur=True); o.rotation_mode = 'QUATERNION'
            s.sk.append((o, r.uniform(560, 1420), r.uniform(5.5, 10.), r.uniform(-11, 11), r.uniform(1., 3.), r.uniform(2.6, 4.4), r.uniform(0, 6.28), int(r.integers(1, 7))))
        st = [people(f'stand{i % 3}', s.mt[1 + i % 6]) for i in range(6)]
        for i in range(60):
            c = P.LIFT[0] + r.normal(0, 13, 2) + [6, 4]; a = r.uniform(0, 6.28)
            o = obj(st[r.integers(6)], f'st{i}'); o.rotation_mode = 'QUATERNION'
            frame(o, np.array([*c, float(T.height(*c))]), np.array([np.cos(a), np.sin(a), 0]), np.array([0, 0, 1.]))

    def set(s, i):
        from path import run_xyz, skier as sk, FPS, TURN
        Q = s.T; t = i / FPS; sc = s.sc
        s.cam.animation_data_clear(); s.hero.animation_data_clear()
        for j, u in enumerate((-.25, 0, .25)):
            f, up = Q['look'][i, j], Q['up'][i, j]; r = np.cross(f, up)
            q = Matrix(np.stack([r, up, -f], 1).tolist()).to_quaternion()
            if j and q.dot(q0) < 0: q.negate()
            q0 = q; e = Q['eye'][i, j]
            s.cam.location, s.cam.rotation_quaternion = tuple(e - O), q
            s.cam.keyframe_insert('location', frame=i + u); s.cam.keyframe_insert('rotation_quaternion', frame=i + u)
            frame(s.hero, Q['sk'][i, j], Q['sf'][i, j], Q['sn'][i, j], i + u)
        N = int(FPS * TURN); k = int(round(Q['phase'][i] / (2 * np.pi) * N)) % N
        old = s.heromesh; s.heromesh = people(f'hero{k:03d}', s.mt[0]); s.hero.data = s.heromesh
        if old: bpy.data.meshes.remove(old)
        s.lift.set(t, i)
        _, S0, V, C, A_, TT, PH, _ = [np.array(q) if j else q for j, q in enumerate(zip(*s.sk))]
        tt = t + np.array([[-.25, 0], [.25, 0]])[:, :, None] / FPS + np.array([0, .05])[None, :, None]
        PP = run_xyz(S0 + V * (tt - 10), C + A_ * np.sin(2 * np.pi / TT * tt + PH))
        for m, (o, s0, v, c, A, Tt, ph, kit) in enumerate(s.sk):
            w = 2 * np.pi / Tt; o.animation_data_clear()
            for j, u in enumerate((-.25, .25)):
                p = PP[j, :, m]; f = unit(p[1] - p[0])
                n = unit(np.array([0, 0, 1.]) - f * f[2]); frame(o, p[0], f, n, i + u)
            o.data = s.me[int(round(((w * t + ph + np.pi) % (2 * np.pi)) / (2 * np.pi) * 8)) % 8, kit]
        sc.cycles.seed = i * 7 + 1; sc.frame_set(i)

    def shoot(s, i, path):
        s.set(i); s.sc.render.filepath = path + '.part'; bpy.ops.render.render(write_still=True); os.replace(path + '.part', path)


from geo import xy as xy_
