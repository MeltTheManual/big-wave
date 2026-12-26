"""HARVESTER (Blender): factory ship, 180 m, bow = +Z (z = +88 mouth), stern z = -88, water line y = 0. A tunnel goes through it. Black ribs, organ pipes, cranes, pipes that drink the sea.
Surfaces use repeating pictures: slot 0 = hull steel (16 m), slot 1 = trim sheet (rows, see ship_tex.py). COLOR: r = light section, g = shade, b = 1 in the tunnel. run.py blender machines/src/harvester_build.py"""
import bpy, bmesh, sys, os, math, json, time, numpy as np
H = os.path.dirname(os.path.abspath(__file__)); W = H + '/work/'; OUT = os.path.dirname(H) + '/model/'; a = np.array; t0 = time.time(); EDGE = [0, .125, .1875, .3125, .4375, .5, .625, 1.]; pi = math.pi
B = lambda v: np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1); lerp = lambda p, q, t: p + (q - p) * t; ss = lambda p, q, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - p) / (q - p), 0, 1))
PARTS = {}; PRE = ''; Q = 1; LAMPS = []; FALLS = []
def put(part, V, F, UV, mt):
    V = np.asarray(V, float); vol = sum(float(np.dot(V[f[0]], np.cross(V[f[i]], V[f[i + 1]]))) for f in F for i in range(1, len(f) - 1))
    if vol < 0: F = [f[::-1] for f in F]; UV = [u[::-1] for u in UV]
    P = PARTS.setdefault(PRE + part, dict(V=[], F=[], UV=[], M=[], n=0)); P['V'].append(V); P['F'] += [tuple(int(i) + P['n'] for i in f) for f in F]; P['UV'] += UV; P['M'] += [mt] * len(F) if isinstance(mt, int) else mt; P['n'] += len(V)
def rv(row, t): lo, hi = EDGE[row] + .003, EDGE[row + 1] - .003; return 1 - (lo + (hi - lo) * t)
def loft(part, S, row, caps=True, uo=0., us=1.):     # row None = hull steel; list = one row for each side
    S = a(S, float); m, n = S.shape[:2]; seg = np.r_[0, np.cumsum(np.linalg.norm(S[1:] - S[:-1], axis=2).mean(1))]; arc = np.concatenate([np.zeros((m, 1)), np.cumsum(np.linalg.norm(np.roll(S, -1, 1) - S, axis=2), 1)], 1); F, UV, M = [], [], []
    for i in range(m - 1):
        for j in range(n):
            k = (j + 1) % n; F.append((i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j)); r = row[j] if isinstance(row, (list, tuple)) else row
            if r is None: g = lambda e, f: (seg[e] / 16 + uo, arc[e, f] / 16); UV.append([g(i, j), g(i, j + 1), g(i + 1, j + 1), g(i + 1, j)]); M.append(0)
            else:
                t0_, t1_ = (0, 1) if isinstance(row, (list, tuple)) else (j / n, (j + 1) / n); u0, u1 = seg[i] / 8 * us + uo, seg[i + 1] / 8 * us + uo; UV.append([(u0, rv(r, t0_)), (u0, rv(r, t1_)), (u1, rv(r, t1_)), (u1, rv(r, t0_))]); M.append(1)
    if caps:
        for i, rev in ((0, True), (m - 1, False)): f = [i * n + j for j in range(n)]; f = f[::-1] if rev else f; c = S[i].mean(0); d = S[i] - c; ax = int(np.argmin(np.ptp(S[i], axis=0))); o = [k for k in range(3) if k != ax]; F.append(tuple(f)); UV.append([(S[i][k % n][o[0]] / 16, S[i][k % n][o[1]] / 16) for k in (np.array(f) - i * n)]); M.append(0)
    put(part, S.reshape(-1, 3), F, UV, M)
def sweep(P, prof, sc=None, up=(0, 1, 0)):      # profile (k, 2) along a path: first number = side, second = up
    P = a(P, float); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); up = a(up, float); S = []; sc = np.ones(len(P)) if sc is None else np.broadcast_to(sc, len(P)); w = None
    for p, t, s in zip(P, T, sc): x = np.cross(up if w is None else w, t); x /= np.linalg.norm(x); w = np.cross(t, x); S.append(p + s * (a(prof)[:, :1] * x + a(prof)[:, 1:] * w))
    return S
