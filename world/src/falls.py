"""Waterfalls: start where a gully leaves the high ground, follow the water down, keep the longest steep drops that he can see. Out: ../data/falls.json (list of paths x, y, z, sun). Uses the files that land_bake.py parks in work/."""
import numpy as np, cv2, json, os
import cv2; cv2.setNumThreads(2)
from land_shape import W, X0, Z0
g = lambda n: np.load(f'{W}/park_{n}.npy', mmap_mode='r'); dem, area, slope, dry, shp = g('dem'), g('area0'), g('slope'), g('dry'), g('shp'); dx = 8192 / dem.shape[1]; h = cv2.GaussianBlur(np.array(dem), (0, 0), 1.2)
def visible(x, y, z): # straight line from the zone to the point stays over the ground
    ok = 0
    for vx in (-300, 0, 300): t = np.linspace(.1, .97, 260); X, Z, Y = vx + (x - vx) * t, z * t, 3 + (y + 3 - 3) * t; i = ((X - X0) / dx).astype(int); j = ((Z - Z0) / dx).astype(int); ok += (dem[j, i] < Y + 1.5).all()
    return ok >= 1
c = np.argwhere((np.array(area) > 900) & (np.array(slope) > 1.05) & (h > 130) & (np.array(dry) < .3)); print('starts', len(c)); c = c[np.argsort(-h[c[:, 0], c[:, 1]])]; used = np.zeros(h.shape, bool); F = []
for j, i in c:
    if used[j, i] or X0 + i * dx < -1500 or X0 + i * dx > 3300: continue
    P = [(j, i)]; a, b = j, i
    for _ in range(300):
        w = h[a - 1:a + 2, b - 1:b + 2]; q = np.unravel_index(w.argmin(), (3, 3)); n = (a + q[0] - 1, b + q[1] - 1)
        if n == (a, b): break
        a, b = n; P.append(n)
        if len(P) > 14 and h[P[-14]] - h[a, b] < 14 * dx * .6: break
    for q in P: used[max(q[0] - 25, 0):q[0] + 25, max(q[1] - 25, 0):q[1] + 25] = True
    P = P[:-8]
    if len(P) < 12: continue
    drop = h[P[0]] - h[P[-1]]; m = P[len(P) // 2]
    if drop > 45 and visible(X0 + m[1] * dx, h[m], Z0 + m[0] * dx): F.append((drop, P))
F.sort(key=lambda f: -f[0]); S = []
for d, P in F:
    x = X0 + P[0][1] * dx
    if all(abs(x - y) > 230 for y, _, _ in S): S.append((x, d, P))
    if len(S) == 9: break
json.dump([[v for a, b in P for v in [[float(X0 + (b + .5) * dx), float(h[a, b]), float(Z0 + (a + .5) * dx), float(np.clip((h[a, b] + 4 - shp[a, b]) / 9 + .25, 0, 1))]]] for _, _, P in S], open(os.path.dirname(os.path.abspath(__file__)) + '/../data/falls.json', 'w')); print([(int(x), int(d), len(P)) for x, d, P in S])
