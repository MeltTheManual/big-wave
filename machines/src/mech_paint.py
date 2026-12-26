"""Painter for machines: tex/<name>_albedo (a = lights), _orm (shade, roughness, metal), _normal. run.py cmd python machines/src/mech_paint.py gull|rider [size]
Every dot knows its place in 3D, so lines, dirt and wear follow the real form."""
import numpy as np, math, os, sys, time; from numba import njit, prange; from PIL import Image, ImageDraw, ImageFont; from scipy.ndimage import gaussian_filter, zoom
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); import rast; from noise3 import vn, fbm, cell, h3
name = sys.argv[1]; SZ = int(sys.argv[2]) if len(sys.argv) > 2 else 2048; TEX = os.path.dirname(H) + '/tex/'; t0 = time.time(); d = np.load(H + f'/work/{name}.npz'); V, T, uv, N, mat, edge, part = d['V'].astype(float), d['T'], d['uv'].astype(float), d['N'].astype(float), d['mat'], d['edge'], d['part']; names = list(d['names']); K = dict(gull=1., rider=2.6, hound=4.2, glove=.35).get(name, 4.2); BIG = name in ('hound',)      # K: size of the details; BIG: painted steel plates with rust instead of composite, colour picture twice as fine as the others
P = np.zeros((SZ, SZ, 6), np.float32); mask = np.zeros((SZ, SZ), np.uint8); tid = np.zeros((SZ, SZ), np.int32); rast.raster(uv, np.concatenate([V[T], N], 2), SZ, P, mask, tid); ppm = rast.dots(uv, V, T)[tid].astype(np.float32)
#            shell            grey             metal            rubber           orange           lens             light            bare             glass            seat
COL = np.array([[.017, .018, .021], [.105, .112, .120], [.150, .155, .165], [.028, .029, .031], [.80, .235, .030], [.02, .01, .005], [.95, .42, .08], [.46, .47, .48], [.015, .025, .03], [.040, .041, .044]]); ROU = np.array([.42, .50, .40, .78, .38, .08, .35, .33, .06, .70]); MET = np.array([.0, .0, .85, .0, .0, .0, .0, 1., .0, .0])
exec(open(H + f'/{name}_lines.py').read())      # gives lines(x, y, z, nx, ny, nz, mat, part) -> (panel line depth 0..1, screw 0..1) and decals(P) -> list of layers
@njit(parallel=True, fastmath=True, error_model='numpy')
def paint(P, mask, tid, mat, edge, part, out, K, COL, ROU, MET, BIG):
    n = P.shape[0]
    for j in prange(n):
        for i in range(n):
            if mask[j, i] == 0: continue
            t = tid[j, i]; m = mat[t]; x, y, z, nx, ny, nz = P[j, i, 0], P[j, i, 1], P[j, i, 2], P[j, i, 3], P[j, i, 4], P[j, i, 5]; q = 1 / math.sqrt(nx * nx + ny * ny + nz * nz + 1e-12); nx *= q; ny *= q; nz *= q; s = 1 / K; X, Y, Z = x * s, y * s, z * s
            f1 = fbm(X * 6, Y * 6, Z * 6, 1, 4); f2 = fbm(X * 30, Y * 30, Z * 30, 7, 4); f3 = vn(X * 260, Y * 260, Z * 260, 13); r, g, b = COL[m, 0], COL[m, 1], COL[m, 2]; ro = ROU[m]; me = MET[m]; h = 0.
            v = 1 + .10 * f1 + .06 * f2; r *= v; g *= v; b *= v; ro += .05 * f1 + .05 * f2
            if BIG and m <= 1:      # plates: every sheet of steel has its own tone, long runs of rust and dirt go down
                pz, py = math.floor(z / 1.15 + .5 * (math.floor(y / .62) % 2)), math.floor(y / .62); v = .86 + .28 * h3(int(pz), int(py), int(nx > 0) + 2 * int(ny > .6), 71); r *= v; g *= v; b *= v; ro += .06 * (v - 1)
                rn = min(max((vn(z * 9 + .5 * f2, y * .8, x * 9, 73) * .7 + vn(z * 24, y * 1.7, x * 24, 74) * .5 - .42 + .25 * f1) * 5, 0.), 1.) * (abs(ny) < .7); r += (.105 - r) * rn * .55; g += (.046 - g) * rn * .55; b += (.022 - b) * rn * .55; ro += .22 * rn
            elif m == 0 and K > .5:        # composite: fine weave under clear lacquer, visible only near
                a, c = (X, Z) if abs(ny) > .6 else ((Y, Z) if abs(nx) > .5 else (X, Y)); w = 150.; k = (math.floor(a * w) + math.floor(c * w)) % 4 < 2; v = 1.10 if k else .92; r *= v; g *= v; b *= v
            if m == 3 or m == 9: h += .00010 * K * f3; ro += .04 * f3
            if m in (2, 7): bru = vn(X * 40, Y * 700, Z * 40, 31); ro += .06 * bru; r *= 1 + .06 * bru; g *= 1 + .06 * bru; b *= 1 + .06 * bru
            ln, sc = lines(x, y, z, nx, ny, nz, m, part[t]); h -= .0011 * K * ln; r *= 1 - .72 * ln; g *= 1 - .72 * ln; b *= 1 - .72 * ln; ro += .2 * ln; h += .0006 * K * sc
            if sc > .05: r += (.24 - r) * sc * .7; g += (.24 - g) * sc * .7; b += (.25 - b) * sc * .7; me += (.8 - me) * sc
            # wear: edges first, then long scratches along the flight, chips at the front
            e = 1. if edge[t] == 1 else 0.; wr = e * min(max((f2 * 1.5 + f1 * 1.0 + .16 + .35 * max(nz, 0.)) * 3.2, 0.), 1.)
            if m == 0 and MET[0] > .5: r += (COL[7, 0] - r) * wr * .8; g += (COL[7, 1] - g) * wr * .8; b += (COL[7, 2] - b) * wr * .8; ro -= .08 * wr; wr = 0.      # bright metal under old bronze
            if BIG: wr = e * min(max((f2 * 2.0 + f1 * 1.6 + .5 * vn(X * 160, Y * 160, Z * 160, 77) - .10) * 2.0, 0.), 1.) * .42
            if m < 5 and m != 3: r += ((.34 if m != 4 else .60) - r) * wr * .62; g += ((.35 if m != 4 else .58) - g) * wr * .62; b += ((.36 if m != 4 else .55) - b) * wr * .62; ro += .10 * wr; h -= .00015 * K * wr
            sr = vn(X * 34, Y * 90, Z * 3.2, 41) * .6 + vn(X * 80, Y * 160, Z * 5., 43) * .4; k = min(max((sr - .50) * 9, 0.), 1.) * min(max(.35 + f1 * 1.6, 0.), 1.)
            if m in (0, 1, 4, 5): r += (.20 - r) * k * .26 * (m != 5); g += (.21 - g) * k * .26 * (m != 5); b += (.22 - b) * k * .26 * (m != 5); ro += .12 * k
            ch = min(max((fbm(X * 95, Y * 95, Z * 95, 51, 3) - .47 + .20 * max(nz, 0.)) * 16, 0.), 1.) * min(max(f1 * 3 + .1, 0.), 1.)
            if m in (0, 1, 4): r += (.30 - r) * ch * .5; g += (.31 - g) * ch * .5; b += (.31 - b) * ch * .5; ro += .15 * ch; h -= .00020 * K * ch
            # salt: dry white veil in calm places, thin runs downwards
            run = vn(X * 60 + .6 * f1, Y * 3., Z * 60, 61); sa = min(max(f1 * 1.2 + f2 * .5 - .08 + .25 * max(run - .2, 0.) + .10 * max(ny, 0.), 0.), 1.)
            if m not in (5, 6, 8): r += (.42 - r) * sa * .075; g += (.44 - g) * sa * .075; b += (.45 - b) * sa * .075; ro += .26 * sa
            out[j, i, 0] = h; out[j, i, 1] = r; out[j, i, 2] = g; out[j, i, 3] = b; out[j, i, 4] = ro; out[j, i, 5] = me; q = 0.
            if m == 6: c = (Z * 60 + X * 9) % 1; c = min(c, 1 - c); q = (.22 + .78 * min(max((c - .06) * 14, 0.), 1.)) * (.80 + .20 * f3); out[j, i, 1] *= .55; out[j, i, 2] *= .45; out[j, i, 3] *= .4      # lamp of small cells
            out[j, i, 6] = q
