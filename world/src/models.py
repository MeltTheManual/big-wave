"""Small own models (lofts and plates) with colours in the vertices: bird, boat, dolphin, houses, lifeguard tower, rocks, driftwood. Out: ../models/*.glb. Nose of moving things = +z."""
import numpy as np, os
from glb import write
O = os.path.dirname(os.path.abspath(__file__)) + '/../models/'; A = lambda *a: np.array(a, np.float64)
class M:
    def __init__(s): s.v, s.c, s.u, s.f = [], [], [], []; s.n = 0
    def add(s, v, f, c, u=None):
        v = np.asarray(v, float); s.v.append(v); s.c.append(np.broadcast_to(np.asarray(c, float), (len(v), 3)) if np.ndim(c) < 2 else np.asarray(c, float)); s.u.append(np.zeros((len(v), 2)) if u is None else np.asarray(u, float)); s.f.append(np.asarray(f) + s.n); s.n += len(v); return s
    def loft(s, rings, c, close=True, u=None):   # rings: k x n x 3
        r = np.asarray(rings, float); k, n = r.shape[:2]; f = []
        for i in range(k - 1):
            for j in range(n if close else n - 1): a = i * n + j; b = i * n + (j + 1) % n; f += [(a, b, b + n), (a, b + n, a + n)]
        c = np.asarray(c, float); c = np.repeat(c, n, 0) if c.ndim == 2 and len(c) == k else c; return s.add(r.reshape(-1, 3), f, c, u)
    def box(s, a, b, c, rot=0.):
        a, b = A(*a), A(*b); p = np.array([[(a, b)[i][0], (a, b)[j][1], (a, b)[k][2]] for i in (0, 1) for j in (0, 1) for k in (0, 1)]); q = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        for f in q: s.add(p[list(f)], [(0, 1, 2), (0, 2, 3)], c)
        return s
    def plate(s, p, c, u=None):   # both sides are drawn by the material
        n = len(p); return s.add(p, [(0, i, i + 1) for i in range(1, n - 1)], c, u)
    def save(s, name, smooth=True, more=()):
        L = []
        for nm, m in ((name, s), *more):
            v, c, u, f = np.concatenate(m.v), np.concatenate(m.c), np.concatenate(m.u), np.concatenate(m.f); g = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); N = np.zeros_like(v); [np.add.at(N, f[:, i], g) for i in range(3)]; N /= np.maximum(np.linalg.norm(N, axis=1), 1e-12)[:, None]
            L.append((nm, {'POSITION': v, 'NORMAL': N, 'TEXCOORD_0': u, 'COLOR_0': np.hstack([c, np.ones((len(c), 1))])}, f)); print(nm, len(f), 'triangles', v.min(0).round(2), v.max(0).round(2))
        write(O + name + '.glb', L)
def tube(P, R, n=8, sy=1.):   # rings around a path along z mostly
    P = np.asarray(P, float); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; r = []
    for p, t, q in zip(P, T, R): s = np.cross((0, 1, 0), t) if abs(t[1]) < .95 else A(1, 0, 0); s /= np.linalg.norm(s); u = np.cross(t, s); a = np.arange(n) / n * 2 * np.pi; r.append(p + q * (np.cos(a)[:, None] * s + sy * np.sin(a)[:, None] * u))
    return r
# --- birds: UV.x = how far out on the wing (sign = side), the shader bends the wing with it
def bird(name, span, body, dark, belly, tail, chord):
    m = M(); L = body; z = np.array([.5, .47, .40, .31, .22, .08, -.12, -.30, -.44, -.5]) * L; r = np.array([.004, .02, .05, .075, .07, .115, .13, .09, .04, .01]) * L; y = np.array([-.02, -.01, .01, .02, .015, 0, 0, .01, .02, .02]) * L; rg = tube(np.stack([0 * z, y, z], 1), r, 8, .9); a = np.arange(8) / 8 * 2 * np.pi; col = np.array([[belly if np.sin(t) < -.2 and 3 < i < 9 else dark for t in a] for i in range(10)], float).reshape(-1, 3); col[:16] = (.35, .25, .12) if name == 'tern' else (.22, .22, .22); m.loft(rg, col)
    for s in (-1, 1):
        X = np.array([.06, .2, .42, .66, .85, 1.]) * span / 2; le = np.array([.16, .25, .30, .14, -.04, -.26]) * chord * 2 + .12 * L; ch = np.array([1., .95, .8, .6, .38, .05]) * chord; yy = np.array([.05, .09, .12, .08, .03, -.01]) * chord * 2
        for i in range(5):
            p = [(s * X[i], yy[i], le[i]), (s * X[i + 1], yy[i + 1], le[i + 1]), (s * X[i + 1], yy[i + 1], le[i + 1] - ch[i + 1]), (s * X[i], yy[i] - .01, le[i] - ch[i])]; u = [(s * X[k] / (span / 2), 0) for k in (i, i + 1, i + 1, i)]; c0 = np.array(dark) * (1 - .1 * i) if name != 'tern' or i < 4 else A(.12, .12, .13); m.plate(p, np.array([c0, c0, c0 * .7, c0 * .75]), u)
        m.plate([(0, .01 * L, -.40 * L), (s * .06 * L, .01 * L, -.42 * L), (s * tail * .35 * L, .02 * L, (-.5 - tail) * L), (s * .02 * L, .01 * L, -.62 * L)], dark)
    m.save(name)
