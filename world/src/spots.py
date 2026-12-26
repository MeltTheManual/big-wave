"""Places for houses, tower, rocks and driftwood on the ground: ../data/spots.json"""
import numpy as np, json, os
from land_shape import W, X0, Z0, shore, ss
g = np.load(W + '/ground.npy'); dx = 8192 / g.shape[1]; r = np.random.default_rng(6); H = lambda x, z: float(g[int((z - Z0) / dx), int((x - X0) / dx)]); sh = lambda x: float(shore(np.float64(x))); o = {'houses': [], 'rocks': [[], [], [], []]}
for n, x, d, a in (('house_a', -250, 74, .1), ('house_b', 215, 82, -.25), ('house_a', 262, 96, -.2), ('house_b', 640, 78, .1), ('house_a', -690, 88, .25), ('tower', 40, 30, .05), ('tower', 560, 28, 0.)): z = sh(x) + d; o['houses'].append([n, x, H(x, z) + (0.35 if n == 'tower' else .1), z, a])
def rock(k, x, z, s): o['rocks'][k].append([x, H(x, z) - .15 * s, z, s, r.uniform(0, 6.3), r.uniform(-.4, .4), r.uniform(-.4, .4)])
for _ in range(620): x = r.uniform(-2750, -1080); rock(r.integers(0, 3), x, sh(x) + r.normal(0, 7) - 2, r.gamma(2.2, .9) + .6)       # foot of the cape
for c, n, w in ((-820, 46, 60), (-420, 22, 26), (110, 16, 18), (395, 40, 34), (905, 34, 42), (1480, 60, 120), (2300, 120, 380)):
    for _ in range(n): x = c + r.normal(0, w * .6); rock(r.integers(0, 3), x, sh(x) + r.normal(-2, 6), r.gamma(2., .55) + .35)
for _ in range(34): x = r.uniform(-1000, 1500); z = sh(x) + r.uniform(16, 30); o['rocks'][3].append([x, H(x, z) + .05, z, r.uniform(.5, 1.5), r.uniform(0, 6.3), 0, 0])
# lighthouse: on the front of the cape, a flat place that he can see from the zone. Lamps: along the beach and on the lower slope
best = None
for x in np.arange(-2450, -1650, 6.):
    z0 = sh(x)
    for d in np.arange(25, 260, 6.):
        z = z0 + d; h = H(x, z); f = abs(H(x + 7, z) - h) + abs(H(x - 7, z) - h) + abs(H(x, z + 7) - h) + abs(H(x, z - 7) - h); t = np.linspace(.15, .985, 200); ok = all(H(x * k, z * k) < 3 + (h + 14 - 3) * k for k in t)
        if ok and 25 < h < 130:
            q = f - .10 * h + .012 * abs(x + 2150)
            if best is None or q < best[0]: best = (q, x, h, z, f)
print('lighthouse', best); o['lighthouse'] = [float(best[1]), float(best[2]) - 1., float(best[3])]
o['lamps'] = [[float(x), H(x, sh(x) + d) + 3.2, sh(x) + d] for x, d in zip(r.uniform(-900, 1100, 16), r.uniform(60, 190, 16))]
json.dump(o, open(os.path.dirname(os.path.abspath(__file__)) + '/../data/spots.json', 'w'))