out = np.zeros((SZ, SZ, 7), np.float32); paint(P, mask, tid, mat, edge, part, out, K, COL, ROU, MET, BIG); M = mat[tid]; M[mask == 0] = -1
for a, c, r in decals(P, M, tid): a = a[..., None] * (1 - .55 * np.clip(gaussian_filter(np.random.default_rng(4).standard_normal((SZ, SZ)), 2) * 2.2 - .55, 0, 1))[..., None]; out[..., 1:4] = out[..., 1:4] * (1 - a) + np.array(c) * a; out[..., 4:5] = out[..., 4:5] * (1 - a) + r * a
ao = zoom(gaussian_filter(d['ao'], .8), SZ / len(d['ao']), order=1); dirt = np.clip(1 - ao, 0, 1) ** 1.3; out[..., 1:4] = out[..., 1:4] * (1 - .35 * dirt[..., None]); out[..., 4] += .18 * dirt; m = mask > 0; f = lambda a: rast.fill(a, m); save = lambda a, n: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(TEX + f'{name}_{n}.png'); g = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.maximum(a, 1e-6) ** (1 / 2.4) - .055)
half = (lambda a: a.reshape(SZ // 2, 2, SZ // 2, 2, -1).mean((1, 3))) if BIG else (lambda a: a); save(np.concatenate([g(np.clip(f(out[..., 1:4]), 0, 1)), f(out[..., 6])[..., None]], -1), 'albedo'); save(half(np.stack([f(ao), f(np.clip(out[..., 4], .04, 1)), f(np.clip(out[..., 5], 0, 1))], -1)), 'orm'); save(half(rast.normal(gaussian_filter(rast.fill(out[..., 0], m), .5), mask, ppm, SZ) * .5 + .5), 'normal'); print(name, 'painted %.0f s' % (time.time() - t0), 'dots per metre', np.median(ppm[m]) * SZ, 'used', m.mean())
