"""3D foam for the white water, 128^3, tileable, saved as 128 slices in one PNG (16 x 8) for Godot's Texture3D importer.
R = thickness of clumps after they were rolled in a turbulent flow (real folds and threads, not balls)   G = fine clots   Run: python tools/run.py cmd python ocean/src/bake_puff.py
"""
import os, numpy as np
from scipy import ndimage as nd
from PIL import Image
N = 128; R = np.random.default_rng(3); H = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(os.path.dirname(H), 'tex')
k = np.fft.fftfreq(N) * N; kz, ky, kx = np.meshgrid(k, k, k, indexing='ij'); q = np.sqrt(kx**2 + ky**2 + kz**2); q[0, 0, 0] = 1
def noise(slope, lo, hi):
    a = q ** -slope / (1 + (lo / q) ** 6) * np.exp(-(q / hi) ** 2); a[0, 0, 0] = 0; f = np.fft.ifftn(np.fft.fftn(R.standard_normal((N,) * 3)) * a).real; return (f / f.std()).astype('f4')
def flow(lo, hi):  # rotation of a random vector field: turbulence with the 5/3 law
    A = [np.fft.fftn(noise(2.83 + 1, lo, hi)) for _ in range(3)]; g = [1j * kx, 1j * ky, 1j * kz]; c = [g[1] * A[2] - g[2] * A[1], g[2] * A[0] - g[0] * A[2], g[0] * A[1] - g[1] * A[0]]
    v = [np.fft.ifftn(x).real.astype('f4') for x in c]; m = np.sqrt(sum((x**2).mean() for x in v)); return [x / m for x in v]
Z, Y, X = np.mgrid[0:N, 0:N, 0:N].astype('f4')
def move(a, v, amp, steps):
    for _ in range(steps): a = nd.map_coordinates(a, [Z + v[2] * amp, Y + v[1] * amp, X + v[0] * amp], order=1, mode='grid-wrap')
    return a
def balls(n, rmin, rmax, power):  # clots of foam of all sizes, closest wins
    u = R.random(n); r = (rmin**-power + u * (rmax**-power - rmin**-power)) ** (-1 / power); T = np.zeros((N,) * 3, 'f4')
    for rr, c in zip(r, R.random((n, 3)) * N):
        w = int(rr) + 1; i = [np.arange(int(a) - w, int(a) + w + 1) for a in c]; d2 = ((i[0] - c[0])[:, None, None]**2 + (i[1] - c[1])[None, :, None]**2 + (i[2] - c[2])[None, None, :]**2) / rr**2
        s = np.ix_(*[x % N for x in i]); T[s] = np.maximum(T[s], np.sqrt(np.maximum(0, 1 - d2)).astype('f4') * (rr / rmax) ** .35)
    return T
def eq(a): s = np.sort(a.ravel()[::11]); return np.interp(a, s, np.linspace(0, 1, s.size)).astype('f4')
v1, v2 = flow(1.5, 9), flow(5, 30)
big = balls(420, 7, 26, 1.6); big = move(big, v1, 2.2, 5); big = move(big, v2, .9, 3); big = eq(big + .10 * noise(1.9, 6, 40))
fin = balls(9000, 2.0, 8, 1.8); fin = move(fin, v2, .8, 3); fin = eq(fin + .10 * noise(1.5, 12, 60))
sheet = np.zeros((8 * N, 16 * N, 2), 'u1')
for z in range(N): r, c = divmod(z, 16); sheet[r*N:(r+1)*N, c*N:(c+1)*N, 0] = big[z] * 255; sheet[r*N:(r+1)*N, c*N:(c+1)*N, 1] = fin[z] * 255
# B = billows: round heads of foam of three sizes, creases between them (union of balls)
from scipy.spatial import cKDTree
warp = [noise(2.2, 2, 14) * 1.7 for _ in range(3)]; P = np.stack([(Z + warp[0]).ravel(), (Y + warp[1]).ravel(), (X + warp[2]).ravel()], 1) % N
def heads(c, spread):
    g = np.stack(np.meshgrid(*[np.arange(c)] * 3, indexing='ij'), -1).reshape(-1, 3); p = (g + R.random(g.shape)) * N / c % N; r = N / c * np.clip(np.exp(R.standard_normal(len(p)) * spread), .75, 1.22); d, i = cKDTree(p, boxsize=N).query(P.astype('f8'), k=20)   # 20: every head that covers a point is in the list, or hard edges appear
    return np.sqrt(np.maximum(0, 1 - (d / (r[i] * 1.05)) ** 2)).__mul__(r[i] / r.mean()).max(1).reshape(N, N, N).astype('f4')
bil = eq(heads(4, .22) * .62 + heads(9, .22) * .27 + heads(19, .2) * .11); bsheet = np.zeros((8 * N, 16 * N, 1), 'u1')
for z in range(N): r_, c_ = divmod(z, 16); bsheet[r_*N:(r_+1)*N, c_*N:(c_+1)*N, 0] = bil[z] * 255
Image.fromarray((np.hstack([bil[0], bil[40], bil[80], bil[:, 30]]) * 255).astype('u1')).resize((2048, 512)).save(os.path.join(H, 'preview_billow.png'))
rgb = np.dstack([sheet, bsheet]); Image.fromarray(rgb, 'RGB').save(os.path.join(OUT, 'puff.png'))
Image.fromarray(np.hstack([big[0], fin[0], big[40], fin[40]]).__mul__(255).astype('u1')).resize((2048, 512)).save(os.path.join(H, 'preview_puff.png'))
