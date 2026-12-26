# Step 5b: fits the shorts to the real movement. Takes ~200 poses of the game (test_surfer --suite=1 --dump=1), skins body and cloth as the game does,
# and moves / re-weights each cloth point until the leg stays inside in every pose. Reads build/shorts_raw.npz, writes build/shorts.npz
import json, os, sys, shutil, numpy as np
from scipy.spatial import cKDTree
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); O = H + '/build/'; import rigdef as R, sculpt as S
if not os.path.exists(O + 'shorts_raw.npz') or os.path.getmtime(O + 'shorts.npz') > os.path.getmtime(O + 'shorts_raw.npz') + 1 and '--new' in sys.argv: shutil.copy(O + 'shorts.npz', O + 'shorts_raw.npz')
D = np.load(O + 'low.npz'); SH = dict(np.load(O + 'shorts_raw.npz')); J = dict(zip(D['jn'], D['jp'])); g = lambda a: np.stack([a[..., 0], a[..., 2], -a[..., 1]], -1); back = lambda a: np.stack([a[..., 0], -a[..., 2], a[..., 1]], -1)
bco, bn, bw, tr = g(D['co']), g(D['nr']), D['W'], D['f']; rest = g(np.array([J[b] for b in R.BONES])); hem, waist = float(SH['hem']), float(SH['waist'])
arm = bw[:, [i for b, i in R.IDX.items() if b.startswith(('hand', 'fore', 'tw', 'elb', 'up', 'shh', 'f0', 'f1', 'f2', 'f3', 'f4'))]].sum(1); sel = np.nonzero((bco[:, 1] > hem - .16) & (bco[:, 1] < waist + .10) & (arm < .05))[0]; B, BN, BW = bco[sel], bn[sel], bw[sel]
c0 = g(SH['co']).astype(float); f = SH['f']; SH['inner'] = SH['inner']; inner = np.zeros(len(c0)); e = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1), axis=0); deg = np.bincount(e.ravel(), minlength=len(c0))[:, None].astype(float)
# the fold at hem and waist: which point belongs to which layer (0 cloth, 1 inner edge, 2 end of the fold) is known from the simulated cloth
SM = np.load(O + 'shorts_sim.npz'); P_ = SM['P']; nP = S.normals(P_, SM['F']); lay = np.full(len(c0), -1); src = np.zeros(len(c0), int); raw = SH['co']
for l_, Q_ in ((0, P_), (1, P_ - nP * .0028), (2, P_ - nP * .0038 + [0, 0, .026]), (2, P_ - nP * .0038 - [0, 0, .024])):
    d_, k_ = cKDTree(Q_).query(raw); m_ = (d_ < 2e-5) & (lay < 0); lay[m_] = l_; src[m_] = k_[m_]
print('layers', [(lay == l_).sum() for l_ in (-1, 0, 1, 2)]); inner[lay > 0] = 1; outer = np.nonzero(lay == 0)[0]; at = np.full(len(P_), -1); at[src[outer]] = outer; part = np.arange(len(c0)); T0 = cKDTree(c0[outer]); part[lay == 1] = at[src[lay == 1]]; part[lay == 2] = outer[T0.query(c0[lay == 2])[1]]; fo = f[(lay[f] == 0).all(1)]
def lining(c):                                  # the inside follows the outside: 2 to 3 mm below it, always on the inner side
    n_ = np.zeros_like(c); q_ = np.cross(c[fo[:, 1]] - c[fo[:, 0]], c[fo[:, 2]] - c[fo[:, 0]])
    for k_ in range(3): np.add.at(n_, fo[:, k_], q_)
    n_ /= np.linalg.norm(n_, axis=1, keepdims=True) + 1e-12; r_ = c.copy(); m_ = lay > 0; r_[m_] = c[part[m_]] - n_[part[m_]] * np.where(lay[m_] == 1, .0020, .0030)[:, None]; return r_
