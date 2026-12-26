"""LAND 1: the shape of the coast by real erosion (stream power law, steep hillslopes with a critical angle), from 32 m down to 2 m cells.
Out: work/dem.npz  h (metres), area (m2 of rain that flows through a cell), 4096 x 2048 cells of 2 m, x -4096..4096, z -1000..3096.
Land frame: origin = centre of the break zone, +z = inland, shore at about z = 415."""
import numpy as np, cv2, os, sys, time
import cv2; cv2.setNumThreads(2)
from numba import njit, prange
W = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'work'); os.makedirs(W, exist_ok=True)
X0, Z0, NX, NZ, DX = -4096., -1000., 4096, 2048, 2.
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

def noise(shape, cell, seed, octaves=1, gain=.5):
    """soft value noise with features of about `cell` pixels, about -1..1"""
    o = np.zeros(shape, np.float32); a = 1.
    for k in range(octaves):
        c = max(cell / 2 ** k, 1.); r = np.random.default_rng(seed + k * 17); g = r.uniform(-1, 1, (int(shape[0] / c) + 5, int(shape[1] / c) + 5)).astype(np.float32)
        yy = (np.arange(shape[0], dtype=np.float32) / c + 1.5); xx = (np.arange(shape[1], dtype=np.float32) / c + 1.5)
        o += a * cv2.remap(g, np.broadcast_to(xx, shape).copy(), np.broadcast_to(yy[:, None], shape).copy(), cv2.INTER_CUBIC); a *= gain
    return o

def shore(x):
    """z of the waterline: long beach, high cape at -x that comes out to sea, dry flat cape at +x"""
    w = ss(-1050, -1900, x); e = np.maximum(-x - 2350, 0); k = ss(1650, 2350, x); f = np.maximum(x - 3000, 0)
    b = 16 * np.sin(x * .0061 + .8) + 9 * np.sin(x * .0147 + 2) + 4 * np.sin(x * .041)
    return 420 + b * (1 - .6 * w) - 640 * w + e * e * .0009 + e * .55 - 400 * k + f * f * .0009 + f * .3

def bump(x, z, cx, cz, rx, rz): return np.exp(-((x - cx) / rx) ** 2 - ((z - cz) / rz) ** 2)

@njit(cache=True)
def erode(h, sea, E, Sc0, talus, U, dx, order, rnd, dt, sh):
    nz, nx = h.shape; n = nz * nx; H = h.ravel(); rec = np.empty(n, np.int32); ds = np.empty(n, np.float32); A = np.full(n, dx * dx, np.float32); S = sea.ravel(); e = E.ravel(); sc = Sc0.ravel(); ta = talus.ravel(); u = U.ravel()
    for j in range(nz):
        for i in range(nx):
            k = j * nx + i; rec[k] = k; ds[k] = 1.
            if S[k]: continue
            best = 0.
            for b in range(-1, 2):
                for a in range(-1, 2):
                    if a == 0 and b == 0: continue
                    jj = j + b; ii = i + a
                    if jj < 0 or jj >= nz or ii < 0 or ii >= nx: continue
                    q = jj * nx + ii; d = dx * (1.41421356 if a and b else 1.); s = (H[k] - H[q]) / d * (.6 + .8 * rnd[(q * 7 + k * 3 + sh) % rnd.size])
                    if s > best: best = s; rec[k] = q; ds[k] = d
    for t in range(n - 1, -1, -1):
        k = order[t]
        if rec[k] != k: A[rec[k]] += A[k]
    for t in range(n):
        k = order[t]
        if S[k]: continue
        r = rec[k]
        if r == k: H[k] += min(u[k] * dt, 2.5); continue      # a pit fills slowly
        # implicit step of dh/dt = U - K A^.5 S with K = U / E, then the critical angle of the slope (gentler in the debris at the foot)
        F = u[k] / e[k] * np.sqrt(A[k]) * dt / ds[k]; v = (H[k] + u[k] * dt + F * H[r]) / (1. + F)
        t0 = min(max((H[k] - ta[k] * .35) / max(ta[k], 1.), 0.), 1.); c = sc[k] * (.42 + .58 * t0) if ta[k] > 0 else sc[k]
        # beds of hard and soft lava make ledges in the cliff
        c *= 1. + .17 * np.sin(H[k] * .21 + 1.7 * np.sin(H[k] * .053)) * t0
        m = H[r] + c * ds[k]; H[k] = v if v < m else m
    return A.reshape(nz, nx)

@njit(cache=True, parallel=True)
def relax(h, sea, k):
    o = h.copy()
    for j in prange(1, h.shape[0] - 1):
        for i in range(1, h.shape[1] - 1):
            if not sea[j, i]: o[j, i] = h[j, i] + k[j, i] * (.25 * (h[j - 1, i] + h[j + 1, i] + h[j, i - 1] + h[j, i + 1]) - h[j, i])
    return o

