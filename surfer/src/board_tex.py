# Board pictures: colour, normal, roughness. Own design. The sheet is in metres of arc, so nothing is stretched. Layout of u: deck 0-.30, bottom .30-.60, pad .62-.82, fins and plug .84-1
import numpy as np, os, sys
from PIL import Image
from scipy.ndimage import gaussian_filter
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); from uvraster import noise; import board_def as B; T = os.path.dirname(H) + '/tex/'; os.makedirs(T, exist_ok=True)
W, Hh = 2048, 4096; ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); hx = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
CREAM, CORAL, RED, NAVY, TEAL, SAND = map(hx, ('ece6d8', 'e8603a', 'b8281f', '14283f', '1f7f86', 'e3b36a'))
col = np.zeros((Hh, W, 3), np.float32) + .5; hgt = np.zeros((Hh, W), np.float32); rou = np.full((Hh, W), .1, np.float32); wax = np.zeros((Hh, W), np.float32)
v = 1 - (np.arange(Hh) + .5) / Hh; Z = (v * 2 - 1) * B.VSPAN; px = 2 * B.VSPAN / Hh
def mix(a, b, m): return a * (1 - m[..., None]) + b * m[..., None]
def design(x, z, deck):
    aa = px * 1.2; m = lambda d: ss(aa, -aa, d); c = np.broadcast_to(CREAM, x.shape + (3,)).copy(); s = z / B.HALF; sx = x if deck else -x
    # nose fade coral to red, with a hard wave edge; three swells run along the board
    e = z - (.36 + .055 * np.sin(sx * 21 + .6) + .32 * sx); c = mix(c, CORAL * (1 - .0) + 0, m(-e)); c = mix(c, RED, ss(.0, .5, e) * m(-e))
    for k, (o, w, q) in enumerate(((-.030, .010, NAVY), (-.058, .013, TEAL), (-.090, .006, SAND), (-.112, .003, NAVY))): c = mix(c, q, m(np.abs(e - o) - w / 2 * (1 + .5 * np.sin(sx * 14 + k))))
    e2 = -z - (.60 + .04 * np.sin(sx * 24 + 2.) - .25 * sx); c = mix(c, NAVY, m(-e2)); c = mix(c, TEAL, m(np.abs(e2 + .024) - .006)); c = mix(c, CORAL, m(np.abs(e2 + .043) - .0025))
    # badge: a sun over a rolling wave
    by, r = (.175, .060) if deck else (-.02, .150); q = np.stack([sx / r, (z - by) / r]); d = np.hypot(*q); ring = np.abs(d - .95) - .05; a = np.arctan2(q[1] + .05, q[0] - .10); R = .52 - .052 * (a + np.pi); curl = np.abs(np.hypot(q[0] - .10, q[1] + .05) - R) - .085 * (1.1 - .1 * (a + np.pi)); sea = np.abs(q[1] + .55 + .05 * np.sin(q[0] * 8)) - .05; sun = np.hypot(q[0] + .42, q[1] - .48) - .16
    mm = lambda d: ss(aa / r, -aa / r, d); c = mix(c, NAVY, mm(ring)); c = mix(c, TEAL, mm(np.maximum(curl, d - .9))); c = mix(c, NAVY, mm(np.maximum(sea, d - .9))); c = mix(c, CORAL, mm(sun))
    c = mix(c, hx('8a5a34') * (1 + .25 * np.sin(z * 900)[..., None] * 0), m(np.abs(x) - .0016) * (e < 0) * (e2 < 0) * .8); return c   # stringer
