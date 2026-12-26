# Step 3: stronger muscles. Works on the body mesh in numpy: makes the existing forms deeper and adds lines (belly, ribs, chest, back, legs).
# relief(co, nrm) gives metres along the normal, so the same shape goes into the game mesh and, finer, into the normal map.
import numpy as np
SCALE = 0.97                                   # model metres after MPFB -> game metres (hip height, arm length fit the poses)
def adjacency(faces, n):
    e = np.concatenate([faces[:, [i, (i + 1) % 4]] for i in range(4)]); e = np.unique(np.sort(e, 1), axis=0);
    return e
def smooth(co, e, it, lam=0.5):
    n = len(co); deg = np.bincount(e.ravel(), minlength=n).astype(float)[:, None] + 1e-9; x = co.copy()
    for _ in range(it):
        s = np.zeros_like(x)
        for k in range(3): s[:, k] = np.bincount(e[:, 0], x[e[:, 1], k], n) + np.bincount(e[:, 1], x[e[:, 0], k], n)
        x += lam * (s / deg - x)
    return x
def normals(co, faces):
    a, b, c, d = (co[faces[:, i]] for i in range(4)); fn = np.cross(c - a, d - b); n = np.zeros_like(co)
    for i in range(4):
        for k in range(3): n[:, k] += np.bincount(faces[:, i], fn[:, k], len(co))
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)
def line(p, pts):                              # distance to a polyline and place along it 0..1
    best = np.full(len(p), 9.0); pos = np.zeros(len(p)); pts = np.asarray(pts, float); n = len(pts) - 1
    for i in range(n):
        a, b = pts[i], pts[i + 1]; d = b - a; t = np.clip(((p - a) @ d) / (d @ d), 0, 1); r = np.linalg.norm(p - a - t[:, None] * d, axis=1); m = r < best; best[m] = r[m]; pos[m] = (i + t[m]) / n
    return best, pos
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def relief(co, nr, fine=1.0):
    """co in MPFB metres (1.82 m tall), nr normals. Front = -y, z up."""
    x, y, z = np.abs(co[:, 0]), co[:, 1], co[:, 2]; h = np.zeros(len(co)); trunk = (x < 0.24) & (z > 0.9) & (z < 1.56)
    F = np.where(trunk, ss(0.10, 0.55, -nr[:, 1]), 0); B = np.where(trunk, ss(0.15, 0.55, nr[:, 1]), 0); Sd = np.where(trunk, ss(0.35, 0.75, np.abs(nr[:, 0])), 0); xz = np.stack([x, z], 1); yz = np.stack([y, z], 1)
    def groove(P, pts, w, d, M, fade=0.12):
        nonlocal h; r, t = line(P, pts); h = h - M * d * np.exp(-(r / w) ** 2) * ss(-0.001, fade, t) * ss(-0.001, fade, 1 - t)
    def bump(P, c, rad, d, M, ang=0):
        nonlocal h; q = P - np.array(c); ca, sa = np.cos(ang), np.sin(ang); u = (q[:, 0] * ca + q[:, 1] * sa) / rad[0]; v = (-q[:, 0] * sa + q[:, 1] * ca) / rad[1]; h = h + M * d * np.exp(-(u * u + v * v) ** 1.5)
    # belly
    groove(xz, [(0, 1.02), (0, 1.33)], .0075, .0042, F); groove(xz, [(.048, .985), (.066, 1.06), (.074, 1.15), (.078, 1.24), (.070, 1.30)], .0105, .0046, F)
    for z0, d in ((1.147, .0032), (1.205, .0036), (1.262, .0032)): groove(xz, [(.004, z0 - .003), (.04, z0), (.072, z0 + .008)], .0075, d, F, .1)
    for z0, r in ((1.09, .040), (1.176, .024), (1.234, .023), (1.288, .021)): bump(xz, (.037, z0), (.027, r), .0030, F)
    groove(xz, [(.150, 1.075), (.118, 1.03), (.07, .965), (.03, .93)], .011, .0050, np.maximum(F, Sd * .6)); bump(xz, (.112, 1.085), (.030, .05), .0035, F)
    # chest: lower edge, middle line
    groove(xz, [(.010, 1.335), (.05, 1.318), (.10, 1.322), (.150, 1.355), (.178, 1.40)], .013, .0050, F); bump(xz, (.085, 1.375), (.075, .045), .0050, F, .15); groove(xz, [(0, 1.32), (0, 1.47)], .010, .0036, F)
    # ribs with serratus, seen from the side
    for i in range(4): a = i * .034; groove(yz, [(-.085 + .006 * i, 1.205 + a), (-.045 + .006 * i, 1.232 + a), (-.010 + .004 * i, 1.268 + a)], .0085, .0030, Sd, .2)
    # back: spine, long muscles, shoulder blades, lats
    groove(xz, [(0, 1.02), (0, 1.50)], .012, .0045, B); bump(xz, (.036, 1.12), (.020, .11), .0050, B); groove(xz, [(.062, 1.03), (.072, 1.14), (.085, 1.24)], .014, .0030, B)
    groove(xz, [(.058, 1.44), (.062, 1.36), (.085, 1.315), (.13, 1.335)], .012, .0042, B); bump(xz, (.105, 1.385), (.045, .045), .0045, B); bump(xz, (.135, 1.27), (.04, .07), .0045, B, -.3); groove(xz, [(.03, 1.30), (.09, 1.20), (.13, 1.09)], .014, .0022, B)
    for s in (1,): bump(xz, (.045, 1.045), (.012, .012), -.0030, B)     # dimples over the hips
    return h * fine
