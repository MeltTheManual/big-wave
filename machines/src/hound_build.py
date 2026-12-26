"""HOUND (Blender): gunboat, 14 m, water line at y = 0. A hunting dog: long nose, crouched cabin with a slit and one eye, ears laid back, strong hips over two water jets, mast like a tail. run.py blender machines/src/hound_build.py"""
import sys, os, math, numpy as np; H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); import hard as h; from hard import *
h.reset(); a = np.array; ss = lambda p, q, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - p) / (q - p), 0, 1))
def mono(x, y, q):
    x, y, q = map(lambda v: np.asarray(v, float), (x, y, q)); s = np.diff(y) / np.diff(x); m = np.r_[s[0], np.where(s[1:] * s[:-1] > 0, 2 * s[1:] * s[:-1] / np.where(np.abs(s[1:] + s[:-1]) < 1e-9, 1, s[1:] + s[:-1]), 0), s[-1]]; i = np.clip(np.searchsorted(x, q, 'right') - 1, 0, len(x) - 2); w = x[i + 1] - x[i]; t = (q - x[i]) / w; return y[i] * (2 * t ** 3 - 3 * t ** 2 + 1) + y[i + 1] * (3 * t ** 2 - 2 * t ** 3) + m[i] * w * (t ** 3 - 2 * t ** 2 + t) + m[i + 1] * w * (t ** 3 - t ** 2)
