"""GULL (Blender): drone, 1.2 m. Three fans in rings (two in the gull wings, one in the tail), brow like a bird of prey, one eye. run.py blender machines/src/gull_build.py"""
import sys, os, math, numpy as np; H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); import hard as h; from hard import *
h.reset(); a = np.array
def spline(x, y, q): m = np.gradient(y, x); i = np.clip(np.searchsorted(x, q, 'right') - 1, 0, len(x) - 2); w = x[i + 1] - x[i]; t = (q - x[i]) / w; return y[i] * (2 * t ** 3 - 3 * t ** 2 + 1) + y[i + 1] * (3 * t ** 2 - 2 * t ** 3) + m[i] * w * (t ** 3 - 2 * t ** 2 + t) + m[i + 1] * w * (t ** 3 - t ** 2)
def sec(z, w, t, b, y=0.):   # cross-section with a hard side line
    P = [(0, t), (.42 * w, .95 * t), (.76 * w, .62 * t), (w, .06 * t), (.90 * w, -.34 * b), (.52 * w, -.90 * b), (0, -b)]; P = P + [(-x, q) for x, q in P[1:-1][::-1]]; return a([(x, q + y, z) for x, q in P])
def rnd(z, r, y=0., k=1.): L = sec(z, 1, 1, 1); d = np.arctan2(L[:, 1], L[:, 0]); return np.stack([np.cos(d) * r, np.sin(d) * r * k + y, 0 * d + z], 1)
# body: starts deep in the eye socket, comes out over the rim and runs to the tail
S = [rnd(.262, .040), rnd(.300, .043), rnd(.330, .047), rnd(.334, .052), sec(.318, .062, .058, .054), sec(.262, .080, .071, .064, .001), sec(.150, .094, .082, .076, .004), sec(.010, .090, .078, .068, .006), sec(-.120, .066, .060, .048, .010), sec(-.215, .040, .040, .030, .014), sec(-.262, .026, .028, .020, .016)]
V, F = loft(S); m = [RUBBER if i < 12 * 2 else GREY if i < 12 * 4 else SHELL for i in range(12 * 10)] + [RUBBER, METAL]; add('body', V, F, SHELL, .0035, 1, 24, mats=m)
V, F = lathe([(.0405, .300), (.0425, .336), (.0480, .3405), (.0545, .336), (.0575, .322), (.0560, .308)], (0, 0, 0), 'z', 22, True); add('body', V, F, METAL, .001, 1, 40)     # round rim of the eye
# belly plate and side plates (grey), air intakes
for s in (1, -1):
    P = a([[[s * (x0 + .0035), y, z] for x0, y, z in ((.0935 * k, .052 - .010 * i, zc), (.0965 * k, .008, zc), (.0880 * k, -.022, zc), (.058 * k, -.056, zc))] for i, (zc, k) in enumerate(((.232, .885), (.165, .99), (.080, 1.0), (.010, .965), (-.055, .87)))]); P = P if s < 0 else P[:, ::-1]; V, F = plate(P, .006); add('body', V, F, GREY, .0014, 1, 30)
    V, F = box((s * .064, .058, -.045), (.030, .016, .085), [[math.cos(s * -.6), -math.sin(s * -.6), 0], [math.sin(s * -.6), math.cos(s * -.6), 0], [0, 0, 1]]); add('body', V, F, RUBBER, .003, 1)