bird('frigate', 2.2, .95, (.020, .018, .020), (.030, .028, .030), .45, .24); bird('tern', .85, .36, (.55, .56, .58), (.80, .80, .78), .35, .10)
# --- sailing yacht, 12 m
m = M(); h = M(); zz = np.linspace(-1, 1, 15); W = 1.95 * np.maximum(1 - np.maximum(zz, -.2) ** 2 * 1.0, 0) ** .75 * np.where(zz < -.2, 1 - .32 * ((-.2 - zz) / .8) ** 2, 1); rg = []
for q, w in zip(zz, W): w = max(w, .03); sh = .95 + .28 * q * q + .15 * max(q, 0); z = q * 6 + (.5 * max(q, 0) ** 3); rg.append([(-w, sh, z), (-w * .95, .35, z * .985), (-w * .72, -.18, z * .95), (0, -.55, z * .9), (w * .72, -.18, z * .95), (w * .95, .35, z * .985), (w, sh, z)])
col = np.tile(A((.80, .80, .78), (.80, .80, .78), (.05, .08, .16), (.05, .08, .16), (.05, .08, .16), (.80, .80, .78), (.80, .80, .78)), (15, 1)); m.loft(rg, col, close=False); m.loft([[r[0], r[6]] for r in rg], (.50, .38, .24), close=False)
m.box((-.95, 1.0, -1.6), (.95, 1.62, 2.4), (.82, .82, .80)); m.box((-.97, 1.2, -1.2), (.97, 1.45, 1.9), (.03, .04, .05)); m.loft(tube([(0, 1, 1.2), (0, 9, 1.2), (0, 16.2, 1.15)], [.10, .085, .05], 6), (.75, .75, .75)); m.loft(tube([(0, 2.2, 1.1), (.55, 2.25, -4.6)], [.08, .06], 6), (.75, .75, .75))
def sail(a, b, t, belly, n=8):   # foot a -> b, head t
    a, b, t = map(np.array, (a, b, t)); r = []
    for i in range(n + 1): u = i / n; p, q = a + (t - a) * u, b + (t - b) * u; r.append([p + (q - p) * w + A(1, 0, .1) * belly * np.sin(np.pi * w ** .8) * np.sin(np.pi * min(.12 + u, 1)) for w in np.linspace(0, 1, 7)])
    return r
m.loft(sail((0, 2.4, 1.05), (.55, 2.4, -4.5), (0, 15.9, 1.0), .75), (.86, .85, .80), close=False); m.loft(sail((0, 1.5, 6.0), (.9, 1.7, .2), (0, 14.2, 1.3), .85), (.88, .87, .83), close=False); m.save('boat')
# --- dolphin, 2.4 m. UV.x = place along the body for the bend
m = M(); z = np.array([1.2, 1.12, .98, .92, .78, .55, .2, -.2, -.6, -.9, -1.1, -1.2]); r = np.array([.012, .04, .06, .12, .17, .215, .235, .205, .13, .07, .04, .02]); y = np.array([-.06, -.05, -.04, 0, .02, .02, .02, .02, .02, .02, .02, .02]); rg = tube(np.stack([0 * z, y, z], 1), r, 10, 1.05); a = np.arange(10) / 10 * 2 * np.pi; col = np.array([[(.42, .44, .46) if np.sin(t) < -.45 else ((.17, .19, .22) if np.sin(t) < .3 else (.075, .085, .10)) for t in a] for _ in z]).reshape(-1, 3); m.loft(rg, col, u=np.repeat(np.stack([z / 1.2, 0 * z], 1), 10, 0))
m.plate([(0, .24, .12), (0, .46, -.16), (0, .44, -.22), (0, .2, -.22)], (.07, .08, .09), [(0, 0)] * 4)
for s in (-1, 1): m.plate([(0, .02, -1.12), (s * .30, .02, -1.32), (s * .27, .02, -1.38), (0, .02, -1.24)], (.07, .08, .09), [(-1, 0)] * 4); m.plate([(s * .14, -.08, .55), (s * .42, -.24, .25), (s * .38, -.25, .2), (s * .15, -.09, .36)], (.08, .09, .1), [(.4, 0)] * 4)
m.save('dolphin')
# --- houses and tower
def house(m, x, z, w, d, h, wall, roof, stilts=1.2):
    for i in (-.45, .45):
        for j in (-.45, .45): m.box((x + i * w - .12, -.5, z + j * d - .12), (x + i * w + .12, stilts, z + j * d + .12), (.16, .12, .08))
    m.box((x - w / 2, stilts, z - d / 2), (x + w / 2, stilts + h, z + d / 2), wall); m.box((x - w / 2 - 1.4, stilts - .15, z - d / 2 - 2.2), (x + w / 2 + 1.4, stilts, z + d / 2), (.30, .22, .15)); y = stilts + h; e = 1.0; t = y + min(w, d) * .36; rw = max(w - d, 0) / 2 + .3
    p = [(x - w / 2 - e, y - .1, z - d / 2 - 2.4), (x + w / 2 + e, y - .1, z - d / 2 - 2.4), (x + w / 2 + e, y - .1, z + d / 2 + e), (x - w / 2 - e, y - .1, z + d / 2 + e), (x - rw, t, z - .4), (x + rw, t, z - .4)]
    for f in ((0, 1, 5, 4), (2, 3, 4, 5)): m.plate([p[i] for i in f], roof)
    for f in ((1, 2, 5), (3, 0, 4)): m.plate([p[i] for i in f], roof)
    for i in np.linspace(-.32, .32, 4): m.box((x + i * w - .45, stilts + .7, z - d / 2 - .04), (x + i * w + .45, stilts + 2.1, z - d / 2 + .02), (.04, .06, .07))
    for i in (-.5, 0, .5): m.box((x + i * (w + 2) - .08, stilts, z - d / 2 - 2.1), (x + i * (w + 2) + .08, y, z - d / 2 - 1.95), (.75, .74, .70))
