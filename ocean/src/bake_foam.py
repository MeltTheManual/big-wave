"""Tileable foam textures. Run: python tools/run.py cmd python ocean/src/bake_foam.py   (about 1 minute)
foam_a.png  R lace: a film of foam with holes that grew (value > 1-c covers the part c)   G bubbles   B soft patches   A streaks along v
foam_n.png  RG slope of the foam surface (thick film + bubbles), 0.5 = flat, B = hollow light (ambient occlusion)
"""
import os, sys, numpy as np
from scipy import ndimage as nd
from PIL import Image
N = 2048; R = np.random.default_rng(7); OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'tex')
def eq(a):  # equal distribution 0..1
    s = np.sort(a.ravel()[::7]); return np.interp(a, s, np.linspace(0, 1, s.size)).astype('f4')
def spec(slope, lo, hi, ax=1.0, ay=1.0, n=N):  # periodic noise with the energy law k^-slope between the wave numbers lo..hi
    k = np.fft.fftfreq(n) * n; kx, ky = np.meshgrid(k * ax, k * ay); q = np.hypot(kx, ky); q[0, 0] = 1
    a = q ** (-slope) * (1 / (1 + (lo / q) ** 6)) * np.exp(-(q / hi) ** 2); a[0, 0] = 0
    f = np.fft.ifft2(np.fft.fft2(R.standard_normal((n, n))) * a).real; return (f / f.std()).astype('f4')
yy, xx = np.mgrid[0:N, 0:N].astype('f4')
def sample(a, dx, dy, order=1): return nd.map_coordinates(a, [yy + dy, xx + dx], order=order, mode='grid-wrap')
def curl(lo, hi, slope=1.9):  # speed field without sources
    p = spec(slope, lo, hi); dy = np.roll(p, -1, 0) - np.roll(p, 1, 0); dx = np.roll(p, -1, 1) - np.roll(p, 1, 1); m = np.sqrt((dx**2 + dy**2).mean()); return dy / m, -dx / m
def swirl(a, lo, hi, amp, steps):
    u, v = curl(lo, hi)
    dx = np.zeros_like(u); dy = np.zeros_like(u)
    for _ in range(steps): dx, dy = sample(dx, u*amp/steps, v*amp/steps) + u*amp/steps, sample(dy, u*amp/steps, v*amp/steps) + v*amp/steps
    return sample(a, dx, dy)
def stamp(rmin, rmax, count, power, reach, fn, init):
    T = np.full((N, N), init, 'f4'); u = R.random(count); r = (rmin**-power + u * (rmax**-power - rmin**-power)) ** (-1/power)
    for rr, cx, cy in zip(np.sort(r)[::-1], R.random(count)*N, R.random(count)*N):
        w = int(rr * reach) + 2; ix = np.arange(int(cx) - w, int(cx) + w + 1); iy = np.arange(int(cy) - w, int(cy) + w + 1)
        d = np.sqrt((ix - cx)[None, :]**2 + (iy - cy)[:, None]**2).astype('f4'); s = np.ix_(iy % N, ix % N); T[s] = fn(T[s], d, rr)
    return T
# --- lace: round holes push the film together, it stays as threads between them and as thick knots where three holes meet
def net(cells, spread, sharp):  # distance to the 3 nearest holes, each divided by the size of that hole
    n = cells * cells; P = np.stack([(np.repeat(np.arange(cells), cells) + R.random(n)) * N / cells, (np.tile(np.arange(cells), cells) + R.random(n)) * N / cells], 1); w = np.exp(R.standard_normal(n) * spread); c = N / cells
    T = np.full((3, N, N), 9., 'f4')
    for (px, py), ww in zip(P, w):
        m = int(c * (1.1 + 1.0 * ww)) + 2; ix = np.arange(int(px) - m, int(px) + m + 1); iy = np.arange(int(py) - m, int(py) + m + 1); s = np.ix_(iy % N, ix % N)
        d = (np.sqrt((ix - px)[None, :]**2 + (iy - py)[:, None]**2) / (c * ww)).astype('f4'); t0, t1, t2 = (T[i][s] for i in range(3))
        T[0][s] = np.minimum(t0, d); T[1][s] = np.where(d < t0, t0, np.minimum(t1, d)); T[2][s] = np.where(d < t0, t1, np.where(d < t1, t1, np.minimum(t2, d)))
    return np.exp(-(T[1] - T[0]) * sharp) + .8 * np.exp(-(T[2] - T[0]) * sharp * .8) + .10 * T[0]
