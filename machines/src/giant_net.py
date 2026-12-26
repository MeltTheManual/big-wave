"""GIANT, step 2: field -> closed net of squares (surface nets), written to work/giant_net.npz. python tools/run.py cmd python machines/src/giant_net.py [coarse factor]"""
import numpy as np, math, sys, os, time
from numba import njit, prange
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); import giant_shape as S; q = float(sys.argv[1]) if len(sys.argv) > 1 else 1.; W = H + '/work/'; t0 = time.time()
def axis(kn):   # list of (position, step): step changes softly between
    x = [kn[0][0]]; p = np.array(kn)
    while x[-1] < p[-1, 0]: x.append(x[-1] + q * np.interp(x[-1], p[:, 0], p[:, 1]))
    return np.array(x)
X = axis([(-30.8, .10), (-26, .13), (-9, .13), (-6.5, .07), (6.5, .07), (9, .13), (26, .13), (30.8, .10)]); Y = axis([(-3.7, .09), (-1.5, .055), (1.5, .055), (4.3, .09)]); Z = axis([(-39.5, .25), (-18, .22), (-14.5, .08), (-10, .09), (-4, .10), (-1.5, .075), (12, .065), (17.6, .07)])
@njit(parallel=True, cache=True, fastmath=True)
def fill(X, Y, Z):
    nx, ny, nz = len(X), len(Y), len(Z); D = np.empty((nx, ny, nz), np.float32); B = 6
    for bi in prange((nx + B - 1) // B):
        i0 = bi * B; i1 = min(nx, i0 + B)
        for j0 in range(0, ny, B):
            j1 = min(ny, j0 + B)
            for k0 in range(0, nz, B):
                k1 = min(nz, k0 + B); a, b, c = .5 * (X[i0] + X[i1 - 1]), .5 * (Y[j0] + Y[j1 - 1]), .5 * (Z[k0] + Z[k1 - 1]); r = .5 * math.sqrt((X[i1 - 1] - X[i0]) ** 2 + (Y[j1 - 1] - Y[j0]) ** 2 + (Z[k1 - 1] - Z[k0]) ** 2); d = S.field(a, b, c, 0)
                if abs(d) > 2.6 * r + .35: D[i0:i1, j0:j1, k0:k1] = d; continue
                for i in range(i0, i1):
                    for j in range(j0, j1):
                        for k in range(k0, k1): D[i, j, k] = S.field(X[i], Y[j], Z[k], 0)
    return D
@njit(cache=True)
def nets(D, X, Y, Z):
    nx, ny, nz = D.shape; I = np.full((nx, ny, nz), -1, np.int32); V = []
    for i in range(nx - 1):
        for j in range(ny - 1):
            for k in range(nz - 1):
                n = 0; m = 0
                for c in range(8): m += D[i + (c & 1), j + ((c >> 1) & 1), k + (c >> 2)] < 0
                if m == 0 or m == 8: continue
                px = py = pz = 0.
                for c in range(8):
                    for ax in range(3):
                        if (c >> ax) & 1: continue
                        e = c | (1 << ax); a = D[i + (c & 1), j + ((c >> 1) & 1), k + (c >> 2)]; b = D[i + (e & 1), j + ((e >> 1) & 1), k + (e >> 2)]
                        if (a < 0) == (b < 0): continue
                        f = a / (a - b); q = [float(c & 1), float((c >> 1) & 1), float(c >> 2)]; q[ax] = f; px += q[0]; py += q[1]; pz += q[2]; n += 1
                px /= n; py /= n; pz /= n; I[i, j, k] = len(V); V.append((X[i] + px * (X[i + 1] - X[i]), Y[j] + py * (Y[j + 1] - Y[j]), Z[k] + pz * (Z[k + 1] - Z[k])))
    Q = []
    for i in range(1, nx - 1):
        for j in range(1, ny - 1):
            for k in range(1, nz - 1):
                a = D[i, j, k] < 0
                if a != (D[i + 1, j, k] < 0): q = (I[i, j - 1, k - 1], I[i, j, k - 1], I[i, j, k], I[i, j - 1, k]); Q.append(q if a else q[::-1])
                if a != (D[i, j + 1, k] < 0): q = (I[i - 1, j, k - 1], I[i - 1, j, k], I[i, j, k], I[i, j, k - 1]); Q.append(q if a else q[::-1])
                if a != (D[i, j, k + 1] < 0): q = (I[i - 1, j - 1, k], I[i, j - 1, k], I[i, j, k], I[i - 1, j, k]); Q.append(q if a else q[::-1])
    return np.array(V), np.array(Q)
D = fill(X, Y, Z); print('grid', D.shape, 'time %.1f' % (time.time() - t0), flush=True); V, Q = nets(D, X, Y, Z); del D
for _ in range(3): d, g = S.points(V, 0); V = V - g * np.clip(d, -.03, .03)[:, None] * .8     # onto the true surface
d, g = S.points(V, 0); print('verts', len(V), 'quads', len(Q), 'rest error', np.abs(d).mean(), np.abs(d).max(), 'size', V.min(0), V.max(0), 'time %.1f' % (time.time() - t0)); np.savez(W + 'giant_net.npz', V=V.astype(np.float32), Q=Q, N=g.astype(np.float32))
if len(sys.argv) > 2: import soft; soft.shots(V, soft.tris(Q), g, W + sys.argv[2] + '.jpg', ['top', 'under', 'front', 'side', 'three', 'low', 'face', 'eye']); print('pictures %.1f' % (time.time() - t0))
