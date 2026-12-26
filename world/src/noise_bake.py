"""tex/noise.png: 512 x 512, tiles. r = billows (fbm of cells), g = soft clouds, b = fine foam cells, a = streaky soft noise. tex/foam.png: 1024 tile, r = lace, g = thick foam relief, b = broken patches"""
import numpy as np, cv2, os
import cv2; cv2.setNumThreads(2)
from numba import njit, prange
T = os.path.dirname(os.path.abspath(__file__)) + '/../tex'
def fbm(n, beta, seed, ax=1.):
    r = np.random.default_rng(seed); f = np.fft.fft2(r.normal(size=(n, n))); k = np.hypot(np.fft.fftfreq(n)[:, None] * n * ax, np.fft.fftfreq(n)[None] * n / ax); k[0, 0] = 1; g = np.fft.ifft2(f / np.maximum(k, 2.2) ** beta).real; g = g - g.mean(); g /= g.std(); return np.clip(.5 + g * .17, 0, 1)
@njit(parallel=True)
def cells(n, m, P, wx, wy):
    a = np.empty((n, n, 2), np.float32)
    for j in prange(n):
        for i in range(n):
            x = (i + .5) / n * m + wx[j, i]; y = (j + .5) / n * m + wy[j, i]; d1 = 9.; d2 = 9.; cx = int(np.floor(x)); cy = int(np.floor(y))
            for q in range(-1, 2):
                for p in range(-1, 2):
                    k = P[(cy + q) % m, (cx + p) % m]; d = np.hypot(cx + p + k[0] - x, cy + q + k[1] - y)
                    if d < d1: d2 = d1; d1 = d
                    elif d < d2: d2 = d
            a[j, i, 0] = d1; a[j, i, 1] = d2
    return a
def cel(n, m, seed, w=0.): r = np.random.default_rng(seed); return cells(n, m, r.uniform(0, 1, (m, m, 2)), (fbm(n, 1.7, seed + 1) - .5) * w * 4, (fbm(n, 1.7, seed + 2) - .5) * w * 4)
n = 512; bil = sum(.55 ** k * np.clip(1 - cel(n, 5 * 2 ** k, 10 + k)[..., 0], 0, 1) for k in range(4)); bil = (bil - bil.min()) / (bil.max() - bil.min()); fin = np.clip(1 - cel(n, 34, 40)[..., 0], 0, 1)
cv2.imwrite(T + '/noise.png', (np.dstack([fin, fbm(n, 1.75, 3), bil, fbm(n, 1.5, 4, 2.2)]) * 255).astype(np.uint8))
n = 1024; lace = 0
for k, (m, s, w) in enumerate(((9, 1., .9), (19, .8, .7), (43, .6, .5))): c = cel(n, m, 60 + k, w); e = c[..., 1] - c[..., 0]; lace = np.maximum(lace, s * np.exp(-e * (5.5 + 2 * k)))
rel = sum(.6 ** k * np.clip(1 - cel(n, 14 * 2 ** k, 80 + k, .3)[..., 0], 0, 1) for k in range(4)); rel = (rel - rel.min()) / (rel.max() - rel.min()); cv2.imwrite(T + '/foam.png', (np.dstack([fbm(n, 1.35, 7), rel, np.clip(lace, 0, 1)]) * 255).astype(np.uint8))
# tex/sand.png: rg = slope of the sand ripples (tile 22 m), b = grains and shells (tile 3 m), a = trodden sand (height, tile 9 m). From Poly Haven aerial_beach_01 and coast_sand_01
D = os.path.dirname(os.path.abspath(__file__)) + '/dl/tex/'; a = cv2.imread(D + 'aerial_beach_01_nor_gl.jpg'); b = cv2.cvtColor(cv2.imread(D + 'coast_sand_01_Diffuse.jpg'), cv2.COLOR_BGR2GRAY).astype(np.float32); m = np.tile(b, (3, 3)); m = cv2.GaussianBlur(cv2.resize(m, None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA), (0, 0), 30); m = cv2.resize(m, (6144, 6144))[2048:4096, 2048:4096]; g = np.clip(b / m * .5, 0, 1)
c = cel(2048, 23, 120, .35)[..., 0]; d = cel(2048, 41, 121, .3)[..., 0]; tr = np.clip(1 - .55 * np.exp(-(c / .28) ** 2) - .35 * np.exp(-(d / .25) ** 2), 0, 1); cv2.imwrite(T + '/sand.png', np.dstack([(g * 255), a[..., 1], a[..., 2], tr * 255]).astype(np.uint8))