def z(a): return (a - a.mean()) / a.std()
l1 = swirl(z(net(13, .42, 4.2)), 3, 12, 34, 4); l2 = swirl(z(net(37, .40, 3.6)), 8, 36, 15, 3); l3 = swirl(z(net(96, .35, 3.0)), 20, 90, 6, 2)
patch = spec(1.9, 2, 40); fine = spec(1.2, 40, 700); keep = np.clip(.5 + .5 * l1, 0, 1.6)      # small holes are in the thick film that is left
lace = eq(z(l1) + l2 * (.30 + .42 * keep) + l3 * (.12 + .26 * keep) + .42 * patch + .10 * fine)
# --- bubbles: half balls, many small and few big
B = stamp(2.2, 17, 90000, 2.4, 1.0, lambda t, d, r: np.maximum(t, np.sqrt(np.maximum(0, 1 - (d/r)**2)) * r**.55), 0)
bub = B / np.quantile(B, .998); bub = np.clip(bub, 0, 1)
patchy = eq(swirl(spec(1.75, 2, 200), 2, 10, 90, 4) + .15 * spec(1.1, 20, 300))
# --- streaks: long threads along v that split and join
st = sum(g * spec(1.0, lo, hi, 1.0, an) for g, lo, hi, an in [(1.0, 5, 40, 14.), (.85, 14, 110, 20.), (.6, 40, 420, 26.)])
u, v = curl(2, 9); st = sample(st, u * 16, v * 4); st = eq(st)
rgba = np.stack([lace, bub, patchy, st], -1); Image.fromarray((np.clip(rgba, 0, 1) * 255 + .5).astype('u1'), 'RGBA').save(os.path.join(OUT, 'foam_a.png'))
# --- surface: the film is thick where no hole is near, bubbles sit on it
h = np.clip((lace - .25) / .75, 0, 1) ** .6 * 9 + bub * 5.5 * (.3 + .7 * lace) + 1.6 * nd.gaussian_filter(fine, 1.2, mode='wrap')
gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * .5; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * .5; print('slope rms', np.sqrt((gx**2 + gy**2).mean()))
occ = np.clip(.5 + (h - nd.gaussian_filter(h, 7, mode='wrap')) / 9 * .5 + (h - nd.gaussian_filter(h, 30, mode='wrap')) / 14 * .35, 0, 1)
n = np.stack([np.clip(.5 - gx * .28, 0, 1), np.clip(.5 - gy * .28, 0, 1), occ], -1); Image.fromarray((n * 255 + .5).astype('u1'), 'RGB').save(os.path.join(OUT, 'foam_n.png'))
pv = np.zeros((1024, 2048), 'u1'); g = (np.clip(rgba, 0, 1) * 255).astype('u1')
for i, c in enumerate([.75, .45, .22]): pv[0:512, i*512:(i+1)*512] = np.clip((lace[:512, :512] - (1-c)) / .18, 0, 1) * 255
pv[0:512, 1536:] = g[:512, :512, 1]; pv[512:, 0:512] = g[::4, ::4, 2]; pv[512:, 512:1024] = g[::4, ::4, 3]; pv[512:, 1024:1536] = g[::4, ::4, 0]; pv[512:, 1536:] = (occ[:512, :512] * 255).astype('u1')
Image.fromarray(pv).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'preview_foam.png'))
