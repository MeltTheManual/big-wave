"""Turns work/trees.npy into data/plants.bin: 8 sectors, first palms and hedge, then mixed (so lower quality can cut the end), each: int32 count, then 16 floats per plant (transform 3 x 4, then cell of the atlas, sun, sky, colour number)."""
import numpy as np, json, os
from drawn import drawn
H = os.path.dirname(os.path.abspath(__file__)); os.makedirs(H + '/../data', exist_ok=True); t = np.load(H + '/work/trees.npy'); J = json.load(open(H + '/work/plant_sizes_n.json')); fill = np.array([j[1] for j in J]); r = np.random.default_rng(4); n = len(t); k = t[:, 9].astype(int); cell = np.zeros(n, int); hgt = np.zeros(n)
u = r.uniform(0, 1, n); v = r.uniform(0, 1, n)
x, z = t[:, 0], t[:, 2]; ins = t[:, 11]; ss = lambda a, b, v: (lambda q: q * q * (3 - 2 * q))(np.clip((v - a) / (b - a), 0, 1))
# openings: grass and red earth between the trees. The same formula paints the ground in shaders/land.gdshader
op = np.sin(x / 83 + 1.7 * np.sin(z / 61)) * np.sin(z / 97 + 1.3 * np.sin(x / 71 + 2)) + .5 * np.sin(x / 31 + 2 * np.sin(z / 23)) * np.sin(z / 37 + x / 53); op = ss(.30, .62, op) * ss(70, 170, ins)
grp = .5 + .5 * np.sin(x / 47 + 2.1 * np.sin(z / 39)) * np.sin(z / 58 + 1.9 * np.sin(x / 66))      # families of trees stand together
def put(m, table):   # table: share, cell, height from, height to, power (large = most of them small)
    c = np.cumsum([w[0] for w in table]); c = c / c[-1]; j = np.searchsorted(c, np.clip(u * .75 + .25 * grp, 0, .9999)); T = np.array([w[1:] for w in table])[np.minimum(j, len(table) - 1)]
    cell[m] = T[m, 0].astype(int); hgt[m] = (T[:, 1] + (T[:, 2] - T[:, 1]) * v ** T[:, 3])[m]