def maps(dx):
    nx, nz = int(NX * DX / dx), int(NZ * DX / dx); x = (X0 + (np.arange(nx) + .5) * dx).astype(np.float32)[None]; z = (Z0 + (np.arange(nz) + .5) * dx).astype(np.float32)[:, None]; sh = (nz, nx)
    n = lambda c, s, o=3: noise(sh, c / dx, s, o); wx = x + 90 * n(700, 5) + 25 * n(160, 6); wz = z + 70 * n(600, 8)
    s = shore(x) ; inl = z - s + 10 * n(60, 11, 2) * ss(-1100, -1500, x); sea = inl < 0
    head = ss(-1250, -1750, x); dry = ss(1450, 1850, wx) * ss(1750, 1150, wz - .12 * np.maximum(x - 2000, 0))
    back = 1500 + 260 * n(900, 21, 2) + 150 * np.sin(x * .0021 + 1)                           # inland distance of the main divide
    # big valleys that open to the beach
    val = np.maximum.reduce([bump(wx, z, -560, 900, 150, 900), .9 * bump(wx, z, 760, 1000, 170, 1000), .55 * bump(wx, z, 130, 700, 90, 420), .5 * bump(wx, z, -1130, 700, 80, 500)])
    E = np.exp(np.log(60.) + .32 * n(520, 31, 3)) * (1 + .34 * bump(wx, wz, -230, 1900, 420, 700) + .42 * bump(wx, wz, 330, 1750, 260, 600) + .25 * bump(wx, wz, 1250, 2100, 380, 700)) * (1 - .62 * val)
    E = E * (1 - .74 * ss(850, 1500, wx) * ss(3300, 2600, x)); E = E * (1 - head) + head * 64 * np.exp(.22 * n(400, 37, 2)) * (1 + .3 * bump(wx, wz, -2150, 700, 300, 700))
    E = E * (1 - dry) + dry * 44 * np.exp(.12 * n(300, 41, 2)) * (1 + .9 * bump(wx, wz, 2330, 620, 330, 330))
    plain = ss(230 + 90 * n(420, 43, 2), 20, inl) * (1 - head) ; E *= 1 - .965 * plain * (1 - .4 * dry)
    Sc = (1.75 + .35 * n(330, 51, 3)) * (1 - dry) + dry * (.62 + .12 * n(240, 53)); Sc = Sc * (1 - head) + head * (1.95 + .3 * n(260, 55)); Sc = Sc * (1 - .5 * plain)
    ta = (42 + 26 * n(260, 57)) * (1 - head) * (1 - dry)
    U = np.full(sh, 1., np.float32); land_edge = (z > 2960) | (x < X0 + 40) | (x > -X0 - 40)
    return [np.ascontiguousarray(np.broadcast_to(a, sh)).astype(np.float32) for a in (E, Sc, np.maximum(ta, 0), U)] + [np.ascontiguousarray(np.broadcast_to(sea | land_edge, sh)), np.broadcast_to(np.maximum(inl, 0), sh), np.broadcast_to(z, sh), np.broadcast_to(dry, sh), np.broadcast_to(plain, sh), np.broadcast_to(sea, sh)]

if __name__ == '__main__':
    rnd = np.random.default_rng(3).uniform(0, 1, 1000003).astype(np.float32); h = None; last = float(sys.argv[1]) if len(sys.argv) > 1 else 2.
    for dx, it, dt in ((32, 260, 60.), (16, 140, 42.), (8, 80, 25.), (4, 34, 11.), (2, 12, 4.)):
        if dx < last: break
        t = time.time(); E, Sc, ta, U, fix, inl, z, dry, plain, sea = maps(dx); sh = E.shape
        if h is None: h = (inl * .12 + 3 * noise(sh, 3, 77, 3)).astype(np.float32); h = np.where(z > 2960, 260, h)
        else: h = cv2.resize(h, sh[::-1], interpolation=cv2.INTER_CUBIC) + noise(sh, 5, 70 + int(dx), 2) * dx * .22 * ss(5, 40, inl)
        h = np.where(sea, 0, h); h = np.where(z > 2960, 260 + 60 * noise(sh, 300 / dx, 91, 2), h); h = np.maximum(h, .02).astype(np.float32); h[sea] = 0.
        for k in range(it):
            order = np.argsort(h, axis=None, kind='stable').astype(np.int32); A = erode(h, fix, E, Sc, ta, U, float(dx), order, rnd, dt, k * 7919)
            if dx <= 8 and k % 2 == 0: h = relax(h, fix, (.0 + .28 * plain + .14 * dry).astype(np.float32))
        print(dx, sh, 'max %.0f mean %.0f' % (h.max(), h[~sea].mean()), '%.0f s' % (time.time() - t), flush=True)
    # bend the whole land a little: no valley may follow the axes of the grid
    dx = 8192. / h.shape[1]; h = (.65 * h + .35 * cv2.GaussianBlur(h, (0, 0), 5. / dx)).astype(np.float32); h[sea] = 0; a = 26 / dx * ss(0, 420, inl + 260 * dry); X, Y = np.meshgrid(np.arange(sh[1], dtype=np.float32), np.arange(sh[0], dtype=np.float32)); X += (a * (2.6 * noise(sh, 420 / dx, 201, 3) + .9 * noise(sh, 90 / dx, 203, 2))).astype(np.float32); Y += (a * (2.6 * noise(sh, 420 / dx, 205, 3) + .9 * noise(sh, 90 / dx, 207, 2))).astype(np.float32)
    h2 = cv2.remap(h, X, Y, cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE); A = cv2.remap(A, X, Y, cv2.INTER_LINEAR); h = np.where(sea, 0, np.maximum(h2, .02))
    np.savez(os.path.join(W, 'dem.npz'), h=h.astype(np.float32), area=A, dry=dry.astype(np.float16), plain=plain.astype(np.float16), dx=8192. / h.shape[1])
    s = (-.55, .42, -.72); gz, gx = np.gradient(h, 8192. / h.shape[1]); q = np.sqrt(1 + gx * gx + gz * gz); l = np.clip((-gx * s[0] + s[1] - gz * s[2]) / q, 0, 1); im = np.where(sea, .3, l * .8 + .1)[::-1]
    cv2.imwrite(os.path.join(W, 'dem.png'), cv2.resize((np.clip(im, 0, 1) * 255).astype(np.uint8), (2048, 1024), interpolation=cv2.INTER_AREA)); cv2.imwrite(os.path.join(W, 'demh.png'), cv2.resize((h[::-1] / h.max() * 255).astype(np.uint8), (1024, 512)))