m = M(); house(m, 0, 0, 10, 7, 2.8, (.62, .60, .54), (.10, .085, .075)); m.save('house_a'); m = M(); house(m, 0, 0, 8, 8, 2.7, (.20, .30, .30), (.30, .11, .06)); house(m, 7.5, 2.5, 5, 5, 2.4, (.22, .32, .32), (.30, .11, .06)); m.save('house_b')
m = M(); [m.loft(tube([(i * 1.5, -.5, j * 1.5), (i * 1.15, 2.6, j * 1.15)], [.09, .09], 5), (.55, .53, .48)) for i in (-1, 1) for j in (-1, 1)]; m.box((-1.7, 2.6, -2.4), (1.7, 2.75, 1.6), (.60, .58, .52)); m.box((-1.25, 2.75, -1.1), (1.25, 5.0, 1.25), (.75, .20, .05)); m.box((-1.0, 3.6, -1.15), (1.0, 4.6, -1.05), (.05, .07, .09)); m.plate([(-1.8, 5.0, -2.3), (1.8, 5.0, -2.3), (1.7, 5.5, 1.7), (-1.7, 5.5, 1.7)], (.78, .77, .74)); [m.box((s * 1.65 - .04, 2.75, -2.38), (s * 1.65 + .04, 3.7, -2.3), (.7, .69, .65)) for s in (-1, 1)]; m.box((-1.7, 3.62, -2.38), (1.7, 3.7, -2.3), (.7, .69, .65)); m.save('tower')
# --- rocks and driftwood
def ico(n):
    t = (1 + 5 ** .5) / 2; v = [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]; f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]; v = [np.array(p) / np.linalg.norm(p) for p in v]
    for _ in range(n):
        c = {}; g = []
        def mid(a, b):
            k = (min(a, b), max(a, b))
            if k not in c: p = v[a] + v[b]; v.append(p / np.linalg.norm(p)); c[k] = len(v) - 1
            return c[k]
        for a, b, d in f: x, y, z = mid(a, b), mid(b, d), mid(d, a); g += [(a, x, z), (b, y, x), (d, z, y), (x, y, z)]
        f = g
    return np.array(v), np.array(f)
v0, f0 = ico(3); R = np.random.default_rng(2)
for k in range(3):
    v = v0.copy()
    for _ in range(26): n = R.normal(size=3); n /= np.linalg.norm(n); d = R.uniform(.62, .95); s = np.maximum(v @ n - d, 0); v -= s[:, None] * n * .92     # flat broken faces
    q = np.zeros(len(v)); 
    for o in (2., 4.5, 10): w = R.normal(size=(3, 3)) * o; p = R.uniform(0, 6, 3); q += np.sin(v @ w + p).sum(1) / o
    v *= (1 + .10 * q)[:, None] * A(1.25, .8, 1.); c = A(.075, .066, .058) * (1 + .35 * q[:, None]) * (.65 + .45 * np.clip(v[:, 1:2] + .3, 0, 1)); m = M(); m.add(v, f0, np.clip(c, .01, 1)); m.save(f'rock_{k}')
m = M(); P = np.stack([np.linspace(-2.6, 2.6, 14), .2 + .25 * np.sin(np.linspace(0, 4, 14)), .3 * np.sin(np.linspace(0, 5, 14))], 1); m.loft(tube(P, np.linspace(.24, .07, 14) * (1 + .15 * np.sin(np.arange(14) * 2.2)), 7), (.40, .35, .29)); [m.loft(tube([P[i], P[i] + d, P[i] + 1.7 * d + A(0, .2, 0)], [.10, .07, .02], 5), (.42, .37, .31)) for i, d in ((4, A(.4, .7, .3)), (8, A(.5, .5, -.4)), (1, A(-.6, .4, .5)))]; m.save('driftwood')