put(k == 1, [(1, c, 7.5, 17, 1.4) for c in range(5)])
put(k == 0, [(9, 14, 1.6, 4.5, 1.5), (8, 10, 4, 15, 1.9), (3, 0, 9, 17, 1.2), (12, 13, 3.5, 12.5, 1.7), (14, 8, 5, 12, 1.6), (4, 2, 9, 19, 1.2), (5, 7, 12, 22, 1.5), (7, 5, 5, 13, 1.6), (4, 9, 6, 15, 1.6), (6, 6, 4, 11, 1.6), (6, 12, 1.5, 4, 1.4)])
put(k == 3, [(20, 14, .9, 3.6, 1.8), (9, 11, .9, 3, 1.5), (9, 13, 2, 8, 2.3), (2, 9, 3.5, 9, 1.7), (12, 8, 2.6, 7.5, 1.8), (5, 10, 2.5, 10, 2.2), (1.5, 7, 7, 14, 1.6), (2, 3, 7, 13, 1.2), (9, 12, .9, 2.8, 1.5), (4, 6, 2.5, 7, 1.8)])
put(k == 4, [(5, 15, .7, 1.8, 1.3), (3, 14, 1.2, 3.0, 1.4), (1, 12, 1, 2.4, 1.2)])
put(k == 2, [(6, 14, 1.6, 4.6, 1.5), (2, 11, 1.4, 3.2, 1.5), (5, 8, 2.4, 6.5, 1.6)])      # on an outline only thickets that are closed down to the ground
hi = (t[:, 1] > 130) & np.isin(cell, (0, 1, 2, 3, 4, 5, 7, 9)); cell[hi] = np.where(v[hi] > .8, 8, 14); hgt[hi] = 1.2 + 2.2 * v[hi]      # no single tall tree on a ridge: it looked like an umbrella
b = k == 2; hgt[b] *= (1 - .5 * t[b, 6]) * (1 - .35 * t[b, 7]); hgt[k == 3] *= 1 - .4 * t[k == 3, 7]; hgt *= 1 - .25 * op * (cell > 4); hgt[k == 3] *= 1 - .45 * ss(110, 260, t[k == 3, 1])
cl = lambda c, q: np.sin(x / c + 3.1 * np.sin(z / c * .7 + q)) * np.sin(z / c * 1.3 + 2.3 * np.sin(x / c * .9 + q)); hgt[b] *= np.clip(1 + .75 * cl(17., 1.)[b], .35, 1.7)      # groups: high here, almost bare there
keep = (t[:, 1] > .8) & ~(b & (cl(11., 4.) < -.12)) & ~((k == 4) & ((ins < 34) | (cl(5., 2.) < -.25))) & ~(b & (r.uniform(0, 1, n) < .7 * t[:, 6] + .75 * t[:, 7])) & ~(((k == 0) | (k == 3)) & (r.uniform(0, 1, n) < .94 * op))
g = np.floor(t[:, [0, 2]] / np.where(k == 4, 1.2, np.where(np.isin(cell, (8,)) , 5.5, 3.4))[:, None]).astype(int); _, i = np.unique(g[:, 0] * 100003 + g[:, 1], return_index=True); m = np.zeros(n, bool); m[i] = True; keep &= m
sink = np.where(cell < 5, 0, np.where(np.isin(cell, (11, 12)), .2, np.where(np.isin(cell, (8, 14, 15)), .10, .04)))
size = hgt / fill[cell]
# stand on the drawn triangles: the lowest of three places across the view (the card is as wide as the plant), so there is never sky under a plant
d = np.maximum(np.hypot(x, z), 1); w = size * np.where(cell < 5, .05, .20); hs = np.stack([drawn(x + z / d * w * e, z - x / d * w * e) for e in (-1, 0, 1)]); base = np.where(np.isnan(hs).any(0), t[:, 1], hs.min(0)); high = (k == 2) | (t[:, 1] > 130); base = np.where(high, base, np.where(np.isnan(hs[1]), t[:, 1], np.minimum(hs[1], t[:, 1])))
g_ = (t[:, 1] - base)[keep & (k == 2)]; print('outline: old foot over the drawn land, m: median %.1f  95%% %.1f  max %.1f' % (np.median(g_), np.percentile(g_, 95), g_.max())); sink = np.where(high & (cell > 4), np.maximum(sink, .20), sink)
edge = high & (hs[1] - base > .75 * hgt); keep &= ~edge; print('left out on sharp edges', int(edge.sum()))
o = np.zeros((n, 16), np.float32); o[:, 0] = o[:, 5] = o[:, 10] = size; o[:, 3] = x; o[:, 7] = base - .02 * size - .1 - hgt * sink; o[:, 11] = z; o[:, 12] = cell; o[:, 13] = t[:, 3]; o[:, 14] = t[:, 4]; o[:, 15] = r.uniform(0, 1, n)
print('height of the plants: ', np.percentile(hgt[keep & (k == 0)], (5, 25, 50, 75, 95)).round(1)); print('screen area of cards', float((size[keep] ** 2).sum() / 1e6))
o = o[keep]; an = np.arctan2(o[:, 3], o[:, 11]); q = np.clip(((an / np.radians(100) + 1) * 4).astype(int), 0, 7)
with open(H + '/../data/plants.bin', 'wb') as f:
    for s in range(8): x = o[q == s]; x = x[np.argsort(np.where(np.isin(x[:, 12], (0, 1, 2, 3, 4)), -1, np.where(x[:, 12] == 15, 0, r.uniform(0, 1, len(x)))))]; f.write(np.int32(len(x)).tobytes()); f.write(x.tobytes())
print('plants', len(o), [int((q == s).sum()) for s in range(8)], 'palms', int((o[:, 12] < 5).sum()))
