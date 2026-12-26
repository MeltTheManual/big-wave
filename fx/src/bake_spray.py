"""Makes all spray textures of fx/ from a small numeric break-up simulation. Run: python tools/run.py --timeout=600 cmd python fx/src/bake_spray.py [finger clump mist sheet lens]
Idea: millions of points carry the water. A smooth random velocity pulls the sheet apart, and a mean-shift step (points move up the
gradient of the blurred density, like surface tension) collects it: sheet -> holes -> web -> strings -> drops. A part of the water is
fine mist and only spreads. Light: optical depth from six sides in a coarse volume, so the picture can be lit from any direction.
Output per tile:  *_p = light from +x,+y,+z (z = to the viewer), alpha = water;  *_n = light from -x,-y,-z, alpha = mist.
Optical depth is stored as sqrt(tau / TAU)."""
import sys, os, math, numpy as np, cv2
from numba import njit, prange
from scipy.ndimage import gaussian_filter
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'tex'); TAU = 6.0

@njit(fastmath=True, cache=True)
def splat(x, y, m, w, h, per):
    g = np.zeros((h, w), np.float32)
    for i in range(x.size):
        a = x[i] - 0.5; b = y[i] - 0.5; ix = int(math.floor(a)); iy = int(math.floor(b)); fx = a - ix; fy = b - iy
        for dy in (0, 1):
            for dx in (0, 1):
                u = ix + dx; v = iy + dy
                if per: u %= w; v %= h
                elif u < 0 or v < 0 or u >= w or v >= h: continue
                g[v, u] += m[i] * (fx if dx else 1 - fx) * (fy if dy else 1 - fy)
    return g

@njit(fastmath=True, parallel=True, cache=True)
def look(g, x, y, per):
    h, w = g.shape; o = np.empty(x.size, np.float32)
    for i in prange(x.size):
        a = x[i] - 0.5; b = y[i] - 0.5; ix = int(math.floor(a)); iy = int(math.floor(b)); fx = a - ix; fy = b - iy
        if per: x0 = ix % w; x1 = (ix + 1) % w; y0 = iy % h; y1 = (iy + 1) % h
        else: x0 = min(max(ix, 0), w - 1); x1 = min(max(ix + 1, 0), w - 1); y0 = min(max(iy, 0), h - 1); y1 = min(max(iy + 1, 0), h - 1)
        o[i] = (g[y0, x0] * (1 - fx) + g[y0, x1] * fx) * (1 - fy) + (g[y1, x0] * (1 - fx) + g[y1, x1] * fx) * fy
    return o

@njit(fastmath=True, cache=True)
def splat3(x, y, z, m, nx, ny, nz):
    g = np.zeros((nz, ny, nx), np.float32)
    for i in range(x.size):
        a = int(x[i]); b = int(y[i]); c = int(z[i])
        if 0 <= a < nx and 0 <= b < ny and 0 <= c < nz: g[c, b, a] += m[i]
    return g

def noise(rng, h, w, scale, per=True, ax=1.0, ay=1.0):
    """smooth periodic gaussian noise, about -1..1; scale = feature size in pixels"""
    n = gaussian_filter(rng.standard_normal((h, w)).astype(np.float32), (scale * ay, scale * ax), mode='wrap'); return n / (n.std() + 1e-9)

def grad(g, per):
    if per: return (np.roll(g, -1, 1) - np.roll(g, 1, 1)) * 0.5, (np.roll(g, -1, 0) - np.roll(g, 1, 0)) * 0.5
    a = np.zeros_like(g); b = np.zeros_like(g); a[:, 1:-1] = (g[:, 2:] - g[:, :-2]) * .5; b[1:-1] = (g[2:] - g[:-2]) * .5; return a, b