V, F = loft([a([(-.030, -.070, z), (.030, -.070, z), (.024, -.086 + d, z), (-.024, -.086 + d, z)]) for z, d in ((.205, .008), (.19, 0), (.03, 0), (.0, .012))]); add('body', V, F, GREY, .003, 1)
# muzzle under the head: tube with a ring of light
V, F = lathe([(.0125, .305), (.0165, .305), (.0195, .298), (.0195, .262), (.0175, .258), (.0175, .225), (.0215, .222), (.0215, .110), (.012, .090)], (0, -.094, 0), 'z', 14, caps=False); add('body', V, F, METAL, .001, 1, 40); V, F = lathe([(.0001, .272), (.0122, .272), (.0126, .3052)], (0, -.094, 0), 'z', 14, caps=False); add('body', V, [f[::-1] for f in F], RUBBER, flip=True); V, F = lathe([(.0182, .2575), (.0212, .2575), (.0212, .2265), (.0182, .2265)], (0, -.094, 0), 'z', 14, True); add('body', V, F, LIGHT)
# brow: thick visor, low in the middle, sharp corners - the angry look
nz, nx = 6, 7; P = np.zeros((nz, nx, 3))
for i in range(nz):
    t = i / (nz - 1); w = .034 + .052 * min(1, t * 1.9) ** .7 - .030 * max(t - .55, 0) ** 1.2 * 2
    for j in range(nx): q = j / (nx - 1) * 2 - 1; z = .392 - .30 * t - .085 * abs(q) ** 1.5 * (1 - t) ** 1.; top = np.interp(z, [.05, .15, .262, .318, .345, .40], [.086, .0905, .078, .059, .046, .014]); P[i, j] = (q * w, top + .008 - .046 * abs(q) ** 2.6 * (1 - .35 * (1 - t)) , z)
V, F = plate(P[:, ::-1], .007); add('brow', V, F, SHELL, .0022, 2, 28)
V, F = loft([a([(-.0035, y0, z), (.0035, y0, z), (.0015, y0 + e, z), (-.0015, y0 + e, z)]) for z, y0, e in ((.33, .058, .010), (.26, .082, .020), (.12, .094, .026), (.05, .090, .010))]); add('brow', V, F, ORANGE, .0008, 1)
# eye: ball with a flat front ring
V, F = lathe([(.0001, .334)] + [(.0405 * math.sin(t), .2935 + .0405 * math.cos(t)) for t in np.linspace(.22, 1.65, 6)], (0, 0, 0), 'z', 18); add('eye', V, F, LENS)
def ring(part, c, r, hh, n, light=True):
    k = r / .118; p = [(r, -hh), (r, hh * .45), (r * 1.05, hh * .95), (r * 1.11, hh * 1.08), (r * 1.18, hh * .62), (r * 1.185, -hh * .45), (r * 1.12, -hh * 1.05), (r * 1.04, -hh * 1.15)]; V, F = lathe(p, c, 'y', n, True); m = []
    for i in range(8): m += [METAL if i == 0 else GREY if i in (2, 3) else SHELL] * n
    add(part, V, F, SHELL, .0012, 1, 30, mats=m); V, F = lathe([(.0001, -.034 * k), (.014 * k, -.033 * k), (.024 * k, -.020 * k), (.026 * k, -.004 * k), (.024 * k, .002 * k), (.0001, .002 * k)], c, 'y', 12); add(part, V, F, METAL, .001, 1)
    for i in range(3): t = i * 2 * math.pi / 3 + .5; d = a([math.cos(t), 0, math.sin(t)]); e = a([-math.sin(t), 0, math.cos(t)]); V, F = loft([a(c) + d * q + a([0, -.016 * k, 0]) + o for q in (.020 * k, r * 1.02) for o in [np.stack([e * x * k + a([0, y * k, 0]) for x, y in ((.006, 0), (0, .010), (-.006, 0), (0, -.012))])]]); add(part, V, F, METAL)
def fan(part, c, r, n=5):
    V, F = lathe([(.0001, .024 * r / .115), (.012 * r / .115, .021 * r / .115), (.020 * r / .115, .006 * r / .115), (.021 * r / .115, -.002)], c, 'y', 12); add(part, V, F, BARE)
    for i in range(n):
        t0 = i * 2 * math.pi / n; S = []
        for q in (0., .35, .7, 1.): rr = .017 * r / .115 + (r * .975 - .017 * r / .115) * q; t = t0 + .30 * q * q; d = a([math.cos(t), 0, math.sin(t)]); e = a([-math.sin(t), 0, math.cos(t)]); pit = .75 - .48 * q; ch = r * (.30 + .16 * math.sin(q * 2.6)) ; f = foil(ch, .006 * (1.2 - .7 * q), 2); S.append(a(c) + d * rr + f[:, :1] * (e * math.cos(pit) + a([0, 1, 0]) * math.sin(pit)) + f[:, 1:] * (a([0, 1, 0]) * math.cos(pit) - e * math.sin(pit)))
        V, F = loft(S); add(part, V, F, RUBBER)