ring = lambda n, r=1.: np.stack([r * np.cos(np.arange(n) / n * 2 * pi), r * np.sin(np.arange(n) / n * 2 * pi)], 1); rect = lambda w, h: a([[-w / 2, -h / 2], [w / 2, -h / 2], [w / 2, h / 2], [-w / 2, h / 2]])
def curve(P, n): P = a(P, float); t = np.linspace(0, len(P) - 1, n); i = np.clip(t.astype(int), 0, len(P) - 2); f = (t - i)[:, None]; m = np.gradient(P, axis=0); return P[i] * (2 * f ** 3 - 3 * f ** 2 + 1) + P[i + 1] * (3 * f ** 2 - 2 * f ** 3) + m[i] * (f ** 3 - 2 * f ** 2 + f) + m[i + 1] * (f ** 3 - f ** 2)
def pipe(part, P, r, n=10, row=0, us=1., sc=None, caps=False): loft(part, sweep(P, ring(max(n // Q, 5) if Q > 1 else n, r), sc, (.013, .02, 1) if abs((a(P[-1]) - a(P[0]))[1]) > 20 else (0, 1, .01)), row, caps, us=us)
def box(part, c, s, plate=None, R=None, row=None):     # machine box: each side shows one of the eight plates (or a row)
    c, s = a(c, float), a(s, float) / 2; V = a([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * s; V = V @ a(R).T if R is not None else V; F = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]; UV = []
    for q, f in enumerate(F):
        if row is not None and q in (0, 1, 4, 5): e = np.linalg.norm(V[f[1]] - V[f[0]]) / 8; h = [(0, 0), (e, 0), (e, 1), (0, 1)] if abs((V[f[1]] - V[f[0]])[1]) < .01 else [(0, 0), (0, 1), (np.linalg.norm(V[f[2]] - V[f[1]]) / 8, 1), (np.linalg.norm(V[f[2]] - V[f[1]]) / 8, 0)]; UV.append([(u, rv(row, 1 - t)) for u, t in h])
        else: i = (plate if plate is not None else 0) + q * 3; i %= 8; x0, y0 = (i % 4) * .25 + .003, EDGE[6] + (i // 4) * .1875 + .002; UV.append([(x0 + .244 * u, 1 - (y0 + .183 * t)) for u, t in ((0, 1), (0, 0), (1, 0), (1, 1))])
    put(part, V + c, F, UV, 1)
def truss(part, P0, P1, w0, w1, bays, up=(0, 1, 0), th=.32):
    P0, P1 = a(P0, float), a(P1, float); t = (P1 - P0) / np.linalg.norm(P1 - P0); x = np.cross(up, t); x /= np.linalg.norm(x); y = np.cross(t, x); K = lambda k, i: P0 + (P1 - P0) * k + (x * (1 if i in (0, 3) else -1) + y * (1 if i < 2 else -1)) * lerp(w0, w1, k) / 2
    for i in range(4): loft(part, sweep([K(0, i), K(1, i)], rect(th * 1.5, th * 1.5)), 1, False, us=.5)
    for b in range(bays):
        for i in range(4): p, q = K(b / bays, i), K((b + 1) / bays, (i + 1) % 4); loft(part, sweep([p, q], rect(th, th), up=(.1, .9, .3)), 1, False, us=.5)
# ---- the tunnel: centre line and size (also written for the game)
ROT = [62., 6., -52.]
def tun(z): k = np.clip((z + 88) / 176, 0, 1); cx = 3.0 * np.sin(k * 2 * pi) * ss(0, .12, k) * ss(1, .88, k); b = sum(np.exp(-((z - r) / 4.2) ** 4) for r in ROT); hw = 12.6 + 2.4 * ss(.70, 1., k) + 1.4 * ss(.25, 0, k); top = 11.6 + 2.4 * ss(.70, 1., k) + 1.8 * ss(.25, 0, k); return cx, hw + (14.6 - hw) * b, top + (15.6 - top) * b
N = 32
def se(cx, cy, w, h, e, n=N, off=0.): t = (np.arange(n) / n) * 2 * pi - pi / 2; c, s = np.cos(t), np.sin(t); return np.stack([cx + (w + off) * np.sign(c) * np.abs(c) ** (2 / e), cy + (h + off) * np.sign(s) * np.abs(s) ** (2 / e)], 1)
def inn(z, off=0., n=N): cx, w, top = tun(z); return se(cx, (top - 5) / 2, w, (top + 5) / 2, 2.7, n, off)
BM = lambda z: 23.5 - 4.5 * ss(-40, -90, z) + .5 * math.sin(z * .05); DK = lambda z: 22. + 2.2 * ss(80, 20, z) + 3.2 * ss(-50, -88, z)
def out(z, n=N): d = DK(z); return se(0, (d - 7) / 2, BM(z), (d + 7) / 2, 9, n)
D3 = lambda P, z: np.column_stack([P, np.broadcast_to(z, len(P))])
def bow(P, z, k): return D3(P, z + k * .40 * np.maximum(P[:, 1] - 4, 0) - k * .10 * np.maximum(3 - P[:, 1], 0))     # upper lip hangs forward
def ship():
    n = N if Q == 1 else 16; zi = np.r_[0., np.arange(6, 80, 4. if Q == 1 else 12.)]; S = [D3(inn(z, 0, n), z) for z in zi] + [bow(inn(84, 0, n), 82, .7), bow(inn(86, .8, n), 86.5, 1), bow(lerp(inn(86, 0, n), out(86, n), .35), 88.3, 1), bow(lerp(inn(86, 0, n), out(86, n), .70), 87.8, 1), bow(lerp(inn(86, 0, n), out(86, n), .95), 85.5, 1), bow(out(84, n), 82, .8)]
    S += [D3(out(z, n), z) for z in (np.arange(72, -80, -8.) if Q == 1 else np.arange(68, -80, -24.))] + [D3(out(-86, n), -86), D3(lerp(inn(-88, 0, n), out(-88, n), .80), -88.5), D3(lerp(inn(-88, 0, n), out(-88, n), .3), -88.8), D3(inn(-88, .5, n), -87)] + [D3(inn(z, 0, n), z) for z in (np.arange(-82, 0, 4.) if Q == 1 else np.arange(-78, 0, 12.))] + [D3(inn(0., 0, n), 0.)]
    loft('hull', S, None, False)
    # ---- the outer ribs: rise out of the sea along the sides and close over the deck like the ribs of a whale
    zr = np.linspace(50, -46, 13)
    for i, z in enumerate(zr):
        for s in (1, -1):
            b, d = BM(z), DK(z); hh = 9 + 9 * math.sin((i + .6) / 13 * pi) + (2.2 if s > 0 else -1) * math.sin(i * 2.1); P = curve([(s * (b + .5), -5, z + 2), (s * (b + 1.5), 7, z + .8), (s * (b + .9), d - 1, z), (s * (b - 2.8), d + hh * .62, z - 1.2), (s * (b - 11.5), d + hh, z - 3.5)], 11 if Q == 1 else 6); k = np.linspace(0, 1, len(P)); loft('hull', sweep(P, rect(2.6, 1.7), 1.05 - .82 * k ** 2.2, (0, 0, 1)), [5, 1, 5, 1], True, us=1.); LAMPS.append((*P[-1], .42, z, 1))
            if Q == 1 and i < 12: zz = (z + zr[i + 1]) / 2; y = 10.5; box('hull', (s * (b + .55), y, zz), (1.9, 1.3, 4.6), 6); box('hull', (s * (b + 1.35), y - .85, zz), (1.4, .35, 4.4), 3); FALLS.append((s * (b + 1.9), y - .7, zz, 4.2))
    # rows of light and windows along the sides
    for s in (1, -1):
        for y, r, h in ((19.2, 2, 3.0), (15.6, 4, .55), (4.2, 4, .40)): zs = np.linspace(66, -80, 12 if Q == 1 else 5); loft('hull', [a([(s * (BM(z) + .25), y - h / 2, z), (s * (BM(z) + .25), y + h / 2, z), (s * (BM(z) - .4), y + h / 2, z), (s * (BM(z) - .4), y - h / 2, z)]) for z in zs], [r, 1, 1, 1], True, uo=.31 * s)
        for z in np.arange(72, -86, -6.5): LAMPS.append((s * (BM(z) + .5), DK(z) - .6, z, .40, z, 0))
        # pipes that drink the sea: out over the side like the legs of an insect
        for i, z in enumerate((57, 40, 21, 3, -14, -33, -50, -67) if s > 0 else (52, 31, 14, -5, -22, -41, -60)):
            r = 1.0 + .35 * ((i * 7) % 3) / 2; o = 9 + 4 * ((i * 5) % 4) / 3; b, d = BM(z), DK(z); P = curve([(s * (b - 6), d - 1, z), (s * (b - 2.5), d + 6 + o * .3, z + .6), (s * (b + o * .62), d + 7.5 + o * .35, z + 1.2), (s * (b + o), d - 3, z + 1.8), (s * (b + o + 1.0), 9, z + 2.2), (s * (b + o + .7), -4, z + 2.4)], 18 if Q == 1 else 7); pipe('pipes', P, r, 16 if Q == 1 else 10)
            if Q == 1:
                for k in (3, 8, 12): c = P[k]; t = P[k + 1] - P[k - 1]; t /= np.linalg.norm(t); loft('pipes', sweep([c - t * .22, c + t * .22], ring(12, r * 1.28), None, (0, .1, 1)), 1)
                loft('pipes', sweep([(s * (b + .4), 13, z + 2.4), (s * (b + o + .6), 11.0, z + 2.2)], rect(.5, .9)), 3, False)
            LAMPS.append((s * (b + o + 1.0 + r * 1.1), 6.5, z + 2.2, .45, z, 2)); FALLS.append((s * (b + o + .8), 0., z + 2.4, -1.))
    # ---- on deck: spine of machine houses, organ pipes that grow to the stern, towers
    for i, (z0, z1, w, h_) in enumerate(((60, 47, 9, 5), (45, 28, 12, 8), (27, 8, 13, 10), (7, -14, 14, 11), (-15, -34, 13, 13), (-35, -52, 12, 12))):
        d = DK((z0 + z1) / 2) - .5; zm = (z0 + z1) / 2; x0 = (.8 if i % 2 else -.9); L = lambda k, y, e: a([(x0 - w / 2 * k + e, y, z1 + e), (x0 + w / 2 * k - e, y, z1 + e), (x0 + w / 2 * k - e, y, z0 - e), (x0 - w / 2 * k + e, y, z0 - e)]); loft('hull', [L(1.25, d, 0), L(1.12, d + h_ * .45, .2)], None, False); loft('hull', [L(1.12, d + h_ * .45, .2), L(1.10, d + h_ * .45 + 2.6, .2)], [2, 2, 2, 2], False, us=(z0 - z1) / 8 / .33); loft('hull', [L(1.18, d + h_ * .45 + 2.6, -.2), L(1.0, d + h_, .8)], None, True)
        for s in (1, -1): LAMPS.append((x0 + s * w * .56, d + h_ * .45 + 3.0, z0 - 1.5, .5, zm, 0)); LAMPS.append((x0 + s * w * .56, d + h_ * .45 + 3.0, z1 + 1.5, .5, zm, 0))
    for i in range(13):
        z = 34 - 6.6 * i; s = 1 if i % 2 else -1; hgt = 16 + 2.55 * i + 3 * math.sin(i * 1.9); r = 1.35 + .075 * i; x = s * (2.6 + .5 * math.sin(i * 3.)); d = DK(z) + 4; lean = .10 + .006 * i; k = (0, .02, .35, .7, .93, .95, 1.0); q = (1.45, 1.1, 1.0, .96, .94, 1.35, 1.5); P = [(x * (1 + .1 * t), d + hgt * t, z - hgt * t * lean) for t in k]; loft('hull', sweep(P, ring(18 if Q == 1 else 6, r), q, (.01, .02, 1)), 0, True, us=1.); LAMPS.append((P[-1][0], P[-1][1] + .6, P[-1][2], .9, z, 3)); LAMPS.append((P[3][0] + r * 1.1, P[3][1], P[3][2] + r, .38, z, 0))
        if Q == 1:
            for t in (.3, .55, .78): c = a([x * (1 + .1 * t), d + hgt * t, z - hgt * t * lean]); loft('hull', sweep([c - [0, .25, 0], c + [0, .25, 0]], ring(12, r * 1.22), None, (.01, .02, 1)), 1)
        if i % 2 and Q == 1: z2 = z + 6.6; loft('hull', sweep([(x, d + hgt * .5, z - hgt * .5 * lean), (-x, d + hgt * .5 - 2, z2 - hgt * .5 * lean)], rect(.5, .9)), 3, False)
    # the great tower: thin, too high, leans forward over the ship
    def slab(cx, cz, y, w, l, ch): return a([(cx - w / 2 + ch, y, cz - l / 2), (cx + w / 2 - ch, y, cz - l / 2), (cx + w / 2, y, cz - l / 2 + ch), (cx + w / 2, y, cz + l / 2 - ch), (cx + w / 2 - ch, y, cz + l / 2), (cx - w / 2 + ch, y, cz + l / 2), (cx - w / 2, y, cz + l / 2 - ch), (cx - w / 2, y, cz - l / 2 + ch)])
    lv = [(24, 17, 16, 0), (36, 15, 13, .4), (36.01, 15.6, 13.6, .4), (39, 15.6, 13.6, .5), (39.01, 14.6, 12.6, .5), (52, 12.6, 10.5, 1.6), (52.01, 13.4, 11.2, 1.6), (55, 13.4, 11.2, 1.9), (55.01, 12.2, 10, 1.9), (68, 10.4, 8.6, 3.8), (68.01, 15.5, 11.5, 4.4), (71.4, 16.4, 12.4, 5.0), (71.41, 14.5, 11, 4.8), (74, 9, 8, 4.4)]; tw = [slab(4.5, -66 + dz, y, w, l, 2.0) for y, w, l, dz in lv]
    for i in range(0, len(lv), 2): loft('hull', tw[i:i + 2], [2] * 8 if i in (2, 6, 10) else None, i == 12, us=(1.5 if i != 10 else 1.) * (4 / max(1., np.linalg.norm(tw[i + 1][0] - tw[i][0]))) * .5 if i in (2, 6, 10) else 1.)
    loft('hull', [slab(-9.5, -76, 25, 9, 12, 1.5), slab(-9.5, -75.5, 44, 7, 9, 1.5)], None, True); loft('hull', [slab(-9.5, -75.4, 44.01, 8.4, 10.4, 1.5), slab(-9.5, -75.3, 46.6, 8.4, 10.4, 1.5)], [2] * 8, True, us=1.2)
    for s, hh in ((1, 17), (-1, 11)): P = curve([(4.5 + s * 5.5, 73, -61.5), (4.5 + s * 9, 78, -61), (4.5 + s * 9.5, 73 + hh * .7, -62.5), (4.5 + s * 5.0, 73 + hh, -66)], 9 if Q == 1 else 5); loft('hull', sweep(P, rect(1.5, 1.0), np.linspace(1, .15, len(P)), (0, 0, 1)), [5, 1, 5, 1], True); LAMPS.append((*P[-1], .8, -66, 3))
    pipe('hull', [(4.5, 74, -63), (4.6, 84, -64), (4.7, 96, -66)], .30, 6, 1, sc=[1, .7, .2]); LAMPS.append((4.7, 96.2, -66, 1.0, -66, 3)); loft('hull', sweep([(-7, 62, -60.5), (16, 62, -60.5)], rect(.7, 1.0)), 3, True); [LAMPS.append((x, 61.2, -60.0, .7, -66, 0)) for x in np.linspace(-6.5, 15.5, 9)]; [LAMPS.append((4.5 + s * 7.9, y, -62 + dz, .5, -66, 0)) for y, dz in ((38, 7), (54, 8), (70, 9)) for s in (1, -1)]
    # ---- cranes
    for nm, base, tip, hh in (('crane_a', (-13.5, 0, 46), (-3.5, 63, 96), 15), ('crane_b', (14.5, 0, -6), (55, 57, 14), 17)):
        d = DK(base[2]); top = a([base[0], d + hh, base[2]]); loft('hull', sweep([(base[0], d - 1, base[2]), (base[0], d + hh * .5, base[2]), tuple(top - [0, 1, 0])], ring(12 if Q == 1 else 6, 2.0), [1.35, 1.05, 1.], (.01, .02, 1)), 0, False); v = a(tip, float) - top; v[1] = 0; v /= np.linalg.norm(v); R = a([[v[2], 0, v[0]], [0, 1, 0], [-v[0], 0, v[2]]]); box(nm, top + [0, 1.6, 0], (5, 4.4, 6), 2, R); box(nm, top - v * 6.5 + [0, 1.2, 0], (4.6, 3.6, 5), 4, R); box(nm, top + v * 3.2 + [0, 1.8, 0], (2.4, 1.3, .6), None, R, 4)
        if Q == 1: truss(nm, top + v * 2 + [0, 3, 0], tip, 3.4, 1.3, 14); truss(nm, top - v * 1 + [0, 3, 0], top - v * 2.5 + [0, 13, 0], 2.6, 1.0, 4, (v[0], 0, v[2]))
        else: loft(nm, sweep([top + v * 2 + [0, 3, 0], a(tip, float)], rect(2.4, 2.4), [1, .4]), 3, False)
        for q in (.45, .98): loft(nm, sweep([top - v * 2.5 + [0, 13, 0], lerp(top + v * 2 + a([0, 3, 0]), a(tip, float), q)], rect(.28, .28)), 1, False)
        for q in np.linspace(.12, 1, 8): LAMPS.append((*(lerp(top + v * 2 + a([0, 3, 0]), a(tip, float), q) + [0, 1.5, 0]), .45, base[2], 4 if nm == 'crane_a' else 5))
        end = a(tip, float); P = curve([end, end + [.4, -14, 0], end + [-.6, -32, .8], end + [0, -end[1] - 3, 0]] if nm == 'crane_b' else [end, end + [.3, -10, 0], end + [-.4, -22, .4], end + [0, -30, 0]], 10 if Q == 1 else 5); pipe(nm, P, .85 if nm == 'crane_b' else .45, 8, 0); box(nm, P[-1] if nm == 'crane_a' else P[2], (2.6, 3.0, 2.6), 7)
    # ---- the mouth: upper jaw with hanging teeth, two side jaws
    J = [(64, 15, 22.6, 26.0), (74, 21, 21.0, 29.5), (84, 22.8, 18.6, 31.0), (94, 20.5, 17.0, 29.5), (103, 15.5, 16.0, 25.5), (110, 9, 15.4, 20.8), (114, 3.0, 15.1, 17.0)]
    def jaw(z, w, y0, y1): return a([(0, y0 + 1.4, z), (w * .6, y0 + 1.0, z), (w * .97, y0, z), (w, y0 + 1.1, z), (w * .86, lerp(y0, y1, .55), z), (w * .42, y1 - .5, z), (0, y1, z), (-w * .42, y1 - .5, z), (-w * .86, lerp(y0, y1, .55), z), (-w, y0 + 1.1, z), (-w * .97, y0, z), (-w * .6, y0 + 1.0, z)])
    j = a(J, float); zz = np.linspace(64, 114, 15 if Q == 1 else 7); loft('jaw', [jaw(z, *[np.interp(z, j[:, 0], j[:, i]) for i in (1, 2, 3)]) for z in zz], [None] * 12 if False else None, True); ed = []
    for s in (1, -1): zs = np.linspace(72, 113, 12 if Q == 1 else 5); loft('jaw', [a([(s * (np.interp(z, j[:, 0], j[:, 1]) + .18), np.interp(z, j[:, 0], j[:, 2]) + .55 + o, z) for o in (0, .7)] + [(s * (np.interp(z, j[:, 0], j[:, 1]) - .5), np.interp(z, j[:, 0], j[:, 2]) + .55 + o, z) for o in (.7, 0)]) for z in zs], [4, 1, 1, 1], True)
    J_ = lambda z, i: float(np.interp(z, j[:, 0], j[:, i])); up_ = lambda z, k: (lambda w, y0, y1: a([(w * 1.0, y0 + 1.1, z), (w * .86, lerp(y0, y1, .55), z), (w * .42, y1 - .5, z), (0, y1, z)])[k])(J_(z, 1), J_(z, 2), J_(z, 3)); zq = np.linspace(65, 112.5, 14 if Q == 1 else 5)
    loft('jaw', sweep([up_(z, 3) + [0, .35, 0] for z in zq], rect(1.7, 1.9), np.linspace(1.1, .35, len(zq))), [5, 1, 5, 1], True)      # ridge, side ridges, cross plates
    for s in (1, -1):
        for k, w in ((2, 1.0), (1, 1.25)): loft('jaw', sweep([up_(z, k) * [s, 1, 1] + [s * .1, .15, 0] for z in zq], rect(w, .9), np.linspace(1.15, .4, len(zq))), 1, True)
        if Q == 1:
            for z in np.linspace(67, 107, 9): loft('jaw', sweep([up_(z, k) * [s, 1, 1] * [1.012, 1, 1] + [0, .12, .25 * k] for k in range(4)], rect(1.5, .5), 1, (0, 0, 1)), [5, 1, 5, 1], True)
            RJ = np.random.default_rng(5)
            for i in range(26): z = RJ.uniform(68, 104); q = RJ.random(); p = lerp(up_(z, 1), up_(z, 2), .15 + .7 * q); n = np.cross(up_(z, 2) - up_(z, 1), [0, 0, 1.]); n /= np.linalg.norm(n); t = math.atan2(n[0], n[1]); R = a([[math.cos(t), math.sin(t), 0], [-math.sin(t), math.cos(t), 0], [0, 0, 1]]); R = R if s > 0 else R * a([[1, -1, 1], [-1, 1, 1], [1, 1, 1]]); box('jaw', p * [s, 1, 1], (RJ.uniform(1, 2.6), RJ.uniform(.5, 1.1), RJ.uniform(1.2, 4.0)), int(RJ.integers(8)), R)
        # the eyes: slanted rows of light on the cheeks of the jaw
        E = [lerp(up_(z, 0), up_(z, 1), t) * [s, 1, 1] + [s * .35, 0, .15] for z, t in ((80, .92), (85, .80), (90, .66), (95, .50), (99, .36))]; loft('jaw', sweep(E, rect(.75, 1.5), [.6, 1., 1.1, 1., .5], (0, 1, 0)), 4, True, us=1.); loft('jaw', sweep([p + a([s * .45, 1.35, .1]) for p in E], rect(1.9, .7), [.7, 1., 1.1, 1., .6], (0, 1, 0)), [1, 1, 1, 1], True)
        for i, p in enumerate(E[1:4]): LAMPS.append((*(p + a([s * .5, 0, .3])), 1.15 - .15 * i, 80, 6))
        loft('hull', sweep([(s * 16.5, 23.4, 66), (s * 23.6, 23.4, 66)], ring(12 if Q == 1 else 6, 2.6), None, (0, .1, 1)), 0, True)      # hinge of the jaw
        # stern: frame of light around the exit, exhausts, plates
        for y in ((3., 7., 11.) if Q == 1 else ()): box('hull', (s * 17.6, y, -88.9), (3.4, 2.6, 1.0), int(y) % 8)
        loft('hull', sweep([(s * 13.5, 22.6, -85), (s * 13.7, 22.6, -89.6), (s * 14.0, 21.4, -92.2)], ring(12 if Q == 1 else 6, 1.7), [1, 1, 1.15], (0, 1, .1)), 0, True); LAMPS.append((s * 14, 21.2, -92.8, .9, -86, 0))
    n = 40 if Q == 1 else 14; e0, e1 = inn(-88, .5, n), inn(-88, 1.1, n); up = [q for q in range(n) if e0[q][1] > -1.5]; up = sorted(up, key=lambda q: (np.arctan2(*(e0[q] - e0.mean(0))[::-1]) + pi / 2 + 1e-6) % (2 * pi)); loft('hull', [a([(*e0[q], -89.6), (*e1[q], -89.6), (*e1[q], -88.6), (*e0[q], -88.6)]) for q in up], [4, 1, 1, 1], True)
    TE = 23 if Q == 1 else 9
    for i in range(TE):
        k = i / (TE - 1) * 2 - 1; z = 113.4 - 33 * abs(k) ** 1.35; x = np.sign(k) * (np.interp(z, j[:, 0], j[:, 1]) * .955); y = np.interp(z, j[:, 0], j[:, 2]) + .8; ln = 6.0 + 3.4 * math.cos(k * 1.4) + (1.2 if i % 2 else 0); P = curve([(x, y, z), (x * .99, y - ln * .5, z + .5), (x * .95, y - ln, z - .9)], 5 if Q == 1 else 3); loft('jaw', sweep(P, a([(-.75, -.30), (.75, -.30), (.75, .30), (-.75, .30)]), np.linspace(1.15, .16, len(P)), (1, 0, .01) if abs(k) < .4 else (0, 0, 1)), [5, 1, 5, 1], True); 
        if i % 2 == 0: LAMPS.append((x * 1.02, y - .9, z + .5, .5, 80, 6))
    for s, nm in ((1, 'cheek_l'), (-1, 'cheek_r')):
        S = []
        for y, r in ((-4.5, .90), (1, 1.0), (7, 1.0), (12.5, .86), (15.6, .55)): S.append(a([(s * x, y + dy, z) for x, z, dy in ((20.5, 84.5, 0), (23.0, 85.5, 0), (23.4, 85.5 + 9 * r, .3), (20.0, 85.5 + 15.5 * r, .8), (18.6, 85.5 + 14.6 * r, .8), (21.0, 85.5 + 8.5 * r, .3))]))
        loft(nm, S, None, True); [LAMPS.append((s * 20.0, y, 85.5 + 15.2 * .95, .42, 80, 7 if s > 0 else 8)) for y in (3, 6.5, 10)]
        if Q == 1:
            for i in range(5): y = -2 + 3.4 * i; P = curve([(s * 21.5, y, 92), (s * 17.6, y - .2, 97.5), (s * 13.6, y - 1.0, 98.4)], 5); loft(nm, sweep(P, rect(.5, 1.0), np.linspace(1.1, .14, 5)), [5, 1, 5, 1], True)
    # ---- inside the tunnel: ribs with a line of light, pipes on the walls, three turning rings
    zt = [z for z in np.arange(80, -87, -8.4) if min(abs(z - r) for r in ROT) > 4.0]
    for z in zt:
        n = 40 if Q == 1 else 10; k = np.arange(n + 1) if False else None; o_, i_ = inn(z, .3, n), inn(z, -.95, n); m_ = inn(z, -.70, n); up = [q for q in range(n) if o_[q][1] > -2.6]; up = sorted(up, key=lambda q: (np.arctan2(*(o_[q] - o_.mean(0))[::-1]) - -pi / 2 + 1e-6) % (2 * pi)); L = lambda q, t: a([(*o_[q], z - .55 * t), (*o_[q], z + .55 * t), (*i_[q], z + .35 * t), (*i_[q], z - .35 * t)]); loft('hull', [L(q, 1.6) for q in up], [5, 5, 1, 5], True)
        e0, e1 = inn(z, -.42, n), inn(z, -.86, n); loft('hull', [a([(*e0[q], z + .95), (*e1[q], z + .78), (*e1[q], z + .5), (*e0[q], z + .5)]) for q in up], [4, 1, 1, 1], True)
    if Q == 1:
        for j_, (ang, r) in enumerate(((-.18, .55), (-.02, .38), (.12, .38), (.62, .70), (.98, .34), (1.12, .34), (1.5, .55), (1.68, .30), (2.1, .50), (2.6, .38), (2.95, .60), (3.15, .34), (3.3, .5))):
            P = [];
            for z in np.linspace(80, -84, 28): c, w, top = tun(z); e = 2 / 2.7; P.append((c + (w - r - .15) * np.sign(math.cos(ang)) * abs(math.cos(ang)) ** e, (top - 5) / 2 + ((top + 5) / 2 - r - .15) * np.sign(math.sin(ang)) * abs(math.sin(ang)) ** e, z))
            pipe('hull', P, r, 7, 0 if r > .45 else 1, us=.8)
        RR = np.random.default_rng(3)
        for i in range(70): z = RR.uniform(-82, 78); s = RR.choice((-1, 1)); c, w, top = tun(z); y = RR.uniform(1.5, 6.5); h_ = RR.uniform(1, 2.6); box('hull', (c + s * (w - .35), y, z), (1.1, h_, RR.uniform(1.2, 3.2)), int(RR.integers(8)))
        for i in range(260):       # machines on deck
            z = RR.uniform(-84, 62); s = RR.choice((-1, 1)); d = DK(z); x = s * RR.uniform(9.5, 19.); w, h_, l = RR.uniform(.8, 3.4), RR.uniform(.6, 3.2) * (1 + (RR.random() < .15) * 1.2), RR.uniform(1, 5.5)
            if z < -57 and x > -5: continue
            box('hull', (x, d + h_ / 2 - .15, z), (w, h_, l), int(RR.integers(8)))
        for i in range(26): z = RR.uniform(-55, 60); s = RR.choice((-1, 1)); x = s * RR.uniform(11, 17); r = RR.uniform(.9, 1.8); d = DK(z); l = RR.uniform(4, 9); pipe('hull', [(x, d + r, z), (x, d + r, z + l)], r, 10, 0, caps=True)
        for i in range(18): z0 = RR.uniform(-50, 45); s = RR.choice((-1, 1)); x = s * RR.uniform(8.5, 19.5); d = DK(z0) + RR.uniform(.5, 1.6); pipe('hull', [(x, d, z0), (x, d, z0 + RR.uniform(8, 22))], RR.uniform(.18, .42), 6, 1)
        for i in range(70): z = RR.uniform(-82, 70); s = RR.choice((-1, 1)); box('hull', (s * (BM(z) + .1), RR.choice((8., 12.6, 17.0, 21.4)) + RR.uniform(-.3, .3), z), (.7, RR.uniform(.6, 1.7), RR.uniform(.8, 3.6)), int(RR.integers(8)))
    for i, z in enumerate(ROT):
        nm = 'rotor_%d' % i; c = a([float(tun(z)[0]), 2.0]); n = 32 if Q == 1 else 12; C = ring(n + 1 if False else n); S = [D3(C * r + c, z + dz) for r, dz in ((13.3, -1.6), (13.3, 1.6), (12.5, 1.3), (12.5, -1.3), (13.3, -1.6))]; loft(nm, S, 5, False, us=.4); loft(nm, [D3(C * r + c, z + dz) for r, dz in ((12.75, 1.4), (12.45, 1.55), (12.3, 1.35), (12.75, 1.4))], 4, False, us=0.); nb = 34 if Q == 1 else 6
        for k in range(nb): t = k / nb * 2 * pi; e = a([math.cos(t), math.sin(t)]); g = a([-math.sin(t), math.cos(t)]); S = [a([(*(c + e * r + g * (w * q * math.cos(p)) + g * sw), z + w * q * math.sin(p) + th) for q, th in ((-1, 0), (0, .16), (1, 0), (0, -.16))]) for r, w, p, sw in (((12.7, .72, .5, 0), (11.7, .80, .62, .10), (10.7, .58, .80, .45), (9.7, .16, 1.0, 1.15)) if Q == 1 else ((12.7, 1.0, .5, 0), (9.7, .3, .9, .8)))]; loft(nm, S, 1, True, us=.6)
ship(); near = dict(PARTS); lamps = list(LAMPS); falls = list(FALLS); PARTS.clear(); Q = 2; PRE = 'far_'; ship(); far = dict(PARTS); print('forms', '%.0f s' % (time.time() - t0), {k: len(v['F']) for k, v in near.items()}, 'far faces', sum(len(v['F']) for v in far.values()), flush=True)
json.dump(dict(lamps=[[round(float(x), 2) for x in l] for l in lamps], falls=[[round(float(x), 2) for x in f] for f in falls], path=[[round(float(x), 3) for x in (z, *tun(z))] for z in np.linspace(88, -88, 89)], rotors=ROT), open(OUT + 'harvester.json', 'w'))
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; MT = [bpy.data.materials.new(n) for n in ('hull', 'trim')]; O = {}
allp = dict(near); allp['far'] = dict(V=[np.concatenate(v['V']) for v in far.values()], F=[], UV=[], M=[], n=0); o = 0
for v in far.values(): allp['far']['F'] += [tuple(i + o for i in f) for f in v['F']]; allp['far']['UV'] += v['UV']; allp['far']['M'] += v['M']; o += v['n']
for k, P in allp.items():
    V = np.concatenate(P['V']); me = bpy.data.meshes.new(k); me.from_pydata(B(V).tolist(), [], P['F']); me.uv_layers.new(name='UVMap').data.foreach_set('uv', np.array([c for u in P['UV'] for c in u], np.float32).ravel()); [me.materials.append(m) for m in MT]; me.polygons.foreach_set('material_index', P['M']); me.polygons.foreach_set('use_smooth', [True] * len(P['F'])); ob = bpy.data.objects.new(k, me); sc.collection.objects.link(ob); O[k] = ob
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); me.set_sharp_from_angle(angle=math.radians(48)); me.color_attributes.new('AO', 'FLOAT_COLOR', 'POINT')
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 6; sc.world = bpy.data.worlds.new('w'); sc.world.light_settings.distance = 14.; [setattr(m, 'use_nodes', True) for m in MT]
def bake(sel):
    for k, ob in O.items(): ob.hide_render = (k == 'far') != (sel == ['far']); ob.select_set(k in sel)
    bpy.context.view_layer.objects.active = O[sel[0]]; bpy.ops.object.bake(type='AO', target='VERTEX_COLORS')
bake([k for k in O if k != 'far']); bake(['far']); print('shade %.0f s' % (time.time() - t0), flush=True)
for k, ob in O.items():
    me = ob.data; n = len(me.vertices); c = np.empty(n * 4, np.float32); me.color_attributes['AO'].data.foreach_get('color', c); g = c.reshape(-1, 4)[:, 0]; v = np.empty(n * 3, np.float32); me.vertices.foreach_get('co', v); v = v.reshape(-1, 3); z = -v[:, 1]; x, y = v[:, 0], v[:, 2]; t = np.array([tun(q) for q in z]); w = ((np.abs(x - t[:, 0]) < t[:, 1] + .9) & (y < t[:, 2] + .9) & (np.abs(z) < 87.5)).astype(float); w = np.ones(n) if k.startswith('rotor') else w * (0 if k in ('jaw', 'pipes', 'crane_a', 'crane_b', 'cheek_l', 'cheek_r') else 1); w = np.where(np.isin(k, ['jaw', 'cheek_l', 'cheek_r']) & (y < 24) & (np.abs(x) < 22.4), .55 * ss(116, 84, z) * ss(26, 14, y), w); sec = np.clip((z + 90) / 180, 0, .999); col = np.stack([sec, g ** .8, w, np.ones(n)], 1).astype(np.float32); me.color_attributes.remove(me.color_attributes['AO']); me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT').data.foreach_set('color', col.ravel())
PV = dict(jaw=(0, 24, 66), cheek_l=(22.5, 0, 86), cheek_r=(-22.5, 0, 86), crane_a=(-13.5, DK(46) + 14, 46), crane_b=(14.5, DK(-6) + 16, -6), rotor_0=(float(tun(62.)[0]), 2., 62), rotor_1=(float(tun(6.)[0]), 2., 6), rotor_2=(float(tun(-52.)[0]), 2., -52)); from mathutils import Matrix, Vector
for k, ob in O.items():
    if k in PV: p = Vector(B(np.array([PV[k]], float))[0].tolist()); ob.data.transform(Matrix.Translation(-p)); ob.location = p
    ob.hide_render = False; ob.select_set(True)
tri = {k: len(ob.data.polygons) for k, ob in O.items()}; bpy.ops.export_scene.gltf(filepath=OUT + 'harvester.glb', export_format='GLB', use_selection=True, export_tangents=True, export_materials='PLACEHOLDER', export_yup=True, export_vertex_color='ACTIVE', export_all_vertex_colors=True); js = json.load(open(OUT + 'harvester.json')); js['steel'] = {k: [m == 0 for m in sorted(set(p.material_index for p in ob.data.polygons))] for k, ob in O.items()}; json.dump(js, open(OUT + 'harvester.json', 'w'))      # which surface is hull steel (names of materials get lost)
Vn, Tn, Nn, Mn = [], [], [], []; n = 0
for k, ob in O.items():
    if k == 'far': continue
    me = ob.data; v = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('co', v); v = v.reshape(-1, 3) + np.array(ob.location); f = np.empty(len(me.polygons) * 3, np.int32); me.polygons.foreach_get('vertices', f); q = np.empty(len(f) * 3, np.float32); me.corner_normals.foreach_get('vector', q); G = lambda v: np.stack([v[:, 0], v[:, 2], -v[:, 1]], 1); Vn.append(G(v)); Tn.append(f.reshape(-1, 3) + n); Nn.append(G(q.reshape(-1, 3)).reshape(-1, 3, 3)); m = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get('material_index', m); Mn.append(m); n += len(v)
np.savez(W + 'harvester.npz', V=np.concatenate(Vn), T=np.concatenate(Tn), N=np.concatenate(Nn), mat=np.concatenate(Mn), edge=np.zeros(sum(map(len, Mn)), int), names=np.array(list(O))); print('TRIANGLES', tri, 'near', sum(v for k, v in tri.items() if k != 'far'), 'lamps', len(lamps), '%.0f s' % (time.time() - t0))