def side(u0, u1, deck):
    i0, i1 = int(u0 * W), int(u1 * W); U = (np.arange(i0, i1) + .5) / W; X = np.zeros((Hh, i1 - i0), np.float32); Rr = np.zeros_like(X)
    for j in range(Hh): X[j], Rr[j] = B.x_of_u((U - u0) / (u1 - u0), Z[j], deck)     # Rr: 1 at the rail
    zz = np.repeat(Z[:, None], X.shape[1], 1).astype(np.float32); c = design(X, zz, deck); aa = px * 1.2
    rail = ss(.80, .86, Rr); c = mix(c, np.where((zz > .30)[..., None], RED, NAVY), rail * .95); c = mix(c, SAND, ss(aa, -aa, np.abs(Rr - .77) * .2 - .0012) * .9)
    h = np.zeros_like(X); ro = np.full_like(X, .075); wx = np.zeros_like(X); sh = X.shape; wv = (np.sin(X / .0011 * np.pi) * np.sin(zz / .0011 * np.pi)); c = c * (1 + .012 * wv[..., None]) * (1 + .012 * noise(sh, 60, 4, 3)[..., None])
    if deck:                                       # wax: lumps, thin where the feet stand, sand and dirt in it
        w = ss(.180, .150, np.abs(X) + .008 * noise(sh, 70, 9, 2)) * ss(.47, .43, zz + .012 * noise(sh, 90, 12, 2)) * ss(-.44, -.42, zz); foot = lambda cx, cz, ang, L, Wd: np.exp(-((((X - cx) * np.cos(ang) + (zz - cz) * np.sin(ang)) / L) ** 4 + ((-(X - cx) * np.sin(ang) + (zz - cz) * np.cos(ang)) / Wd) ** 4)); wear = np.clip(foot(0, .265, -.49, .135, .055) + foot(0, -.40, 0, .13, .06) + .5 * foot(.02, .20, -.4, .13, .06), 0, 1)
        l1 = noise(sh, 7, 31, 1); l2 = noise(sh, 16, 33, 2); lumps = ss(.1, 1.1, l1 * .7 + l2 * .5); th = w * (.30 + .70 * lumps) * (1 - .72 * wear); dirt = ss(.3, 1.6, noise(sh, 40, 41, 3)) * .35 + wear * .45
        c = mix(c, np.array([.86, .85, .80]), th * .50); c = c * (1 - (w * dirt * .22)[..., None] * np.array([.8, .95, 1.1])); h += th * .0006; ro = ro * (1 - w) + w * (.42 + .16 * lumps - .1 * wear); wx = w * (1 - .5 * wear)
        h -= .0008 * (np.exp(-(((X - .03) / .03) ** 2 + ((zz - .29) / .035) ** 2)) + np.exp(-(((X + .05) / .03) ** 2 + ((zz - .245) / .035) ** 2)))   # pressure dents
    sc = noise(sh, 3, 55, 1); ro += .02 * ss(1, 2.5, sc); col[:, i0:i1] = c; hgt[:, i0:i1] = h; rou[:, i0:i1] = ro; wax[:, i0:i1] = wx
side(0, .30, True); side(.30, .60, False)
# pad: diamond grooves, EVA foam, own small badge
i0, i1 = int(.62 * W), int(.82 * W); X = ((np.arange(i0, i1) + .5) / W - .62) / .20 * .34 - .17; X, zz = np.meshgrid(X, Z); g = lambda t: np.abs(t / .0085 - np.floor(t / .0085) - .5) * 2; a = (X + zz) * .7071; b = (X - zz) * .7071; gr = np.minimum(1 - g(a), 1 - g(b)); dm = ss(.10, .34, gr); f = noise(X.shape, 2.2, 61, 1); c = mix(np.broadcast_to(hx('1b1d22'), X.shape + (3,)).copy(), hx('3a3f47'), dm) * (1 + .06 * f[..., None]); bar = ss(.0012, 0, np.abs(np.abs(X) - .121) - .004); c = mix(c, CORAL * .9, bar); hgt[:, i0:i1] = dm * .0011 + f * .00004; col[:, i0:i1] = c; rou[:, i0:i1] = .78
# fins and plug
i0 = int(.84 * W); U, VV = np.meshgrid((np.arange(i0, W) + .5) / W, v); t = (VV * 8) % 1; c = mix(np.broadcast_to(NAVY, U.shape + (3,)).copy(), TEAL, ss(.35, .9, t)); hon = np.abs(np.sin(U * 900) * np.sin(VV * 1700)); c = c * (.92 + .1 * hon[..., None]); c = np.where((VV > .5)[..., None], hx('16181c'), c); col[:, i0:] = c; rou[:, i0:] = .12
gy, gx = np.gradient(gaussian_filter(hgt, .6)); mx = .5 / (.30 * W); nx, ny = -gx / .00049, gy / px; N = np.stack([nx, ny, np.ones_like(nx)], -1); N /= np.linalg.norm(N, axis=-1, keepdims=True); sv = lambda a, n: Image.fromarray((a.clip(0, 1) * 255 + .5).astype(np.uint8)).save(T + n)
sv(col, 'board_albedo.png'); sv(N * .5 + .5, 'board_normal.png'); ao = 1 - np.clip(gaussian_filter(hgt, 4) - hgt, 0, .001) * 500; sv(np.stack([ao, rou, wax], -1)[::2, ::2], 'board_orm.png'); print('board textures done')