def evolve(rng, x, y, m, pop, w, h, per, steps, outs, sig, turb, spread, tens, ay=1.0):
    """yields (stage, x, y). pop: 0 = mist (only spreads), 1.. = water with its own drop size sig[pop-1] = (first, last); turb: list of (size, speed); spread: speed of the mist; ay: stretch of the noise along y"""
    vx = np.zeros(x.size, np.float32); vy = np.zeros(x.size, np.float32)
    for s, v in turb:   # half from a potential (makes strings), half free
        p = noise(rng, h, w, s, True, 1.0, ay); gx, gy = grad(p, True); k = v * s * 1.3; vx += k * look(gx, x, y, True) + .4 * v * look(noise(rng, h, w, s, True, 1.0, ay), x, y, True); vy += k * look(gy, x, y, True) * ay + .4 * v * ay * look(noise(rng, h, w, s, True, 1.0, ay), x, y, True)
    r = rng.standard_normal((2, x.size)).astype(np.float32) * spread; f = np.array([1.0] + [.10] * len(sig), np.float32)[pop]; tm = np.array([.42] + [1.0] * len(sig), np.float32)[pop]; vx = vx * tm + r[0] * f * .55; vy = vy * tm + r[1] * f * ay * .55   # the mist is carried less by the big swirls, or it would run together to smooth blobs
    sel = [np.nonzero(pop == k + 1)[0] for k in range(len(sig))]
    for i in range(steps + 1):
        if i in outs: yield outs.index(i), x, y
        q = i / steps; d = 1.0 / (1 + 1.0 * q); dx = np.zeros_like(x); dy = np.zeros_like(y)
        for k, id in enumerate(sel):
            if not id.size: continue
            s = sig[k][0] + (sig[k][1] - sig[k][0]) * q; X, Y = x[id], y[id]; g = splat(X, Y, m[id], w, h, per); L = gaussian_filter(g, (s * (1 + (ay - 1) * (1 - q)), s), mode='wrap' if per else 'constant'); L = np.log(L + 2e-3 * np.percentile(L, 99)); gx, gy = grad(L, per)
            dx[id] = np.clip(look(gx, X, Y, per) * s * s * tens, -s * .5, s * .5); dy[id] = np.clip(look(gy, X, Y, per) * s * s * tens, -s * .5, s * .5)
        x += dx + vx * d; y += dy + vy * d

