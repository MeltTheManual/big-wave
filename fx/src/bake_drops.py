"""Writes the DROP FIELD into layer 9 of tex/sheet.png. Run: python tools/run.py cmd python fx/src/bake_drops.py   (after bake_spray.py sheet)
Every drop has a rank between 0 and 1. alpha = rank (evened out, so that exactly the share D of all pixels has alpha > 1 - D). A shader that knows only the density D
of the water draws the drops with rank > 1 - D: a closed white mass at the root, fewer and fewer single drops outside. rg = slope of the round drop, b = its height."""
import os, math, numpy as np, cv2
from numba import njit
from scipy.ndimage import gaussian_filter
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tex')); T = 1024; rng = np.random.default_rng(11)
@njit(cache=False)
def draw(x, y, r, u, V, Z, GX, GY):
    for i in range(x.size):
        R = r[i]; n = int(R) + 2; ix, iy = int(x[i]), int(y[i])
        for b in range(iy - n, iy + n + 1):
            for a in range(ix - n, ix + n + 1):
                dx = a + .5 - x[i]; dy = b + .5 - y[i]; d = math.sqrt(dx * dx + dy * dy); e = min(max(R - d + .5, 0.), 1.)
                if e <= 0: continue
                v = u[i] * e; p, q = b % T, a % T
                if v > V[p, q]: V[p, q] = v; h = math.sqrt(max(1 - (d / (R + .5)) ** 2, 0.)); Z[p, q] = h; k = 1 / (R + .5); GX[p, q] = dx * k; GY[p, q] = dy * k
def noise(s):
    n = gaussian_filter(rng.standard_normal((T, T)), s, mode='wrap'); return n / n.std()
dens = np.exp(.22 * noise(40) + .22 * noise(14) + .2 * noise(5)); c = np.cumsum(dens.ravel()); N = 150000; i = np.searchsorted(c, rng.random(N) * c[-1]); x = i % T + rng.random(N); y = i // T + rng.random(N)
r0, r1, p = .62, 3.2, 2.6; q = rng.random(N); r = (r0 ** (1 - p) + q * (r1 ** (1 - p) - r0 ** (1 - p))) ** (1 / (1 - p))      # many fine drops, few large ones
# rank: random, but drops in dense places come first, so clusters stay clusters
l = np.log(dens.ravel()[i]); u = np.clip(.5 + .07 * (l - l.mean()) / l.std() + .46 * (rng.random(N) - .5) * 2, .02, 1)
V = np.zeros((T, T)); Z = np.zeros((T, T)); GX = np.zeros((T, T)); GY = np.zeros((T, T)); draw(x, y, r, u, V, Z, GX, GY); print('covered', (V > 0).mean())
hole = V <= 0; V[hole] = -1 + .1 * noise(3)[hole]; k = np.argsort(V.ravel()); A = np.empty(T * T); A[k] = (np.arange(T * T) + .5) / (T * T); A = A.reshape(T, T)
o = np.stack([.5 + .5 * GX, .5 + .5 * GY, Z, A], -1); o = np.clip(o * 255 + .5, 0, 255).astype(np.uint8)
s = cv2.imread('sheet.png', -1); s[2 * T:3 * T, T:2 * T] = o[..., [2, 1, 0, 3]]; cv2.imwrite('sheet.png', s); print('ok', s.shape)
