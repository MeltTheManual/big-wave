"""Draws corner values of a mesh into its picture sheet (numba), fills the rest, makes normals from a height."""
import numpy as np, math
from numba import njit
@njit(cache=True, fastmath=True)
def raster(uv, vals, size, out, mask, tid):
    k = vals.shape[2]
    for i in range(len(uv)):
        x0, y0, x1, y1, x2, y2 = uv[i, 0, 0] * size - .5, (1 - uv[i, 0, 1]) * size - .5, uv[i, 1, 0] * size - .5, (1 - uv[i, 1, 1]) * size - .5, uv[i, 2, 0] * size - .5, (1 - uv[i, 2, 1]) * size - .5; d = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(d) < 1e-9: continue
        e = 1.2 / max(1e-6, math.sqrt(abs(d)))     # a little over the edge, so that the border has no gaps
        e = min(e, .6)
        for y in range(max(0, int(min(y0, y1, y2)) - 1), min(size - 1, int(max(y0, y1, y2)) + 2) + 1):
            for x in range(max(0, int(min(x0, x1, x2)) - 1), min(size - 1, int(max(x0, x1, x2)) + 2) + 1):
                w1 = ((x - x0) * (y2 - y0) - (x2 - x0) * (y - y0)) / d; w2 = ((x1 - x0) * (y - y0) - (x - x0) * (y1 - y0)) / d; w0 = 1 - w1 - w2; m = min(w0, w1, w2)
                if m < -e or (m < 0 and mask[y, x] != 0): continue
                mask[y, x] = 1 if m < 0 else 2; tid[y, x] = i
                for c in range(k): out[y, x, c] = w0 * vals[i, 0, c] + w1 * vals[i, 1, c] + w2 * vals[i, 2, c]
def fill(img, mask):
    img = img.astype(np.float32); sq = img.ndim == 2; img = img[..., None] if sq else img; lev = [(img * mask[..., None], mask.astype(np.float32))]
    while lev[-1][0].shape[0] > 8:
        a, m = lev[-1]; s = a.shape[0] // 2; a2 = a.reshape(s, 2, s, 2, -1).sum((1, 3)); m2 = m.reshape(s, 2, s, 2).sum((1, 3)); q = m2 > 0; a2[q] /= m2[q][:, None]; lev.append((a2 * q[..., None], q.astype(np.float32)))
    a, m = lev[-1]; a = np.where(m[..., None] > 0, a, (a * m[..., None]).sum((0, 1)) / max(m.sum(), 1)).astype(np.float32)
    for b, m in lev[-2::-1]: a = np.repeat(np.repeat(a, 2, 0), 2, 1); q = m > 0; a[q] = b[q]
    return a[..., 0] if sq else a
def dots(uv, V, T):   # picture dots per metre (for size 1) of every triangle
    a3 = np.linalg.norm(np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]), axis=1); e1, e2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]; return np.sqrt(np.abs(e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]) / np.maximum(a3, 1e-12))
def normal(h, mask, ppm, size):
    h = fill(h, mask > 0); gy, gx = np.gradient(h); n = np.stack([-gx * ppm * size, gy * ppm * size, np.ones_like(h)], -1).astype(np.float32); n[mask == 0] = (0, 0, 1); n /= np.linalg.norm(n, axis=-1, keepdims=True); return n