def limb_relief(co, nr, J):
    """Lines of arms and legs, from the joints."""
    h = np.zeros(len(co)); c = co.copy(); sx = np.sign(c[:, 0]); c[:, 0] = np.abs(c[:, 0]); n = nr.copy(); n[:, 0] *= sx
    def frame(a, b): d = np.array(J[b]) - np.array(J[a]); L = np.linalg.norm(d); d /= L; q = c - np.array(J[a]); t = q @ d / L; r = q - np.outer(q @ d, d); return t, r, d, L
    fwd = np.array([0, -1.0, 0]); up = np.array([0, 0, 1.0])
    def g(t, ang, pts, w, d, M):               # polyline in (t along the limb, angle); w in units of t
        nonlocal h; r, k = line(np.stack([t, ang], 1), pts); h -= M * d * np.exp(-(r / w) ** 2) * ss(0, .2, k) * ss(0, .2, 1 - k)
    # upper arm: angle 0 = biceps side (front), + = outside
    t, r, d, L = frame('upperarm01.L', 'lowerarm01.L'); f = fwd - d * (fwd @ d); f /= np.linalg.norm(f); o = np.cross(f, d); M = ss(-.1, .1, t) * ss(1.05, .9, t) * (np.linalg.norm(r, axis=1) < .085) * (c[:, 0] > .15) * (c[:, 2] > 1.1); a = np.arctan2(r @ o, r @ f) / np.pi
    g(t, a, [(.38, -.05), (.47, .30), (.40, .62)], .035, .0040, M); g(t, a, [(.45, .33), (.95, .40)], .035, .0032, M); g(t, a, [(.40, -.42), (.95, -.40)], .035, .0030, M); g(t, a, [(.55, .80), (.80, .70), (.95, .9)], .035, .0024, M)
    # thigh and calf: angle 0 = front, + = outside
    t, r, d, L = frame('upperleg01.L', 'lowerleg01.L'); f = fwd - d * (fwd @ d); f /= np.linalg.norm(f); o = np.cross(f, d); s = 1 if o[0] > 0 else -1; M = ss(.1, .3, t) * ss(1.05, .97, t) * (c[:, 2] < .95) * (np.linalg.norm(r, axis=1) < .14); a = s * np.arctan2(r @ o, r @ f) / np.pi
    g(t, a, [(.45, .10), (.75, .14), (.93, .12)], .035, .0036, M); g(t, a, [(.60, -.12), (.80, -.14), (.93, -.10)], .035, .0036, M); g(t, a, [(.35, .45), (.90, .42)], .04, .0034, M); g(t, a, [(.5, -.45), (.95, -.5)], .04, .0026, M)
    t, r, d, L = frame('lowerleg01.L', 'foot.L'); f = fwd - d * (fwd @ d); f /= np.linalg.norm(f); o = np.cross(f, d); s = 1 if o[0] > 0 else -1; M = ss(.0, .1, t) * ss(1.0, .9, t) * (c[:, 2] < .56) * (np.linalg.norm(r, axis=1) < .10); a = s * np.arctan2(r @ o, r @ f) / np.pi
    g(t, a, [(.10, .45), (.55, .55)], .04, .0036, M); g(t, a, [(.12, 1.0), (.45, .98), (.52, .8)], .035, .0034, M); g(t, a, [(.12, -1.0), (.5, -.95), (.56, -.7)], .035, .0034, M); g(t, a, [(.08, -.12), (.85, -.16)], .035, .0022, M)
    return h
