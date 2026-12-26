"""LAND 3: the ground as a mesh whose triangles are as small as the picture needs (right triangulated irregular network over the polar grid, error in pixels at 1080p). Out: ../land.glb, 16 x 2 pieces."""
import numpy as np, cv2, sys
from numba import njit
from land_shape import W, X0, Z0, DX
from glb import write
import os
dem = np.load(W + '/ground.npy'); dx = 8192. / dem.shape[1]; f = np.load(W + '/frame.npz'); Rs, Rm, A0 = f['Rs'], f['Rm'], float(f['A0']); ERR = float(sys.argv[1]) if len(sys.argv) > 1 else .8
T = 256; TU, TV = 16, 4; GU, GV = T * TU + 1, T * TV + 1; u = np.arange(GU) / (GU - 1); v = np.arange(GV) / (GV - 1); a = (u * 2 - 1) * A0; q = (np.arange(Rs.size) + .5) / Rs.size; rs, rm = np.interp(u, q, Rs), np.interp(u, q, Rm)
R = rs[None] * (rm / rs)[None] ** v[:, None]; X = np.sin(a)[None] * R; Z = np.cos(a)[None] * R; d2 = cv2.GaussianBlur(dem, (0, 0), 1.2)
H = cv2.remap(d2, ((X - X0) / dx - .5).astype(np.float32), ((Z - Z0) / dx - .5).astype(np.float32), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE).astype(np.float64); H[(X < X0 + 50) | (X > -X0 - 50) | (Z > 2960)] = -9
dist = np.maximum(R - 380, 230) / 935.          # metres per pixel for the closest place of the camera
@njit(cache=True)
def coords(i, T):    # corners of triangle number i in the binary tree (as in "martini")
    q = i + 2; ax = ay = bx = by = cx = cy = 0
    if q & 1: bx = by = cx = T
    else: ax = ay = cy = T
    q >>= 1
    while q > 1:
        mx = (ax + bx) >> 1; my = (ay + by) >> 1
        if q & 1: bx, by = ax, ay; ax, ay = cx, cy
        else: ax, ay = bx, by; bx, by = cx, cy
        cx, cy = mx, my; q >>= 1
    return ax, ay, bx, by, cx, cy
@njit(cache=True)
def errors(H, dist, T, TU, TV):
    E = np.zeros_like(H); lev = int(np.log2(T)) * 2; n0 = 2
    for l in range(lev - 1, -1, -1):
        lo = (2 << l) - 2; hi = (4 << l) - 2
        for tv in range(TV):
            for tu in range(TU):
                for i in range(lo, hi):
                    ax, ay, bx, by, cx, cy = coords(i, T); mx = (ax + bx) >> 1; my = (ay + by) >> 1; ox = tu * T; oy = tv * T; e = abs((H[oy + ay, ox + ax] + H[oy + by, ox + bx]) * .5 - H[oy + my, ox + mx]) / dist[oy + my, ox + mx]
                    if l < lev - 1: e = max(e, E[oy + ((ay + cy) >> 1), ox + ((ax + cx) >> 1)], E[oy + ((by + cy) >> 1), ox + ((bx + cx) >> 1)])
                    if e > E[oy + my, ox + mx]: E[oy + my, ox + mx] = e
    return E
@njit(cache=True)
def tris(E, T, ox, oy, err, out):
    n = 0; st = np.empty((200, 6), np.int64); sp = 2; st[0] = (0, 0, T, T, T, 0); st[1] = (T, T, 0, 0, 0, T)
    while sp:
        sp -= 1; ax, ay, bx, by, cx, cy = st[sp]; mx = (ax + bx) >> 1; my = (ay + by) >> 1
        if abs(ax - cx) + abs(ay - cy) > 1 and E[oy + my, ox + mx] > err: st[sp] = (cx, cy, ax, ay, mx, my); st[sp + 1] = (bx, by, cx, cy, mx, my); sp += 2
        else: out[n] = (oy + ay) * E.shape[1] + ox + ax; out[n + 1] = (oy + by) * E.shape[1] + ox + bx; out[n + 2] = (oy + cy) * E.shape[1] + ox + cx; n += 3
    return n
E = errors(H, dist, T, TU, TV); buf = np.empty(T * T * 6 + 60, np.int64); P = np.stack([X, H, Z], 2).reshape(-1, 3); UV = np.stack(np.broadcast_arrays(u[None], 1 - v[:, None]), 2).reshape(-1, 2); L = []; tot = 0
for tv in range(2):
    for tu in range(TU):
        I = []
        for k in range(TV // 2): n = tris(E, T, tu * T, (tv * TV // 2 + k) * T, ERR, buf); I.append(buf[:n].copy())
        I = np.concatenate(I).reshape(-1, 3); I = I[(P[I][:, :, 1] > -6).any(1)]
        if not len(I): continue
        p = P[I]; n = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])[:, 1]; I[n < 0] = I[n < 0][:, ::-1]; w, inv = np.unique(I, return_inverse=True); tot += len(I); L.append((f'land_{tu}_{tv}', {'POSITION': P[w], 'TEXCOORD_0': UV[w]}, inv.reshape(-1, 3)))
write(os.path.dirname(os.path.abspath(__file__)) + '/../land.glb', L); print('triangles', tot, 'pieces', len(L), 'highest', H.max())
