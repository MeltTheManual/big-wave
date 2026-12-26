"""Small own picture maker (numba, z-buffer): grey or coloured mesh from many views in seconds, without Blender. shots(V, tris, N, out.jpg, views, col=None)"""
import numpy as np, math
from numba import njit
from PIL import Image
VIEWS = {'top': ((0, 62, -.01), (0, 0, -6), 40), 'under': ((0, -62, -.01), (0, 0, -6), 40), 'front': ((0, 3, 60), (0, 0, 0), 40), 'side': ((60, 6, 0), (0, 0, -8), 40), 'three': ((26, 14, 34), (0, 0, 1), 40), 'low': ((14, -14, 30), (0, 0, 3), 40), 'face': ((7, 3, 24), (0, 0, 8), 40), 'eye': ((12.5, 1.6, 12), (5, .4, 8), 40), 'back': ((-18, 13, -32), (0, 0, -4), 40), 'belly': ((5, -17, 10), (0, 0, 2), 46), 'mouth': ((0, -1, 24), (0, -.5, 8), 34)}
@njit(cache=True, fastmath=True)
def draw(P, T, N, C, w, h, L, L2, img, zb):
    for i in range(len(T)):
        a, b, c = T[i, 0], T[i, 1], T[i, 2]
        if P[a, 2] < .05 or P[b, 2] < .05 or P[c, 2] < .05: continue
        x0, y0, x1, y1, x2, y2 = P[a, 0], P[a, 1], P[b, 0], P[b, 1], P[c, 0], P[c, 1]; d = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if d == 0: continue
        for y in range(max(0, int(min(y0, y1, y2))), min(h - 1, int(max(y0, y1, y2)) + 1) + 1):
            for x in range(max(0, int(min(x0, x1, x2))), min(w - 1, int(max(x0, x1, x2)) + 1) + 1):
                px, py = x + .5, y + .5; w1 = ((px - x0) * (y2 - y0) - (x2 - x0) * (py - y0)) / d; w2 = ((x1 - x0) * (py - y0) - (px - x0) * (y1 - y0)) / d; w0 = 1 - w1 - w2
                if w0 < 0 or w1 < 0 or w2 < 0: continue
                iz = w0 / P[a, 2] + w1 / P[b, 2] + w2 / P[c, 2]
                if iz <= zb[y, x]: continue
                zb[y, x] = iz; nx = w0 * N[a, 0] + w1 * N[b, 0] + w2 * N[c, 0]; ny = w0 * N[a, 1] + w1 * N[b, 1] + w2 * N[c, 1]; nz = w0 * N[a, 2] + w1 * N[b, 2] + w2 * N[c, 2]; g = 1 / math.sqrt(nx * nx + ny * ny + nz * nz + 1e-12); nx *= g; ny *= g; nz *= g
                s = .80 * max(0., nx * L[0] + ny * L[1] + nz * L[2]) + .25 * max(0., nx * L2[0] + ny * L2[1] + nz * L2[2]) + .16 + .10 * ny
                if d > 0: s *= .35      # back side: dark, shows holes
                for k in range(3): img[y, x, k] = s * (w0 * C[a, k] + w1 * C[b, k] + w2 * C[c, k])
def view(V, T, N, eye, to, fov, size=(960, 600), col=None):
    w, h = size[0] * 2, size[1] * 2; e, t = np.array(eye, float), np.array(to, float); f = t - e; f /= np.linalg.norm(f); r = np.cross(f, [0, 1., 0]); r /= np.linalg.norm(r); u = np.cross(r, f); R = V - e; z = R @ f; k = h / 2 / math.tan(math.radians(fov) / 2); P = np.stack([w / 2 + (R @ r) / np.maximum(z, 1e-3) * k, h / 2 - (R @ u) / np.maximum(z, 1e-3) * k, z], 1)
    img = np.empty((h, w, 3)); img[:] = np.array([.10, .30, .34]) + np.linspace(.25, 0, h)[:, None, None]; zb = np.zeros((h, w)); L = np.array([-.45, .75, .45]); L /= np.linalg.norm(L); L2 = np.array([.7, -.5, .4]); C = np.full((len(V), 3), .62) if col is None else col; draw(P, T, N, C, w, h, L, L2, img, zb); img = np.clip(img, 0, 1) ** (1 / 2.0); return Image.fromarray((img * 255).astype(np.uint8)).resize(size, Image.LANCZOS)
def tris(Q): return np.concatenate([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]])
def shots(V, T, N, out, views, col=None, cols=2, size=(960, 600)):
    n = len(views); S = Image.new('RGB', (cols * size[0], (n + cols - 1) // cols * size[1]))
    for i, v in enumerate(views): e, t, f = VIEWS[v] if isinstance(v, str) else v; S.paste(view(V.astype(float), T, N.astype(float), e, t, f, size, col), (i % cols * size[0], i // cols * size[1]))
    S.save(out, quality=92)
