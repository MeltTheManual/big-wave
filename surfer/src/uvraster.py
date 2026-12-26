# Draws values of a mesh into its UV sheet. Used by the texture scripts.
import numpy as np
def raster(uv, vals, size):
    """uv: tris x 3 x 2, vals: tris x 3 x k -> image size x size x k and mask. Row 0 = top (v = 1)."""
    k = vals.shape[2]; out = np.zeros((size, size, k), np.float32); mask = np.zeros((size, size), bool); P = np.stack([uv[..., 0] * size - .5, (1 - uv[..., 1]) * size - .5], -1)
    lo = np.floor(P.min(1)).astype(int); hi = np.ceil(P.max(1)).astype(int)
    for i in range(len(P)):
        x0, y0 = np.maximum(lo[i], 0); x1, y1 = np.minimum(hi[i], size - 1)
        if x1 < x0 or y1 < y0: continue
        a, b, c = P[i]; d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(d) < 1e-9: continue
        X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); w1 = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / d; w2 = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / d; w0 = 1 - w1 - w2; e = -.02; m = (w0 >= e) & (w1 >= e) & (w2 >= e)
        if m.any(): out[Y[m], X[m]] = w0[m, None] * vals[i, 0] + w1[m, None] * vals[i, 1] + w2[m, None] * vals[i, 2]; mask[Y[m], X[m]] = True
    return out, mask
def fill(img, mask, it=6):
    """Colours outside the islands: pull-push from lower levels, so that mipmaps do not bleed."""
    img = img.astype(np.float32).copy(); lev = [(img * mask[..., None], mask.astype(np.float32))]
    while lev[-1][0].shape[0] > 8:
        a, m = lev[-1]; s = a.shape[0] // 2; a2 = a.reshape(s, 2, s, 2, -1).sum((1, 3)); m2 = m.reshape(s, 2, s, 2).sum((1, 3)); q = m2 > 0; a2[q] /= m2[q][:, None]; lev.append((a2 * q[..., None], q.astype(np.float32)))
    a, m = lev[-1]; a = np.where(m[..., None] > 0, a, (a * m[..., None]).sum((0, 1)) / max(m.sum(), 1))
    for b, m in lev[-2::-1]: a = np.repeat(np.repeat(a, 2, 0), 2, 1).astype(np.float32); q = m > 0; a[q] = b[q]
    return a
def noise(shape, cell, seed, octaves=1):
    from scipy.ndimage import zoom
    r = np.random.default_rng(seed); out = np.zeros(shape, np.float32); amp = 1.
    for _ in range(octaves):
        g = r.standard_normal((int(shape[0] / cell) + 4, int(shape[1] / cell) + 4)).astype(np.float32); z = zoom(g, (shape[0] / (g.shape[0] - 3), shape[1] / (g.shape[1] - 3)), order=3, mode='nearest', grid_mode=False)[:shape[0], :shape[1]]; out[:z.shape[0], :z.shape[1]] += amp * z; cell = max(cell / 2, 1.); amp *= .5
    return (out / out.std()).astype(np.float32)
