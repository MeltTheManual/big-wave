# Which cloth comes out of the trunk above the waistband? Skins body and cloth of the finished files in the poses of the game and prints the depth by height and side.
import sys, os, json, numpy as np
from scipy.spatial import cKDTree
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); O = H + '/build/'; import rigdef as R
D = np.load(O + 'low.npz'); SH = np.load(O + 'shorts.npz'); J = dict(zip(D['jn'], D['jp'])); g = lambda a: np.stack([a[..., 0], a[..., 2], -a[..., 1]], -1)
b, bn, bw, c, W, f = g(D['co']), g(D['nr']), D['W'], g(SH['co']), SH['W'], SH['f']; rest = g(np.array([J[k] for k in R.BONES])); poses = json.load(open(O + 'poses_dump.json')); idx = [[p[0] for p in poses[0]].index(k) for k in R.BONES]
arm = bw[:, [i for k, i in R.IDX.items() if k.startswith(('hand', 'fore', 'tw', 'elb', 'up', 'shh', 'f0', 'f1', 'f2', 'f3', 'f4'))]].sum(1); sel = np.nonzero((b[:, 1] > 1.055) & (b[:, 1] < 1.35) & (arm < .1))[0]; B, BN, BW = b[sel], bn[sel], bw[sel]
def M(P): a = np.array([P[k][1:] for k in idx]); x, y, z, w = a[:, 0], a[:, 1], a[:, 2], a[:, 3]; m = np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w), 2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w), 2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], 1).reshape(-1, 3, 3); return m, a[:, 4:] - np.einsum('bij,bj->bi', m, rest)
def skin(w, v, m): A = np.einsum('vb,bij->vij', w, m[0]); return np.einsum('vij,vj->vi', A, v) + w @ m[1], A
hits = {}
for n, P in enumerate(poses):
    m = M(P); bv, A = skin(BW, B, m); nn = np.einsum('vij,vj->vi', A, BN); nn /= np.linalg.norm(nn, axis=1, keepdims=True); cv, _ = skin(W, c, m); d, k = cKDTree(bv).query(cv, distance_upper_bound=.03); ok = np.isfinite(d); s = np.full(len(cv), -1.); s[ok] = ((cv[ok] - bv[k[ok]]) * nn[k[ok]]).sum(1); q = np.nonzero(ok & (s > -.008) & (s < .02) & (B[np.minimum(k, len(B) - 1), 1] > 1.075))[0]
    if len(q): hits[n] = (q, k[q], s[q])
print('poses with cloth at the skin above the band:', len(hits), 'of', len(poses))
for n in sorted(hits, key=lambda n: -len(hits[n][0]))[:8]:
    q, k, s = hits[n]; print(n, len(q), 'cloth rest', c[q].min(0).round(2), c[q].max(0).round(2), 'skin rest', B[k].min(0).round(2), B[k].max(0).round(2)); u, t = np.unique(q, return_counts=True)
a = np.concatenate([h[0] for h in hits.values()]) if hits else np.zeros(0, int); wm = W[a].mean(0); print('mean weights', [(R.BONES[i], round(float(wm[i]), 2)) for i in np.argsort(-wm)[:6]]); bk = np.concatenate([B[h[1]] for h in hits.values()]); print('skin at the back', (bk[:, 2] < 0).sum(), 'front', (bk[:, 2] >= 0).sum()); r = c[a][bk[:, 2] < 0]; print('cloth that comes to the back: rest from', r.min(0).round(3), 'to', r.max(0).round(3))