def pick(rng, d, n):
    """n points from a density picture"""
    h, w = d.shape; c = np.cumsum(d.ravel().astype(np.float64)); i = np.searchsorted(c, rng.random(n) * c[-1]); return (i % w + rng.random(n)).astype(np.float32), (i // w + rng.random(n)).astype(np.float32)

def torn(rng, h, w, parts, ay=1.0):
    """lognormal density with many scales: real spray is clumps in clumps"""
    e = 0
    for s, a in parts: e = e + a * noise(rng, h, w, s, True, 1.0, ay)
    return np.exp(e)

def light(x, y, z, m, w, h, d, tau_core):
    """six light values for each point (0..1). x,y,z in pixels, z toward the viewer, y down"""
    c = 4; nx, ny, nz = w // c, h // c, max(8, int(d // c)); X, Y, Z = x / c, y / c, np.clip(z / c + nz / 2, 0, nz - .01); g = gaussian_filter(splat3(X, Y, Z, m, nx, ny, nz), .7)
    core = np.percentile(g.sum(0)[g.sum(0) > g.sum(0).max() * .1], 85); g *= tau_core / core; ix = np.clip(X, 0, nx - 1).astype(np.int32); iy = np.clip(Y, 0, ny - 1).astype(np.int32); iz = Z.astype(np.int32); o = []
    for ax, sg in ((2, 1), (1, -1), (0, 1), (2, -1), (1, 1), (0, -1)):   # +x right, +y up (rows go down), +z viewer, then the opposite sides
        t = np.flip(np.cumsum(np.flip(g, ax), ax), ax) if sg > 0 else np.cumsum(g, ax); t = t - g * .5; o.append((.72 * np.exp(-1.15 * t) + .28 * np.exp(-.28 * t))[iz, iy, ix].astype(np.float32))
    tf = np.flip(np.cumsum(np.flip(g, 0), 0), 0) - g * .5; return o, np.exp(-tf)[iz, iy, ix].astype(np.float32)

def picture(x, y, z, m, pop, w, h, d, ss, gain, gmist, tau_core=3.2, win=None, grain=None):
    """one tile in final size: (h/ss, w/ss, 8)"""
    L, vis = light(x, y, z, m, w, h, d, tau_core); mist = pop == 0; wt = ~mist; res = lambda a: cv2.resize(a, (w // ss, h // ss), interpolation=cv2.INTER_AREA)
    a = splat(x[wt], y[wt], m[wt], w, h, False); a = gaussian_filter(a, .5); b = gaussian_filter(splat(x[mist], y[mist], m[mist], w, h, False), .9 * ss)
    if grain is not None: b = b * grain
    v = m * (vis + .02); s = splat(x, y, v, w, h, False); base = gaussian_filter(s, 5 * ss) + 1e-9; o = np.zeros((h // ss, w // ss, 8), np.float32)
    for k, l in enumerate(L):
        c = splat(x, y, v * l, w, h, False); wide = gaussian_filter(c, 5 * ss) / base; fine = gaussian_filter(c, .7) ; sf = gaussian_filter(s, .7); mix = (fine + wide * base * .02) / (sf + base * .02); o[..., (0, 1, 2, 4, 5, 6)[k]] = res(mix.astype(np.float32))
    A, B = res(a) * gain, res(b) * gmist
    if win is not None: A *= win; B *= win
    o[..., 3] = np.sqrt(np.clip(A / TAU, 0, 1)); o[..., 7] = np.sqrt(np.clip(B / TAU, 0, 1)); return o

def edge(w, h, l, t, r, b):
    X = np.minimum(np.clip((np.arange(w) + .5) / l, 0, 1), np.clip((w - np.arange(w) - .5) / r, 0, 1)); Y = np.minimum(np.clip((np.arange(h) + .5) / t, 0, 1), np.clip((h - np.arange(h) - .5) / b, 0, 1)); s = lambda q: q * q * (3 - 2 * q); return (s(Y)[:, None] * s(X)[None]).astype(np.float32)

def save(name, sheet):
    s = np.clip(sheet * 255 + .5, 0, 255).astype(np.uint8)
    for n, o in (('p', 0), ('n', 4)): cv2.imwrite(os.path.join(OUT, f'{name}_{n}.png'), s[..., [o + 2, o + 1, o, o + 3]])
    print(name, s.shape, 'alpha mean', sheet[..., 3].mean(), sheet[..., 7].mean(), flush=True)

def finger(seed, tw=256, th=512, ss=2, n=2200000):
    """a jet from the bottom to the top: height = speed at which the water left. 8 stages of the break-up"""
    rng = np.random.default_rng(100 + seed); w, h = tw * ss, th * ss; Y, X = np.mgrid[0:h, 0:w].astype(np.float32); X = X / w * 2 - 1; S = 1 - Y / h; d = np.zeros((h, w), np.float32); wob = noise(rng, h, w, 60, ay=2) * .05 + noise(rng, h, w, 22, ay=2.5) * .025
    k = rng.integers(7, 13); main = rng.uniform(-.25, .25)
    for i in range(k):
        big = i < 2; top = rng.uniform(.80, .96) if big else rng.uniform(.25, .9); c = main + rng.uniform(-.16, .16) if big else rng.uniform(-.7, .7); wd = rng.uniform(.13, .22) if big else rng.uniform(.03, .13); ln = rng.uniform(-.15, .15); s = np.clip(S / top, 0, 1.3)
        cx = c * (.12 + .88 * S ** .75) + ln * s * s + wob * (.3 + S); W = wd * (.30 + .95 * s ** .8) * np.clip(1.12 - s ** 6, .05, 1); q = (X - cx) / W; d += np.exp(-q * q * 1.3) * (1.15 - .85 * s) * np.clip((1.06 - s) * 9, 0, 1) * (1.3 if big else rng.uniform(.4, 1.0)) * (.12 / (wd + .06))
    d += .05 * np.exp(-((X - main * S) / (.25 + .45 * S)) ** 2 * 2) * np.clip(S * 6, 0, 1) * np.clip((1 - S) * 3, 0, 1)   # single drops all around
    d *= torn(rng, h, w, ((70, .35), (28, .45), (11, .5), (4.5, .45)), 2.6) * np.clip(S * 28, 0, 1)
    x, y = pick(rng, d, n); s = 1 - y / h; z = ((look(noise(rng, h, w, 40, ay=3), x, y, True) * .35 + rng.standard_normal(n) * .3) * (.10 + .22 * s) * w * .5).astype(np.float32); pop = rng.choice(4, n, p=(.40, .28, .20, .12)); m = np.array([.55, 1, 1, 1], np.float32)[pop]; o = [None] * 8; win = edge(tw, th, 16, 14, 16, 10)
    gr = torn(rng, h, w, ((26, .45), (10, .5), (4.5, .5), (2, .4)), 2.4); gr = np.minimum(gr / gr.mean(), 4); Q = 5
    for q, X, Y in evolve(rng, x, y, m, pop, w, h, False, 40, [0, 3, 7, 12, 18, 25, 32, 40], ((2.6, 1.7), (4.5, 2.6), (8, 4.2)), ((80, .9), (30, .7), (12, .45), (5, .25)), .42, 2.2, 2.0):
        o[q] = picture(X, Y, z, m, pop, w, h, w * .7, ss, .27 * (1 - .03 * q), .20, 3.0, win, 1 + (gr - 1) * min(q / Q + .15, 1))
    return o

def clump(seed, t=256, ss=3, n=1900000):
    """a thrown lump of white water: a torn core and rays, seen from any side"""
    rng = np.random.default_rng(500 + seed); w = h = t * ss; Y, X = np.mgrid[0:h, 0:w].astype(np.float32); X = X / w * 2 - 1; Y = Y / h * 2 - 1; X = X + noise(rng, h, w, 70) * .07 + noise(rng, h, w, 26) * .035; Y = Y + noise(rng, h, w, 70) * .07 + noise(rng, h, w, 26) * .035; d = np.zeros((h, w), np.float32); R = np.hypot(X, Y)
    for i in range(rng.integers(6, 11)): a = rng.uniform(0, 6.283); r = rng.uniform(.0, .42); s = rng.uniform(.10, .30); d += np.exp(-((X - np.cos(a) * r) ** 2 + (Y - np.sin(a) * r) ** 2) / (s * s)) * rng.uniform(.4, 1)
    for i in range(rng.integers(10, 20)):
        a = rng.uniform(0, 6.283); L = rng.uniform(.45, .92); s = rng.uniform(.02, .07); u = X * np.cos(a) + Y * np.sin(a); v = -X * np.sin(a) + Y * np.cos(a); q = np.clip(u / L, 0, 1.2); d += np.exp(-(v / (s * (.5 + q))) ** 2) * np.clip(u * 12, 0, 1) * (1.05 - .8 * q) * np.clip((1.05 - q) * 8, 0, 1) * rng.uniform(.3, .8)
    d += .04 * np.exp(-R * R * 3); d *= torn(rng, h, w, ((60, .4), (24, .5), (10, .5), (4.5, .45))) * np.clip((1 - R) * 5, 0, 1)
    x, y = pick(rng, d, n); z = ((look(noise(rng, h, w, 45), x, y, True) * .4 + rng.standard_normal(n) * .35) * .3 * w * .5).astype(np.float32); pop = rng.choice(4, n, p=(.42, .27, .19, .12)); m = np.array([.55, 1, 1, 1], np.float32)[pop]; o = [None] * 8; win = edge(t, t, 16, 16, 16, 16)
    gr = torn(rng, h, w, ((26, .45), (10, .5), (4.5, .5), (2, .4)), 1.0); gr = np.minimum(gr / gr.mean(), 4); Q = 5
    for q, X, Y in evolve(rng, x, y, m, pop, w, h, False, 40, [0, 3, 7, 12, 18, 25, 32, 40], ((3.6, 2.4), (6, 3.8), (11, 6)), ((100, 1.5), (40, 1.1), (16, .7), (7, .4)), .75, 2.2):
        o[q] = picture(X, Y, z, m, pop, w, h, w * .7, ss, .40 * (1 - .03 * q), .28, 3.0, win, 1 + (gr - 1) * min(q / Q + .15, 1))
    return o

def mist(seed, t=256, ss=2, n=1200000):
    """drifting fine spray: torn veils of very small drops. 4 stages"""
    rng = np.random.default_rng(900 + seed); w = h = t * ss; Y, X = np.mgrid[0:h, 0:w].astype(np.float32); X = X / w * 2 - 1; Y = Y / h * 2 - 1; X = X + noise(rng, h, w, 60) * .10; Y = Y + noise(rng, h, w, 60) * .10; R = np.hypot(X, Y); d = np.exp(-R * R * 3.2) * torn(rng, h, w, ((60, .55), (26, .5), (11, .4), (5, .25)))
    x, y = pick(rng, d, n); z = (look(noise(rng, h, w, 40), x, y, True) * w * .07 + rng.standard_normal(n) * w * .06).astype(np.float32); pop = rng.choice(2, n, p=(.8, .2)); m = np.array([1, .8], np.float32)[pop]; o = [None] * 4; win = edge(t, t, 30, 30, 30, 30)
    gr = torn(rng, h, w, ((26, .45), (10, .5), (4.5, .5), (2, .4)), 1.0); gr = np.minimum(gr / gr.mean(), 4); Q = 3
    for q, X, Y in evolve(rng, x, y, m, pop, w, h, False, 24, [1, 7, 14, 24], ((2.6, 2.2),), ((90, 1.6), (36, 1.0), (14, .6)), .45, 1.2):
        o[q] = picture(X, Y, z, m, pop, w, h, w * .6, ss, .20, .22, 1.5, win, 1 + (gr - 1) * min(q / Q + .15, 1))
    return o

def sheet():
    """tileable water sheet, 8 stages; layer 8, 9 = spindrift: fine torn strings along v, layer 10, 11 = soft veil. rg = slope, b = light through it, a = water"""
    t, ss, L = 1024, 1, []; w = h = t; rng = np.random.default_rng(7)
    gr = torn(rng, h, w, ((24, .4), (9, .45), (4, .45), (2, .35)), 2.4); gr = np.minimum(gr / gr.mean(), 4)
    def out(X, Y, m, gain, bl=.6, soft=0.0, g=0.0, mi=None):
        a = splat(X, Y, m, w, h, True)
        if mi is not None: b = splat(X[mi], Y[mi], m[mi], w, h, True); a = a - b + gaussian_filter(b, 1.2, mode='wrap') * (1 + (gr - 1) * g)
        a = gaussian_filter(a, bl, mode='wrap'); a = a / a.mean(); tau = a * gain
        if soft: tau = tau * (1 - soft) + soft * gaussian_filter(tau, 9, mode='wrap')
        f = gaussian_filter(np.minimum(tau, 3), 1.6, mode='wrap'); gx, gy = grad(f, True); wide = gaussian_filter(tau, 14, mode='wrap'); L.append(np.stack([np.clip(.5 + gx * .9, 0, 1), np.clip(.5 + gy * .9, 0, 1), np.exp(-.5 * tau - .35 * wide) ** .8, np.sqrt(np.clip(tau / TAU, 0, 1))], -1))
    n = 5000000; ay = 2.2; x, y = pick(rng, torn(rng, h, w, ((90, .22), (40, .22), (16, .22), (6, .15)), ay), n); m = np.ones(n, np.float32); pop = rng.choice(4, n, p=(.12, .20, .30, .38)); m = np.array([.7, 1, 1, 1], np.float32)[pop]
    for q, X, Y in evolve(rng, x, y, m, pop, w, h, True, 46, [0, 4, 8, 13, 19, 26, 35, 46], ((3, 1.8), (6, 3), (11, 5)), ((110, .8), (44, .7), (17, .5), (7, .25)), .4, 1.6, ay): out(X, Y, m, 1.5 - .10 * q, g=min(q / 4, 1), mi=pop == 0)
    for k in range(2):
        n = 3500000; x, y = pick(rng, torn(rng, h, w, ((60, .5), (22, .55), (8, .5), (3.5, .4)), 4.5), n); pop = rng.choice(3, n, p=(.6, .25, .15)); m = np.ones(n, np.float32)
        for q, X, Y in evolve(rng, x, y, m, pop, w, h, True, 14 + 8 * k, [14 + 8 * k], ((2.2, 1.5), (4, 2.4)), ((50, .8), (18, .7), (7, .4)), .3, 2.0, 4.0): out(X, Y, m, .75, .6, .1, 1.0, pop == 0)
    for k in range(2): d = torn(rng, h, w, ((90, .5), (36, .5), (14, .4), (6, .3), (2.5, .2)), 2.2); out(*pick(rng, d, 4000000), np.ones(4000000, np.float32), .6, 1.4)
    s = np.concatenate([np.concatenate(L[r * 4:r * 4 + 4], 1) for r in range(3)], 0); s = np.clip(s * 255 + .5, 0, 255).astype(np.uint8); cv2.imwrite(os.path.join(OUT, 'sheet.png'), s[..., [2, 1, 0, 3]]); print('sheet', s.shape, [round(float(l[..., 3].mean()), 3) for l in L], flush=True)

if __name__ == '__main__':
    a = sys.argv[1:] or ['finger', 'clump', 'mist', 'sheet']; quick = 'quick' in a
    if 'finger' in a:   # 16 columns x 8 rows: rows = stages of two groups of 8 variants?  -> column = stage + 8 * (variant & 1), row = variant >> 1
        S = np.zeros((4096, 4096, 8), np.float32)
        for v in range(2 if quick else 16):
            for q, t in enumerate(finger(v)): c = q + 8 * (v & 1); r = v >> 1; S[r * 512:r * 512 + 512, c * 256:c * 256 + 256] = t
            print('finger', v, flush=True)
        save('finger', S[:512] if quick else S)
    if 'clump' in a:    # column = stage, row = variant
        S = np.zeros((2048, 2048, 8), np.float32)
        for v in range(1 if quick else 8):
            for q, t in enumerate(clump(v)): S[v * 256:v * 256 + 256, q * 256:q * 256 + 256] = t
            print('clump', v, flush=True)
        save('clump', S[:256] if quick else S)
    if 'mist' in a:     # column = stage + 4 * (variant & 1)
        S = np.zeros((2048, 2048, 8), np.float32)
        for v in range(2 if quick else 16):
            for q, t in enumerate(mist(v)): c = q + 4 * (v & 1); r = v >> 1; S[r * 256:r * 256 + 256, c * 256:c * 256 + 256] = t
        save('mist', S[:256] if quick else S)
    if 'sheet' in a: sheet()
