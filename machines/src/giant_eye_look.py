import numpy as np, sys, os; H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); import giant_eye as E, giant_shape as S, soft
d = np.load(H + '/work/giant_net.npz'); V, Q = d['V'].astype(float), d['Q']; import giant_parts; T0 = soft.tris(Q); hole = giant_parts.hole(V, E.patch()[0]); T0 = T0[~hole[T0].any(1)]
P, q, a, ring = E.patch(); B, bq = E.ball(); X = np.cross(E.UP, E.O); B = S.EYE + B[:, :1] * X + B[:, 1:2] * E.UP + B[:, 2:] * E.O; print('patch', len(P), 'ring', len(ring), 'UP', E.UP, 'FR', E.FR)
def nrm(V, T): n = np.zeros_like(V); f = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); [np.add.at(n, T[:, k], f) for k in range(3)]; return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)
from PIL import Image; W = []
for o in (1., .45, 0.):
    P2 = E.rot(P, a * (1 - o)); VV = np.concatenate([V, P2, B]); T = np.concatenate([T0, soft.tris(q) + len(V), soft.tris(bq) + len(V) + len(P)]); N = np.concatenate([d['N'], nrm(P2, soft.tris(q)), nrm(B, soft.tris(bq))]); C = np.full((len(VV), 3), .62); C[-len(B):] = (.25, .5, .5)
    for e, t in (((10.2, 1.2, 9.6), (5.3, .45, 7.9)), ((9.5, 3.2, 6.), (5.3, .4, 7.8))): W.append(soft.view(VV, T, N, e, t, 34, (900, 600), C))
S2 = Image.new('RGB', (1800, 1800)); [S2.paste(w, (i % 2 * 900, i // 2 * 600)) for i, w in enumerate(W)]; S2.save(H + '/work/' + sys.argv[1] + '.jpg', quality=92)
