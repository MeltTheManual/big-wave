"""GIANT, step 4: everything that Blender joins: net without the eye holes, lids, eyeball, barnacles -> work/giant_parts.npz"""
import numpy as np, math, os, sys, giant_shape as S, giant_eye as E, soft
from numba import njit, prange
W = os.path.dirname(os.path.abspath(__file__)) + '/work/'
@njit(parallel=True, fastmath=True)
def lobe_w(V):
    w = np.empty(len(V))
    for i in prange(len(V)):
        x, y, z = V[i, 0], V[i, 1], V[i, 2]; w[i] = 0.
        if z > 6.5: a = S.nd(S.F_lobe, x, y, z, 4.); b = min(S.nd(S.F_head, x, y, z, 4.), 4.); k = min(max((b - a) / .9 + .35, 0.), 1.); w[i] = k * k * (3 - 2 * k)
    return w
def hole(V, P):   # corners under the lids: near the lids and inside the cone
    from scipy.spatial import cKDTree; b = np.zeros(len(V), bool); kd = cKDTree(np.concatenate([P, S.EYE + (lambda q: q / np.linalg.norm(q, axis=1, keepdims=True))(S.EYE_OUT + np.random.default_rng(1).normal(0, .5, (4000, 3))) * .72]))    # lids and the front of the ball
    for s in (1, -1): U = V * [s, 1, 1]; r = U - S.EYE; L = np.linalg.norm(r, axis=1); i = np.where((r @ S.EYE_OUT / L > np.cos(E.OUT + .06)) & (L < 2.6))[0]; b[i[kd.query(U[i])[0] < .24]] = True
    return b
def barnacle(R, r):   # small volcano, base below the skin; local Y = up
    n = 7; k = R.uniform(.75, 1.25, n); h = r * R.uniform(.55, .95); V = []
    for q, y in ((1.0, -.10 * r), (.80, h * .55), (.46, h), (.27, h * .45)): a = np.arange(n) / n * 2 * np.pi + q * .3; V.append(np.stack([np.cos(a) * r * q * (1 + (k - 1) * .5 * q), np.full(n, y) * (1 + (k - 1) * .25 * (y > 0)), np.sin(a) * r * q * (1 + (k - 1) * .5 * q)], 1))
    V = np.concatenate(V); T = []
    for i in range(3):
        for j in range(n): a, b = i * n + j, i * n + (j + 1) % n; T += [(a, b + n, a + n), (a, b, b + n)]
    T += [(3 * n, 3 * n + j, 3 * n + j + 1) for j in range(1, n - 1)]; uv = np.concatenate([np.stack([.5 + .48 * q * np.cos(a), .5 + .48 * q * np.sin(a)], 1) for q in (1., .8, .46, .27) for a in [np.arange(n) / n * 2 * np.pi]]); return V, np.array(T), uv
def main(seed=5):
    d = np.load(W + 'giant_net.npz'); V, Q, N = d['V'].astype(float), d['Q'], d['N'].astype(float); bad = np.zeros(len(V), bool)
    pe = E.patch(1); bad = hole(V, pe[0])
    Q2 = Q[~bad[Q].any(1)]; lw = lobe_w(V); p = [E.patch(1), E.patch(-1)]; B, BQ = E.ball()
    R = np.random.default_rng(seed); bv, bt, bu, bn = [], [], [], []; n = 0; ok = ~bad & (np.abs(V[:, 0]) < 29); used = []
    def cluster(c, spread, count, r0, r1, up=None):
        nonlocal n
        q = np.linalg.norm(V - np.array(c), axis=1); q[~ok] = 9e9
        if up is not None: q[N[:, 1] * up < .1] = 9e9
        c = V[q.argmin()]
        for i in range(count):
            t = c + R.normal(0, 1, 3) * spread * (.4 + .6 * R.random()); q = np.linalg.norm(V - t, axis=1); q[~ok] = 9e9
            if up is not None: q[N[:, 1] * up < .1] = 9e9
            j = q.argmin(); r = r0 + (r1 - r0) * R.random() ** 2.2; P0 = V[j]
            if any(np.linalg.norm(P0 - a) < (r + b) * .80 for a, b in used): continue
            used.append((P0, r)); nn = N[j] + R.normal(0, .12, 3); nn /= np.linalg.norm(nn); t1 = np.cross(nn, [.3, .2, .9]); t1 /= np.linalg.norm(t1); t2 = np.cross(nn, t1); b, t_, uv = barnacle(R, r); bv.append(P0 + b[:, :1] * t1 + b[:, 1:2] * nn + b[:, 2:] * t2); bt.append(t_ + n); bu.append(uv); n += len(b)
    # where the water runs slowly: chin, brow, roots of the head fins, front edge of the wings, wounds, root of the tail
    for c, s, k, a, b, u in (((2.2, 2.0, 8.4), .8, 34, .07, .24, 1), ((-3.4, 1.9, 7.6), .55, 26, .07, .22, 1), ((-1.2, -1.9, 9.6), .7, 30, .07, .26, -1), ((3.0, -1.9, 8.6), .45, 18, .06, .18, -1), ((5.0, .9, 9.7), .35, 14, .05, .15, None), ((-5.1, -.6, 9.9), .45, 18, .05, .17, None), ((9.5, .1, 6.7), .55, 20, .06, .20, None), ((-12., .1, 6.0), .8, 24, .06, .22, None), ((-19.5, 0, 3.4), .6, 16, .05, .17, None), ((16.0, .1, 4.6), .5, 12, .05, .15, None), ((16.4, .2, -3.4), .4, 12, .05, .15, 1), ((.6, .9, -11.2), .5, 16, .05, .17, 1), ((-.4, .2, -16.), .5, 10, .04, .12, None), ((5.5, 2.4, 1.5), .5, 12, .06, .20, 1)): cluster(c, s, k, a, b, u)
    np.savez(W + 'giant_parts.npz', V=V, Q=Q2, N=N, lw=lw, P=p[0][0], PQ=p[0][1], PA=p[0][2], P2=p[1][0], PQ2=p[1][1], ring=p[0][3], B=B, BQ=BQ, bv=np.concatenate(bv), bt=np.concatenate(bt), bu=np.concatenate(bu), bc=np.array([np.r_[a, b] for a, b in used])); print('barnacles', len(used), 'triangles', sum(map(len, bt)))
if __name__ == '__main__': main()