def rx(t): c, s = math.cos(t), math.sin(t); return a([[1, 0, 0], [0, c, -s], [0, s, c]])
def ry(t): c, s = math.cos(t), math.sin(t); return a([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rz(t): c, s = math.cos(t), math.sin(t); return a([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def sym(P): return P + [(-x, y) for x, y in P[1:-1][::-1]]
def at(P, z): return a([(x, y, z) for x, y in P])
# ---- hull
Z = [-6.8, -6.0, -4.5, -2.5, 0, 2, 3.8, 5.2, 6.3, 7.0, 7.25]
D = dict(k=[-.60, -.65, -.70, -.72, -.72, -.66, -.50, -.22, .15, .52, .70], xc=[1.45, 1.50, 1.55, 1.55, 1.50, 1.35, 1.05, .70, .36, .10, .03], yc=[-.18, -.20, -.20, -.18, -.12, -.02, .14, .34, .54, .70, .755], xk=[1.72, 1.84, 1.90, 1.84, 1.72, 1.55, 1.26, .90, .52, .18, .055], yk=[.40, .43, .46, .48, .50, .54, .60, .67, .75, .82, .84], xg=[1.50, 1.60, 1.64, 1.57, 1.45, 1.29, 1.04, .74, .42, .14, .04], yg=[1.02, 1.10, 1.18, 1.21, 1.19, 1.16, 1.12, 1.07, 1.01, .945, .915])
c = lambda n, z: float(mono(Z, D[n], z)); f1 = lambda z: min(1., c('xg', z) * 4)
def well(z): return -6.25 < z < -3.35
def hull(z, w=None):
    w = well(z) if w is None else w; k, xc, yc, xk, yk, xg, yg = (c(n, z) for n in ('k', 'xc', 'yc', 'xk', 'yk', 'xg', 'yg')); e = f1(z); xw = min(1.04, xg * .70); yb = .52 if w else yg - .025; cam = 0 if w else .055 * min(1, xg)
    P = [(0, k), (.36 * xc, k + .27 * (yc - k)), (.40 * xc, k + .24 * (yc - k)), (.70 * xc, k + .58 * (yc - k)), (.74 * xc, k + .55 * (yc - k)), (xc, yc), (xc + .07 * e, yc + .02), (xk, yk - .05), (xk + .02 * e, yk + .03), (xg + .03 * e, yg - .035), (xg - .015 * e, yg + .03 * e), (xg - .085 * e, yg + .03 * e), (xg - .11 * e, yg - .025), (xw, yg - .02 if w else yb), (xw - .005, yb + .001), (0, yb + cam)]; return at(sym(P), z)
st = [(-6.8, False), (-6.6, False), (-6.27, False), (-6.25, True)] + [(z, True) for z in np.linspace(-5.9, -3.7, 6)] + [(-3.35, True), (-3.33, False)] + [(z, False) for z in np.r_[np.linspace(-3.0, 4.4, 15), 4.9, 5.4, 5.9, 6.35, 6.7, 7.0, 7.17, 7.25]]
S = [hull(z, w) for z, w in st]; side = [GREY, GREY, GREY, GREY, GREY, RUBBER, SHELL, GREY, SHELL, METAL, METAL, METAL, SHELL, METAL, SHELL]; m = (side + side[::-1]) * (len(S) - 1) + [SHELL, SHELL]; add('hull', *loft(S), SHELL, .018, 2, 24, mats=m)
for s in (1, -1):
    # rubber guard along the widest line, spray rail, hips, exhaust
    zs = np.linspace(-6.7, 7.05, 34); add('hull', *tube([(s * (c('xk', z) + .035), c('yk', z) - .01, z) for z in zs], [.055 * min(1, (7.3 - z) * 1.5 + .25) for z in zs], 8), RUBBER)
    S = []
    for z, r, o in ((-6.62, .20, .02), (-6.45, .30, .06), (-5.6, .40, .12), (-4.4, .42, .13), (-3.3, .33, .06), (-2.5, .20, -.04), (-2.1, .08, -.12)): x = c('xk', z) - .16 + o; t = np.arange(8) / 8 * 2 * math.pi + math.pi / 8; S.append(np.stack([s * (x + r * .95 * np.cos(t)), c('yk', z) + .30 + r * 1.05 * np.sin(t), 0 * t + z], 1))
    add('hull', *loft(S), SHELL, .020, 2, 30)
    for i in range(5): z = -5.55 + .30 * i; add('hull', *box((s * (c('xk', z) + .365), c('yk', z) + .33, z), (.05, .30, .15), rz(-s * .12) @ ry(s * .35)), METAL, .010, 1)
    for y in (.50, .22): add('hull', *lathe([(.125, 0), (.14, -.06), (.13, -.16), (.10, -.17), (.095, -.05), (.02, -.02)], (s * 1.28, y + .28, -6.78), 'z', 14), METAL, .006, 1) if y > .4 else None
    # deck: slip-proof plates, hatches, cleats, vents
    for z0, z1, w0 in ((4.35, 5.5, .10), (-2.9, 1.2, 1.16)):
        n = 7; zz = np.linspace(z0, z1, n); P = a([[(s * x, c('yg', z) + .018, z) for x in ((w0, min(w0 + .42, c('xg', z) - .17)))] for z in zz]); add('hull', *plate(P if s < 0 else P[:, ::-1], .02), SEAT, .004, 1)
    for z in (5.6, 2.3, -3.0, -6.45): x = s * (c('xg', z) - .05); add('hull', *box((x, c('yg', z) + .075, z), (.05, .06, .07)), METAL, .008, 1); add('hull', *tube([(x, c('yg', z) + .11, z - .15), (x, c('yg', z) + .12, z), (x, c('yg', z) + .11, z + .15)], .022, 8), METAL)
    # water jets
    add('hull', *lathe([(.34, -6.74), (.36, -6.86), (.33, -6.97), (.285, -6.98), (.27, -6.86), (.05, -6.80)], (s * .62, -.10, 0), 'z', 24), METAL, .010, 2); add('nozzle_l' if s > 0 else 'nozzle_r', *lathe([(.275, -6.93), (.28, -7.02), (.225, -7.30), (.205, -7.31), (.19, -7.28), (.21, -7.05), (.03, -6.98)], (s * .62, -.10, 0), 'z', 24), BARE, .008, 2)
    add('hull', *box((s * .62, -.62, -7.0), (.95, .035, .60), rx(-.05)), METAL, .010, 1); add('hull', *box((s * 1.18, .66, -6.83), (.34, .09, .035)), LIGHT, .006, 1); add('hull', *tube([(s * 1.36, 1.02, -6.55), (s * 1.36, 1.30, -6.62), (s * 1.02, 1.30, -6.62), (s * 1.02, 1.02, -6.55)], .026, 8), METAL)
# the mouth: dark slot along the nose with orange teeth, chin plate
for s in (1, -1):
    P = a([[(s * (c('xk', z) * k + c('xg', z) * (1 - k) + .022), c('yk', z) * k + c('yg', z) * (1 - k), z) for k in (.62, .36)] for z in np.linspace(4.3, 6.85, 12)]); add('hull', *plate(P if s < 0 else P[:, ::-1], .03), RUBBER, .006, 1)
    for z in np.linspace(4.55, 6.55, 9): k0, k1 = .60, .40; P = a([[(s * (c('xk', q) * k + c('xg', q) * (1 - k) + .034), c('yk', q) * k + c('yg', q) * (1 - k), q) for k in (k0, k1)] for q in (z - .035, z + .075)]); add('hull', *plate(P if s < 0 else P[:, ::-1], .02), METAL, .005, 1)
add('hull', *loft([at(sym([(0, y1), (w, y1 - .03), (w * 1.1, (y0 + y1) / 2), (w * .7, y0), (0, y0 - .02)]), z) for z, w, y0, y1 in ((7.36, .05, .72, .90), (7.24, .12, .66, .93), (7.0, .24, .58, .88), (6.7, .33, .50, .80))]), METAL, .012, 2, 26)
# ---- cabin: jaw block, dark slit, visor that hangs over it, back
def blk(st, mats, part='hull', bev=.02): add(part, *loft([at(sym([(0, yb - .1), (wb, yb - .1), (wb, yb), (ws, ys), (wr, yr), (0, yr + cr)]), z) for z, wb, yb, ws, ys, wr, yr, cr in st]), SHELL, bev, 2, 22, mats=mats)
blk([(2.62, .30, 1.15, .28, 1.17, .22, 1.19, .01), (2.05, .82, 1.15, .78, 1.34, .62, 1.44, .02), (1.62, 1.06, 1.15, 1.02, 1.50, .92, 1.60, .02), (1.0, 1.14, 1.15, 1.09, 1.52, 1.0, 1.62, .02), (-1.5, 1.14, 1.15, 1.10, 1.52, 1.0, 1.62, .02), (-3.20, 1.06, 1.15, 1.02, 1.48, .94, 1.56, .02)], None)
blk([(1.42, .90, 1.60, .90, 1.70, .90, 1.86, 0), (1.2, .92, 1.60, .92, 1.70, .92, 1.86, 0), (.4, .92, 1.60, .92, 1.70, .92, 1.86, 0)], [RUBBER] * 100 if False else None)
V, F = loft([at(sym([(0, 1.58), (.905, 1.58), (.925, 1.74), (.90, 1.90), (0, 1.91)]), z) for z in (1.435, .3)]); add('hull', V, F, RUBBER)
def vis(z, w, y0, y1, ct, dip): return at(sym([(0, y0 - dip), (w * .55, y0 - dip * .35), (w * .96, y0), (w, y0 + .05), (w * .90, y0 + (y1 - y0) * .62), (w * .52, y1 - .015), (0, y1 + ct)]), z)
hz = a([(1.98, .50, 1.86, 1.90, .01, .10), (1.86, .80, 1.84, 1.93, .02, .09), (1.60, .98, 1.83, 2.02, .03, .06), (1.10, 1.06, 1.83, 2.18, .04, .02), (.40, 1.07, 1.80, 2.32, .05, 0), (-.60, 1.06, 1.68, 2.41, .05, 0), (-1.60, 1.04, 1.60, 2.40, .05, 0), (-2.50, 1.00, 1.56, 2.28, .04, 0), (-3.00, .95, 1.54, 2.08, .03, 0), (-3.24, .90, 1.52, 1.80, .02, 0)])
q = [RUBBER, RUBBER, SHELL, SHELL, SHELL, SHELL]; zz = np.r_[1.98, 1.90, 1.78, np.linspace(1.6, -2.9, 14), -3.12, -3.24]; add('hull', *loft([vis(z, *[float(mono(-hz[:, 0], hz[:, i], -z)) for i in range(1, 6)]) for z in zz]), SHELL, .020, 2, 22, mats=(q + q[::-1]) * (len(zz) - 1) + [SHELL, SHELL])
for s in (1, -1):
    # ears laid back, orange inside edge ; side intakes ; roof hatch rails
    S = []
    for k in np.linspace(0, 1, 5): cz, ch, th = .10 - 1.05 * k ** .8, 1.05 * (1 - k) ** .7 + .10, .13 * (1 - .7 * k); f = foil(ch, th, 5); S.append(np.stack([s * (.70 + .26 * k) + f[:, 1], 2.22 + .56 * k ** .9 + 0 * f[:, 0], f[:, 0] + cz - .35], 1))
    add('hull', *loft(S), SHELL, .008, 1, 34); add('hull', *box((s * .665, 2.42, -.25), (.03, .16, .52), rx(.30) @ rz(-s * .35)), ORANGE, .008, 1)
    for i in range(6): z = .55 - .36 * i; add('hull', *box((s * 1.075, 1.44, z), (.09, .20, .16), ry(s * .45)), METAL, .010, 1)
    add('hull', *box((s * 1.10, 1.70, -1.65), (.05, .22, 1.15), rz(s * .10)), GREY, .014, 2)
    add('hull', *lathe([(.16, -.50), (.185, -.46), (.185, -.12), (.17, -.10), (.17, .10), (.185, .12), (.185, .46), (.16, .50)], (s * 1.30, 1.42, -2.55), 'z', 16), GREY, .008, 1); [add('hull', *box((s * 1.30, 1.27, -2.55 + d), (.30, .10, .07)), METAL, .008, 1) for d in (-.28, .28)]   # raft drums
    add('hull', *tube([(s * .95, 1.95, -3.05), (s * 1.02, 1.62, -3.42), (s * 1.02, 1.22, -3.44)], .028, 8), METAL)
add('hull', *box((0, 2.475, -.95), (.62, .06, .70)), GREY, .018, 2); add('hull', *lathe([(.10, 0), (.12, .02), (.12, .05), (.03, .06)], (0, 2.50, -.95), 'y', 16), METAL, .005, 1)
# the eye: one lamp that slides in the slit
add('eye', *lathe([(.0001, .135), (.06, .125), (.105, .088), (.128, .02), (.128, -.02)], (0, 1.725, 1.50), 'z', 20, caps=False), LENS); add('lamp', *lathe([(.128, .00), (.135, .085), (.152, .095), (.166, .068), (.166, -.06), (.14, -.09)], (0, 1.725, 1.50), 'z', 20, closed=True), METAL, .006, 1)
# ---- engine bay: walls, hot heart, doors
add('hull', *box((0, .80, -3.44), (2.02, .58, .06)), METAL, .010, 1); add('hull', *box((0, .80, -6.16), (2.02, .58, .06)), METAL, .010, 1)
add('engine', *lathe([(.30, -5.75), (.38, -5.68), (.38, -5.35), (.33, -5.32), (.33, -4.20), (.38, -4.17), (.38, -3.88), (.30, -3.80)], (0, .84, 0), 'z', 18), METAL, .012, 1)
for i in range(6): z = -5.20 + .185 * i; add('engine', *lathe([(.335, -.045), (.352, -.03), (.352, .03), (.335, .045)], (0, .84, z), 'z', 18, closed=True), LIGHT)
for s in (1, -1):
    add('engine', *tube([(s * .62, .66, z) for z in np.linspace(-5.7, -3.75, 8)], .10, 10), METAL); add('engine', *box((s * .82, .72, -4.75), (.20, .34, 1.7)), GREY, .02, 1)
    for i in range(6): z = -5.45 + .29 * i; add('engine', *tube([(s * .33, .90, z), (s * .46, .98, z), (s * .58, .88, z), (s * .62, .70, z)], .040, 8), BARE)
    for i in range(3): add('engine', *box((s * .70, .905, -5.3 + .55 * i), (.10, .02, .30)), LIGHT, .004, 1)
    P = a([[(s * x, y, z) for x, y in ((1.055, 1.205), (.80, 1.315), (.44, 1.385), (.012, 1.42))] for z in np.linspace(-6.20, -3.38, 5)]); add('cover_l' if s > 0 else 'cover_r', *plate(P if s < 0 else P[:, ::-1], .055), SHELL, .014, 2, 24)
    for i in range(5): z = -5.70 + .46 * i; add('cover_l' if s > 0 else 'cover_r', *box((s * .60, 1.375, z), (.44, .05, .16), rz(-s * .20) @ rx(.25)), METAL, .010, 1)
    add('cover_l' if s > 0 else 'cover_r', *box((s * .13, 1.43, -4.8), (.07, .03, 1.9), rz(-s * .08)), ORANGE, .006, 1); [add('cover_l' if s > 0 else 'cover_r', *tube([(s * 1.06, 1.20, z - .10), (s * 1.06, 1.20, z + .10)], .032, 8), METAL) for z in (-5.8, -4.8, -3.8)]
# ---- mast: raked back like a tail, arms, lamps, drum that turns
M0, M1 = a([0, 2.30, -2.35]), a([0, 4.35, -3.55]); add('mast', *loft([np.stack([a([.16, .16, -.16, -.16]) * q, a([0] * 4) + p[1], a([.24, -.24, -.24, .24]) * q + p[2]], 1) for p, q in ((M0, 1.), (M0 * .55 + M1 * .45, .72), (M1, .42))]), SHELL, .016, 2)
for s in (1, -1): add('mast', *tube([(s * .62, 2.32, -2.05), (s * .30, 3.15, -2.80), (s * .06, 3.72, -3.16)], .030, 8), METAL); add('mast', *tube([(s * .02, 3.80, -3.22), (s * .55, 3.86, -3.36), (s * .80, 3.95, -3.46)], .028, 8), METAL); add('mast', *box((s * .80, 4.03, -3.46), (.10, .12, .10)), LIGHT, .012, 1); add('mast', *tube([(s * .55, 3.87, -3.36), (s * .57, 5.1, -3.95), (s * .59, 6.1, -4.75)], [.014, .009, .004], 6), RUBBER)
add('mast', *box((0, 3.30, -2.72), (.34, .13, .09), rx(-.5)), LIGHT, .010, 1); add('mast', *lathe([(.17, 0), (.20, .03), (.20, .20), (.17, .24), (.03, .25)], (0, 2.44, -1.72), 'y', 18), GREY, .008, 1); add('mast', *lathe([(.05, 4.33), (.075, 4.36), (.075, 4.46), (.05, 4.50)], (0, 0, -3.55), 'y', 14), LIGHT, .006, 1); add('radar', *box((0, 2.80, -1.72), (1.05, .10, .13)), GREY, .020, 2); add('radar', *lathe([(.05, 2.66), (.05, 2.78)], (0, 0, -1.72), 'y', 10), METAL)
# ---- turret on the nose
TC = a([0, 1.20, 3.35]); add('hull', *lathe([(.80, 1.10), (.80, 1.20), (.74, 1.235), (.20, 1.24)], (0, 0, 3.35), 'y', 32), METAL, .010, 1); add('turret', *lathe([(.665, 1.243), (.69, 1.25), (.69, 1.275), (.665, 1.28)], (0, 0, 3.35), 'y', 32, closed=True), LIGHT)
S = []
for z, w, y0, y1, k in ((.74, .20, 1.36, 1.46, .8), (.55, .42, 1.30, 1.60, .75), (.20, .58, 1.28, 1.75, .70), (-.25, .62, 1.28, 1.79, .68), (-.62, .54, 1.29, 1.74, .66), (-.86, .38, 1.33, 1.62, .7)): S.append(at(sym([(0, y0), (w * .82, y0), (w, y0 + (y1 - y0) * .32), (w * k, y1 - .01), (0, y1 + .015)]), z + 3.35))
q = [METAL, METAL, SHELL, SHELL]; add('turret', *loft(S), SHELL, .016, 2, 24, mats=(q + q[::-1]) * 5 + [SHELL] * 2)
for s in (1, -1): add('turret', *box((s * .335, 1.55, 3.98), (.16, .20, .26), rx(-.10)), GREY, .018, 2); add('turret', *box((s * .50, 1.66, 3.28), (.10, .10, .52), rz(s * .55)), GREY, .014, 1); add('turret', *box((s * .30, 1.80, 3.0), (.10, .05, .34)), METAL, .010, 1)
add('turret', *box((.26, 1.875, 3.45), (.17, .16, .26)), GREY, .018, 2); add('turret', *lathe([(.0001, .035), (.045, .02), (.055, -.02)], (.26, 1.875, 3.59), 'z', 12, caps=False), LIGHT)
GP = a([0, 1.56, 3.80]); add('gun', *box((0, 1.56, 4.02), (.38, .28, .62)), METAL, .025, 2); add('gun', *lathe([(.10, 4.28), (.125, 4.32), (.125, 4.92), (.105, 4.97), (.085, 4.97)], (0, 1.56, 0), 'z', 16, caps=False), SHELL, .008, 1); [add('gun', *lathe([(.127, z), (.140, z + .015), (.140, z + .055), (.127, z + .07)], (0, 1.56, 0), 'z', 16, closed=True), METAL) for z in (4.40, 4.56, 4.72)]
add('barrel', *lathe([(.062, 4.30), (.062, 6.05), (.058, 6.08), (.100, 6.10), (.104, 6.14), (.104, 6.46), (.094, 6.50), (.046, 6.50), (.046, 6.10)], (0, 1.56, 0), 'z', 16, caps=False), METAL, .005, 1, 40); add('barrel', *lathe([(.0001, 6.20), (.046, 6.20), (.046, 6.48)], (0, 1.56, 0), 'z', 14, caps=False), RUBBER, flip=True); [add('barrel', *box((s * .10, 1.56, 6.30 + d), (.022, .10, .045)), RUBBER) for s in (1, -1) for d in (-.09, .0, .09)]
if '--grey' in sys.argv: pass
h.finish('hound', os.path.dirname(H) + '/model/hound.glb', dict(hull=(0, 0, 0), turret=TC.tolist(), gun=GP.tolist(), barrel=GP.tolist(), cover_l=(1.06, 1.20, -4.8), cover_r=(-1.06, 1.20, -4.8), engine=(0, .84, -4.75), mast=M0.tolist(), radar=(0, 2.70, -1.72), nozzle_l=(.62, -.10, -6.95), nozzle_r=(-.62, -.10, -6.95), eye=(0, 1.725, 1.50), lamp=(0, 1.725, 1.50)), 4000, ('nozzle_l', 'nozzle_r', 'cover_l', 'cover_r', 'barrel', 'eye'), 2048, 8, island=.0022, scale=1.3)
