"""Height of the land as it is DRAWN: the triangles of ../land.glb, not the finer height map. drawn(x, z) -> metres, nan outside."""
import numpy as np, json, struct, os
from numba import njit
def _load():
    b = open(os.path.dirname(os.path.abspath(__file__)) + '/../land.glb', 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); o = 28 + n; T = []
    def get(i, t, w): a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; return np.frombuffer(b, t, a['count'] * w, o + v['byteOffset']).reshape(-1, w)
    for m in j['meshes']: p = m['primitives'][0]; P = get(p['attributes']['POSITION'], np.float32, 3); T.append(P[get(p['indices'], np.uint32, 1).reshape(-1, 3)])
    return np.concatenate(T).astype(np.float64)
@njit(cache=True)
def _height(T, X, Z, C):
    x0, z0, nx, nz = -4200., -1100., int(8400 / C), int(4400 / C); cnt = np.zeros(nx * nz + 1, np.int64); H = np.full(X.size, np.nan); box = np.empty((len(T), 4), np.int32)
    for t in range(len(T)):
        a, b, c = T[t, 0], T[t, 1], T[t, 2]; box[t, 0] = max(int((min(a[0], b[0], c[0]) - x0) / C), 0); box[t, 1] = min(int((max(a[0], b[0], c[0]) - x0) / C), nx - 1); box[t, 2] = max(int((min(a[2], b[2], c[2]) - z0) / C), 0); box[t, 3] = min(int((max(a[2], b[2], c[2]) - z0) / C), nz - 1)
        for j in range(box[t, 2], box[t, 3] + 1):
            for i in range(box[t, 0], box[t, 1] + 1): cnt[j * nx + i + 1] += 1
    cnt = np.cumsum(cnt); pos = cnt.copy(); L = np.empty(cnt[-1], np.int32)
    for t in range(len(T)):
        for j in range(box[t, 2], box[t, 3] + 1):
            for i in range(box[t, 0], box[t, 1] + 1): k = j * nx + i; L[pos[k]] = t; pos[k] += 1
    for p in range(X.size):
        i = int((X[p] - x0) / C); j = int((Z[p] - z0) / C)
        if i < 0 or j < 0 or i >= nx or j >= nz: continue
        for q in range(cnt[j * nx + i], cnt[j * nx + i + 1]):
            a, b, c = T[L[q], 0], T[L[q], 1], T[L[q], 2]; d = (b[2] - c[2]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[2] - c[2])
            if abs(d) < 1e-9: continue
            u = ((b[2] - c[2]) * (X[p] - c[0]) + (c[0] - b[0]) * (Z[p] - c[2])) / d; v = ((c[2] - a[2]) * (X[p] - c[0]) + (a[0] - c[0]) * (Z[p] - c[2])) / d
            if u >= -1e-6 and v >= -1e-6 and u + v <= 1 + 1e-6: H[p] = u * a[1] + v * b[1] + (1 - u - v) * c[1]; break
    return H
_T = None
def drawn(x, z):
    global _T
    if _T is None: _T = _load()
    return _height(_T, np.asarray(x, np.float64), np.asarray(z, np.float64), 8.)