tree = cKDTree(B)
def smooth(a, k, n):
    for _ in range(n): s = np.zeros_like(a); np.add.at(s, e[:, 0], a[e[:, 1]]); np.add.at(s, e[:, 1], a[e[:, 0]]); a = a * (1 - k) + s / deg * k
    return a
def gap(c): d, i = tree.query(c, k=4); w = 1 / (d + 1e-4); w /= w.sum(1, keepdims=True); q = (B[i] * w[..., None]).sum(1); n = (BN[i] * w[..., None]).sum(1); n /= np.linalg.norm(n, axis=1, keepdims=True); return q, n, ((c - q) * n).sum(1), i, w
# 1. wet cloth lies near the leg: big gaps get smaller, folds stay
q, n, s, i, w = gap(c0); want = np.where(s > .005, .005 + (s - .005) * .62, s); c = c0 + n * (want - s)[:, None]; c = lining(c)
# 2. weights: the same as the skin below it. Only the loose hem is a little softer
q, n, s, i, w = gap(c); W = (BW[i] * w[..., None]).sum(1); 
for S_ in 'LR':                                                     # the hem follows the thigh, not the knee: cloth is a tube, it does not bend with the joint below it
    for b in ('knee', 'shin'): W[:, R.IDX['thigh' + S_]] += W[:, R.IDX[b + S_]]; W[:, R.IDX[b + S_]] = 0
mid = (np.clip((c0[:, 1] - hem - .05) / .05, 0, 1) * np.clip((waist - .03 - c0[:, 1]) / .05, 0, 1))[:, None]; W = smooth(W, .5, 3) * (1 - mid) + smooth(W, .5, 6) * mid      # soft folds at the hip: the skin below is not there
W = R.top4(W[part])
poses = json.load(open(O + 'poses_dump.json')); idx = [[p[0] for p in poses[0]].index(b) for b in R.BONES]
def mats(P): a = np.array([P[k][1:] for k in idx]); x, y, z, w_ = a[:, 0], a[:, 1], a[:, 2], a[:, 3]; M = np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w_), 2 * (x * z + y * w_), 2 * (x * y + z * w_), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w_), 2 * (x * z - y * w_), 2 * (y * z + x * w_), 1 - 2 * (x * x + y * y)], 1).reshape(-1, 3, 3); return M, a[:, 4:] - np.einsum('bij,bj->bi', M, rest)
MT = [mats(P) for P in poses]
def skin(W_, v, m): A = np.einsum('vb,bij->vij', W_, m[0]); return np.einsum('vij,vj->vi', A, v) + W_ @ m[1], A
bodyP = []
for m in MT: v, A = skin(BW, B, m); nn = np.einsum('vij,vj->vi', A, BN); bodyP.append((v, nn / np.linalg.norm(nn, axis=1, keepdims=True), cKDTree(v)))
bk_ = np.clip((-B[:, 2] + .05) / .15, 0, 1); bk_ = .040 * bk_ * bk_ * (3 - 2 * bk_); VIS = ~((B[:, 1] < waist - .022 + bk_) & (B[:, 1] > hem + .039))                     # skin that build_model.py keeps (with 6 mm reserve): only there a fault can be seen
sideB = np.sign(B[:, 0]) * (np.abs(B[:, 0]) > .012); MARG = np.where(c0[:, 1] < hem + .07, .0085, .0045)
def test(c, W, fix):
    bad = []; acc = np.zeros_like(c); hit = np.zeros(len(c))
    for m, (bv, bnn, t) in zip(MT, bodyP):
        v, A = skin(W, c, m); d, k = t.query(v); s = ((v - bv[k]) * bnn[k]).sum(1); ok = (inner < .5) & (d < .05) & VIS[k] & ((sideB[k] == 0) | (np.abs(c[:, 0]) < .012) | (np.sign(c[:, 0]) == sideB[k])); r = np.where(ok, MARG - s, 0); bad.append(((ok) & (s < 0)).sum())
        if fix: p = bnn[k] * np.clip(r, 0, .02)[:, None]; pr = np.einsum('vji,vj->vi', A, p); l = np.linalg.norm(pr, axis=1); better = l > np.linalg.norm(acc, axis=1); acc[better] = pr[better]
    return np.array(bad), acc