RC = a([.262, .082, .012]); R = .112
for s, w, f in ((1, 'wing_l', 'fan_l'), (-1, 'wing_r', 'fan_r')):
    q = a([s, 1, 1]); ring(w, RC * q, R, .023, 26); fan(f, RC * q + a([0, .004, 0]), R - .003)
    # shoulder: from the body up to the ring
    S = []
    for x, y, z, c, t in ((.052, .030, .030, .250, .050), (.095, .048, .026, .232, .040), (.135, .066, .018, .205, .031), (.160, .078, .013, .150, .024)): p = foil(c, t, 4, .004); S.append(np.stack([0 * p[:, 0] + x, p[:, 1] + y, p[:, 0] + z], 1) * q)
    V, F = loft(S); add(w, V, F, SHELL, .0018, 1, 34)
    # outer wing: down and back to a sharp tip, like a gull; front edge in one line with the shoulder
    S = []
    KN = a([(.366, .082, .004, .172, .024), (.405, .080, -.004, .168, .021), (.455, .068, -.030, .138, .016), (.510, .048, -.074, .100, .011), (.560, .024, -.128, .060, .007), (.602, .000, -.190, .016, .003)]); XS = a([.366, .395, .425, .455, .485, .508, .531, .556, .580, .602])
    for x, y, z, c, t in np.stack([XS] + [spline(KN[:, 0], KN[:, i], XS) for i in range(1, 5)], 1): p = foil(c, t, 3, .006); S.append(np.stack([0 * p[:, 0] + x, p[:, 1] + y, p[:, 0] + z], 1) * q)
    V, F = loft(S); m = [ORANGE if i // 6 == 5 else SHELL for i in range(6 * 9)] + [SHELL] * 2; add(w, V, F, SHELL, .0010, 1, 40, mats=m)
    P = a([[[x * s, y, z + d] for d in (.0035, -.0035)] for x, y, z in ((.385, .0985, .052), (.44, .0850, .021), (.50, .0610, -.030))]); V, F = plate(P if s < 0 else P[:, ::-1], .004); add(w, V, F, LIGHT)
    V, F = loft([a([(.262 * s + o, .056, .150 + .0), (.262 * s + o, .100, .146), (.262 * s + o, .098, .118), (.262 * s + o, .058, .118)]) for o in (-.020, .020)]); add(w, V, F, METAL, .003, 1)      # sensor box in front of the ring
# tail: thin arm, ring, two fins
V, F = loft([sec(-.225, .030, .031, .022, .015), sec(-.262, .027, .027, .020, .016), sec(-.300, .022, .022, .016, .018)]); add('tail', V, F, GREY, .002, 1); TC = a([0, .020, -.372]); ring('tail', TC, .066, .017, 20); fan('fan_b', TC + a([0, .003, 0]), .064, 4)
for s in (1, -1):
    S = []
    for k in (0, .5, 1.): p = foil(.085 * (1 - .55 * k), .009 * (1 - .5 * k), 3); S.append(np.stack([0 * p[:, 0] + s * (.074 + .046 * k), p[:, 1] * .6 + .020 + .070 * k, p[:, 0] - .385 - .075 * k], 1))
    V, F = loft(S); add('tail', V, F, SHELL, .0008, 1, 40, mats=[SHELL] * 6 + [ORANGE] * 6 + [SHELL] * 2)
h.finish('gull', os.path.dirname(H) + '/model/gull.glb', dict(body=(0, 0, 0), brow=(0, .07, .2), eye=(0, 0, .2935), wing_l=(.075, .04, .02), wing_r=(-.075, .04, .02), tail=(0, .016, -.24), fan_l=(RC + a([0, .004, 0])).tolist(), fan_r=((RC + a([0, .004, 0])) * a([-1, 1, 1])).tolist(), fan_b=(TC + a([0, .003, 0])).tolist()), 800, ('fan_l', 'fan_r', 'fan_b'), 1024, 16, scale=.12)
