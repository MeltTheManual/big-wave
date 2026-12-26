"""GIANT, step 3: eyelids (ring of fine skin around the eye) and the eyeball. patch(side) -> corners, squares, lid angle, outer ring. The lids turn around the centre of the eye, so they never cut into the ball."""
import numpy as np, math, giant_shape as S
O = S.EYE_OUT; FR = np.array([0, 0, 1.]) - O[2] * O; FR /= np.linalg.norm(FR); UP = np.cross(FR, O) * -1.; UP = UP if UP[1] > 0 else -UP
OUT = math.radians(64); NP = 72; NT = 26; AZ = math.radians(47)
def dirs(th, ph): return np.cos(th)[..., None] * O + np.sin(th)[..., None] * (np.cos(ph)[..., None] * FR + np.sin(ph)[..., None] * UP)
def rot(P, a): # turn around the axis FR through the eye centre (up = positive)
    d = P - S.EYE; o, u, f = d @ O, d @ UP, d @ FR; c, s = np.cos(a), np.sin(a); return S.EYE + (o * c - u * s)[..., None] * O + (o * s + u * c)[..., None] * UP + f[..., None] * FR
def patch(side=1):
    ph = np.arange(NP) / NP * 2 * np.pi; az = AZ * np.cos(ph); q = np.clip(1 - (az / AZ) ** 2, 0, 1); el = np.where(np.sin(ph) >= 0, math.radians(33) * q ** .56, -math.radians(27) * q ** .62) + math.radians(3) * np.cos(ph)     # open eye: almond, front corner a little higher
    shut = -math.radians(11) * q ** .8 + math.radians(3) * np.cos(ph); shut = shut - np.where(np.sin(ph) < 0, math.radians(4.) * q, 0); D = np.cos(az)[:, None] * (np.cos(el)[:, None] * O + np.sin(el)[:, None] * UP) + np.sin(az)[:, None] * FR   # turning around FR moves only el, so both lids meet exactly
    th0 = np.arccos(np.clip(D @ O, -1, 1)); ph0 = np.arctan2(D @ UP, D @ FR); ph0 = np.unwrap(ph0); ph0 = ph0 - 2 * np.pi * round((ph0[0] - ph[0]) / 2 / np.pi)
    T = np.linspace(0, 1, NT) ** 1.35; th = th0[None] + (OUT - th0[None]) * T[:, None]; pp = ph0[None] + (ph[None] - ph0[None]) * T[:, None]; dd = dirs(th, pp); r = np.full(th.shape, .55)
    for _ in range(60): d, _g = S.points((S.EYE + dd * r[..., None]).reshape(-1, 3), 0); r -= d.reshape(r.shape) * .8      # march to the skin
    up = np.sin(ph)[None]; lid = S.EYE_R + .055 + .02 * T[:, None]; k = .10; m = np.maximum(k - np.abs(r - lid), 0) / k; r1 = np.maximum(r, lid) + m * m * k * .25; keep = np.clip((T[:, None] - .80) / .20, 0, 1); keep = keep * keep * (3 - 2 * keep)
    t = T[:, None]; g = lambda c, w: np.exp(-((t - c) / w) ** 2); fold = -.040 * g(.30, .055) * np.clip(up * 1.3 + .1, 0, 1) - .024 * g(.50, .06) * np.clip(up + .2, 0, 1) - .030 * g(.26, .05) * np.clip(-up * 1.2, 0, 1) - .018 * g(.45, .05) * np.clip(-up, 0, 1) + .022 * g(.14, .10) + .016 * g(.40, .06)
    r1 = (r1 + fold * (1 - .75 * np.abs(np.cos(ph))[None] ** 3)) * (1 - keep) + r * keep; u = np.clip(t / .42, 0, 1); u = u * u * (3 - 2 * u); r1 = lid + .008 * (up > 0) + (r1 - lid) * (u + (1 - u) * .12); r1[0] = S.EYE_R + .034; P = S.EYE + dd * r1[..., None]
    inn = S.EYE + dirs(th[0] - .012, pp[0]) * (S.EYE_R + .012); und = S.EYE + dirs(th[0] + .16, pp[0]) * (S.EYE_R - .030); P = np.concatenate([und[None], inn[None], P]); w = np.concatenate([[1., 1.], np.clip(1 - T / .80, 0, 1)]); w = w * w * (3 - 2 * w); A = (shut - el)[None] * w[:, None]; A[:2] *= 1.0
    V = P.reshape(-1, 3).copy(); a = A.ravel().copy(); n = NP; i, j = np.meshgrid(np.arange(NT + 1), np.arange(n), indexing='ij'); j2 = (j + 1) % n; Q = np.stack([i * n + j, i * n + j2, (i + 1) * n + j2, (i + 1) * n + j], -1).reshape(-1, 4)
    e1, e2 = V[Q[:, 1]] - V[Q[:, 0]], V[Q[:, 3]] - V[Q[:, 0]]
    if (np.einsum('ij,ij->i', np.cross(e1, e2), V[Q].mean(1) - S.EYE).mean()) < 0: Q = Q[:, ::-1]
    if side < 0: V[:, 0] *= -1; Q = Q[:, ::-1]
    return V, Q, a, np.arange((NT + 1) * n, (NT + 2) * n)
def ball():   # local axes: Z = out, Y = up, X = up x out ; radius S.EYE_R with a soft bulge of the clear front
    nu, nv = 40, 22; V, Q = [], []
    for i in range(nv + 1):
        th = math.radians(118) * (i / nv) ** 1.0; r = S.EYE_R * (1 + .035 * math.exp(-(th / .62) ** 4))
        for j in range(nu): p = j / nu * 2 * math.pi; V.append((r * math.sin(th) * math.cos(p), r * math.sin(th) * math.sin(p), r * math.cos(th)))
    for i in range(nv):
        for j in range(nu): a, b = i * nu + j, i * nu + (j + 1) % nu; Q.append((a, a + nu, b + nu, b))
    return np.array(V), np.array(Q)
