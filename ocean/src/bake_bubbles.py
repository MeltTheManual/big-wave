"""foam_b.png: a raft of real bubbles, tile 0.8 m, 0.4 mm per point. Bubbles that touch share flat walls (power diagram), as in real foam.
RG slope of the bubble domes (0.5 = flat)   B light: froth of tiny bubbles is white, big bubbles are clear with a bright rim   A one value per bubble, equal distribution: a threshold cuts whole bubbles
Run: python tools/run.py --timeout=500 cmd python ocean/src/bake_bubbles.py
"""
import os, numpy as np; from PIL import Image; from scipy import ndimage as nd
N = 2048; R = np.random.default_rng(12); H = os.path.dirname(os.path.abspath(__file__))
best = np.full((N, N), -1e9, 'f4'); second = best.copy(); rad = np.ones((N, N), 'f4'); nx = np.zeros((N, N), 'f4'); ny = nx.copy(); idv = nx.copy()
k = np.fft.fftfreq(N) * N; q = np.hypot(*np.meshgrid(k, k)); q[0, 0] = 1; dens = np.fft.ifft2(np.fft.fft2(R.standard_normal((N, N))) * q**-1.6 * np.exp(-(q / 60)**2) * (q > 1.5)).real; dens = np.argsort(np.argsort(dens[::8, ::8].ravel())).reshape(256, 256) / 65536   # where big bubbles collect
def add(r, cx, cy, v):
    w = int(r * 1.5) + 2; ix = np.arange(int(cx) - w, int(cx) + w + 1); iy = np.arange(int(cy) - w, int(cy) + w + 1); s = np.ix_(iy % N, ix % N); dx = (ix - cx)[None, :].astype('f4'); dy = (iy - cy)[:, None].astype('f4')
    p = (r * r - dx * dx - dy * dy) / (2 * r); b, c = best[s], second[s]; m = p > b; second[s] = np.where(m, b, np.maximum(c, p)); best[s] = np.where(m, p, b); rad[s] = np.where(m, r, rad[s]); idv[s] = np.where(m, v, idv[s]); nx[s] = np.where(m, dx / r, nx[s]); ny[s] = np.where(m, dy / r, ny[s])
g = 5.2; n = int(N / g)      # froth: a jittered grid of tiny bubbles fills everything
for j in range(n):
    for i in range(n): add(R.uniform(2.2, 4.6), (i + R.uniform(0.05, .95)) * N / n, (j + R.uniform(0.05, .95)) * N / n, R.random())
c = 0
while c < 15000:
    r = 5 * (1 - R.random()) ** (-1 / 2.1); x, y = R.random(2) * N
    if r > 46 or R.random() > dens[int(y / 8) % 256, int(x / 8) % 256] ** (.6 + r / 14): continue
    add(r, x, y, R.random()); c += 1
wall = np.clip((best - second) / np.minimum(rad * .16 + .8, 3.2), 0, 1); d = np.clip(np.hypot(nx, ny), 0, 1); big = np.clip((rad - 4.5) / 16, 0, 1) ** .6
sl = np.clip(d / np.sqrt(np.maximum(1 - (d * .86)**2, .05)), 0, 1.6) / np.maximum(d, 1e-3); sx = nx * sl; sy = ny * sl; print('slope rms', np.sqrt((sx**2 + sy**2).mean()), 'big share', (big > .3).mean())
light = (1 - .62 * big) * (.80 + .20 * wall) + big * (.55 * (1 - wall) + .30 * d**3); light += .05 * (idv - .5)
val = idv * .72 + .28 * (1 - big); u = np.sort(val.ravel()[::17]); val = np.interp(val, u, np.linspace(0, 1, u.size))
o = np.stack([.5 + sx * .3, .5 + sy * .3, light, val], -1); o = np.stack([nd.gaussian_filter(o[..., i], .55, mode='wrap') for i in range(4)], -1)
Image.fromarray((np.clip(o, 0, 1) * 255 + .5).astype('u1'), 'RGBA').save(os.path.join(os.path.dirname(H), 'tex', 'foam_b.png'))
L = np.array([.5, -.6, .62]); nn = np.stack([sx, sy, np.ones_like(sx)], -1); nn /= np.linalg.norm(nn, axis=-1, keepdims=True); sh = np.clip(light * (.45 + .65 * np.clip(nn @ L, 0, 1)) + .5 * np.clip(nn @ L, 0, 1)**40, 0, 1)
Image.fromarray((np.hstack([sh[:900, :900], np.repeat(np.repeat(sh[:450, :450], 2, 0), 2, 1)]) * 255).astype('u1')).save(os.path.join(H, 'preview_bubbles.png'))