b, _ = test(g(SH['co']), SH['W'], False); print('before: points under the skin per pose, mean %.1f, worst %d, poses with a fault %d of %d' % (b.mean(), b.max(), (b > 0).sum(), len(b)))
def zones(c, W):
    n1 = n2 = 0; dep = []
    for m, (bv, bnn, t) in zip(MT, bodyP): v, A = skin(W, c, m); d, k = t.query(v); s = ((v - bv[k]) * bnn[k]).sum(1); ok = (inner < .5) & (d < .05) & VIS[k] & (s < 0) & ((sideB[k] == 0) | (np.sign(c[:, 0]) == sideB[k])); up = c[:, 1] > .8; n1 += (ok & up).sum(); n2 += (ok & ~up).sum(); dep += list(-s[ok] * 1e3)
    print('   waist zone %.1f  hem zone %.1f  depth median %.1f mm, 90%% %.1f mm, deeper than 2 mm: %.1f per pose' % (n1 / len(MT), n2 / len(MT), np.median(dep), np.percentile(dep, 90), (np.array(dep) > 2).sum() / len(MT)))
zones(g(SH['co']), SH['W'])
b, _ = test(c, W, False); print('new weights: mean %.1f worst %d' % (b.mean(), b.max()))
for it in range(22):
    b, a = test(c, W, True); a = np.maximum(np.linalg.norm(smooth(a, .5, 2), axis=1), np.linalg.norm(a, axis=1) * .8)[:, None] * (a / (np.linalg.norm(a, axis=1, keepdims=True) + 1e-9)); c = c + a * .6; off = c - c0; off = smooth(off, .35, 1); hz_ = np.clip((hem + .10 - c0[:, 1:2]) / .05, 0, 1); off = off * (1 - hz_) + smooth(off, .5, 5)* hz_; l = np.linalg.norm(off, axis=1, keepdims=True); off *= np.minimum(1, np.where(c0[:, 1:2] > .95, .024, np.where(c0[:, 1:2] > .84, .009, .026)) / (l + 1e-9)); c = c0 + off; c = lining(c)
    if it % 5 == 0: print(it, 'mean %.1f worst %d' % (b.mean(), b.max()))
tz = np.clip((c0[:, 1:2] - waist + .075) / .03, 0, 1)
for _ in range(3): q, n, s, i, w = gap(c); c = c + n * np.maximum(.005 - s, 0)[:, None] * tz
q, n, s, i, w = gap(c); W = W * (1 - tz) + (BW[i] * w[..., None]).sum(1) * tz; W = R.top4(W[part]); c = lining(c)
hz_ = np.clip((hem + .075 - c0[:, 1:2]) / .04, 0, 1); q, n, s, i, w = gap(c); c = c * (1 - hz_) + (smooth(c, .5, 6) + n * .0025) * hz_; low_ = (lay == 0) & (c0[:, 1] < hem + .004); c[low_, 1] = c[low_, 1] * .4 + (c0[low_, 1]) * .6; c = lining(c)      # a calm hem line
b, _ = test(c, W, False); top = c[:, 1] > .8; print('after: mean %.1f, worst %d, poses with a fault %d of %d; moved mean %.1f mm, most %.1f mm' % (b.mean(), b.max(), (b > 0).sum(), len(b), np.linalg.norm(c - c0, axis=1).mean() * 1e3, np.linalg.norm(c - c0, axis=1).max() * 1e3))
zones(c, W); SH['co'] = back(c); SH['W'] = W; np.savez_compressed(O + 'shorts.npz', **SH)
