"""HARVESTER pictures: hull steel (repeats every 16 m) and trim sheet (repeats along u every 8 m): tex/ship_hull_*, ship_trim_*, ship_text. run.py cmd python machines/src/ship_tex.py
Trim sheet, v from the top: 0 pipe with rings | 1 small pipe | 2 windows | 3 truss | 4 strip of light | 5 ribs / louvres | 6 two rows of four machine plates"""
import numpy as np, os, sys; from PIL import Image; from scipy.ndimage import gaussian_filter as gf
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); T = os.path.dirname(H) + '/tex/'; R = np.random.default_rng(8); S = 2048; ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
g8 = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.maximum(a, 1e-6) ** (1 / 2.4) - .055); sv = lambda a, n: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(T + n)
def nz(sy, sx=None, shape=(S, S), mode='wrap'): n = gf(R.standard_normal(shape), (sy, sx or sy), mode=mode); return n / n.std()
def mix(c, col, m): return c * (1 - m[..., None]) + np.array(col) * m[..., None]
def normal(h, ppm, mode='wrap'): gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * .5 * ppm; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * .5 * ppm; n = np.stack([-gx, gy, np.ones_like(gx)], -1); return n / np.linalg.norm(n, axis=-1, keepdims=True)
half = lambda a: a.reshape(S // 2, 2, S // 2, 2, -1).mean((1, 3))
Y, X = np.mgrid[0:S, 0:S] / S
def rust(c, ro, src, L=260, k=1.):     # rust starts at src and runs down
    run = src.copy(); a = src.copy()
    for i in range(9): a = np.maximum(a * .82, 0); run = np.maximum(run, np.roll(a, int(L / 9 * (i + 1) * .5), 0) * (.95 - .09 * i))
    run = gf(run, (10, 1.2), mode='wrap') * np.clip(.7 + .5 * nz(60, 2.5), 0, 1.6) * k; run = np.clip(run, 0, 1); c = mix(c, (.115, .046, .020), np.clip(run * .9, 0, .9)); c = mix(c, (.20, .080, .030), np.clip(src * .5 * k, 0, .6)); return c, ro + .30 * run
ONLY = sys.argv[1] if len(sys.argv) > 1 else ''
def hull_():
  exec(HULL, globals())
def trim_():
  exec(TRIM, globals())
def text_():
  exec(TEXT, globals())
HULL = r'''
# ---- hull: plates 4 x 2 m in a brick pattern, welds, dents between the frames, old paint
ppm = S / 16; c = np.ones((S, S, 3)) * np.array([.020, .021, .024]); h = np.zeros((S, S)); ro = np.full((S, S), .50); seam = np.zeros((S, S)); rows = 8
for r in range(rows):
    y0 = r / rows; m = (Y >= y0) & (Y < y0 + 1 / rows); off = R.random() * .25; cuts = np.sort((np.arange(4) / 4 + off + R.uniform(-.05, .05, 4)) % 1)
    for i, q in enumerate(cuts): d = np.abs((X - q + .5) % 1 - .5) * 16; seam = np.maximum(seam, np.clip(1 - d / .028, 0, 1) * m); n = cuts[(i + 1) % 4]; w = ((X - q) % 1 < (n - q) % 1) & m; t = R.uniform(.72, 1.35); c[w] *= t; ro[w] += R.uniform(-.06, .06); c[w] += R.uniform(-.002, .003) * np.array([1, .9, .8])
    d = np.abs((Y - y0 + .5) % 1 - .5) * 16; seam = np.maximum(seam, np.clip(1 - d / .032, 0, 1))
h += seam * .014 * (1 + .25 * nz(2)); h -= .016 * (.5 - .5 * np.cos(Y * 2 * np.pi * 16)) * (.5 - .5 * np.cos(X * 2 * np.pi * 20)) * np.clip(.7 + .5 * nz(70), 0, 2); h += .0016 * nz(3) + .003 * nz(14)
c *= (1 + .10 * nz(40) + .06 * nz(6))[..., None]; pat = ss(.9, 1.5, nz(34) + .3 * nz(6)); c = mix(c, (.050, .052, .056), pat * .55); ro += .10 * pat; src = np.clip(ss(1.4, 2.3, nz(5, 9) + 1.0 * gf(seam, 2, mode='wrap')) , 0, 1); c, ro = rust(c, ro, src, 420, .48); salt = ss(.6, 2.2, nz(90, 5) + .5 * nz(30)); c = mix(c, (.12, .125, .13), salt * .16); ro += .12 * salt
sv(g8(c), 'ship_hull_albedo.png'); ao = np.clip(1 - .5 * np.clip(gf(h, 5, mode='wrap') - h, 0, .02) * 60, 0, 1); sv(half(np.stack([ao, np.clip(ro + .05 * nz(4), .12, 1), np.zeros((S, S))], -1)), 'ship_hull_orm.png'); sv(half(normal(gf(h, .7, mode='wrap'), ppm) * .5 + .5), 'ship_hull_normal.png'); print('hull done', flush=True)
'''
TRIM = r'''
# ---- trim sheet, 256 dots per metre along u
ppm = 256.; c = np.ones((S, S, 3)) * np.array([.030, .031, .034]); h = np.zeros((S, S)); ro = np.full((S, S), .45); me = np.zeros((S, S)); em = np.zeros((S, S)); u = X * 8; EDGE = [0, .125, .1875, .3125, .4375, .5, .625, 1.]; px = Y * 8
def row(i): return (Y >= EDGE[i]) & (Y < EDGE[i + 1]), (Y - EDGE[i]) / (EDGE[i + 1] - EDGE[i])
RO = (Y < EDGE[2]); nn = lambda q: np.where(RO, nz(q * .45, q * 3.2), nz(q))      # rows for pipes are pulled 7 times around the pipe: noise is stretched the other way, so it looks even
m, v = row(0); d = np.abs(((u + .0) % 2) - 1); fl = np.clip((.10 - np.abs(d - .85)) / .02, 0, 1); h += m * (fl * .03 + .0014 * nn(9)); bolt = 0. * np.clip((.022 - np.hypot(((u % 2) - 1.0 + .85 * np.sign(1 - u % 2)) , ((v * 12) % 1 - .5) * .085)) / .006, 0, 1); h += m * bolt * .018; band = m & (u > 4.4) & (u < 4.9); c[band] = (.55, .165, .022); c[m] *= (1 + .10 * nn(26))[m][:, None]; me += m * fl * .7
m, v = row(1); h += m * .012 * np.clip((.05 - np.abs((u % 1) - .5)) / .01, 0, 1); c[m] = (.075, .078, .084); me += m * .8; ro[m] = .38
# windows: two decks of narrow slits, a third of them lit
m, v = row(2); k = np.floor(u / .5).astype(int); dk = np.floor(v * 2).astype(int); lit = R.random((16, 2)); w = (np.abs((u % .5) - .25) < .15) & (np.abs((v * 2) % 1 - .52) < .20) & m; h -= .03 * gf(w.astype(float), 1.2); L = lit[np.clip(k, 0, 15), np.clip(dk, 0, 1)]; c[w] = (.010, .012, .014); ro[w] = .12; em += w * (L > .55) * (.35 + .65 * (L - .55) / .45); d = np.abs(v * 2 % 1 - .05); h += m * .02 * np.clip((.05 - d) / .02, 0, 1)
# truss: painted girder with dark openings
m, v = row(3); a = np.abs((u + v * 1.0) % 1 - .5) * 2; b = np.abs((u - v * 1.0) % 1 - .5) * 2; bar = np.maximum.reduce([np.clip((.20 - a) / .05, 0, 1), np.clip((.20 - b) / .05, 0, 1), np.clip((.11 - np.minimum(v, 1 - v)) / .02, 0, 1)]) * m; c = np.where(m[..., None], np.array([.004, .0042, .005]), c); c = mix(c, (.060, .062, .066), bar); h += bar * .06; ro[m] = .55
# strip of light
m, v = row(4); w = np.clip((.30 - np.abs(v - .5)) / .06, 0, 1) * m * np.clip((np.abs((u % 1) - .5) - .035) / -.01 + 1 - 1, -9, 9).clip(0, 0) if False else np.clip((.28 - np.abs(v - .5)) / .06, 0, 1) * m * np.clip((.47 - np.abs((u % 1) - .5)) / .015, 0, 1); em += w; c = mix(c, (.5, .16, .03), w); c = np.where((m & (w < .1))[..., None], np.array([.02, .021, .023]), c); h += m * .02 * np.clip((np.abs(v - .5) - .33) / .03, 0, 1)
# louvres
m, v = row(5); t = (v * 10) % 1; h += m * .05 * t; c = np.where(m[..., None], np.array([.024, .025, .028]) * (.35 + .75 * t[..., None]), c); fr = m & (np.abs((u % 2) - 1) > .93); c[fr] = (.05, .052, .056); h[fr] = .06
# eight machine plates: boxes, doors, fans, valves
for i in range(8):
    x0, y0 = (i % 4) * 2., 5. + (i // 4) * 1.5; q = (u >= x0) & (u < x0 + 2) & (px >= y0) & (px < y0 + 1.5); lx, ly = u - x0, px - y0; bd = np.minimum.reduce([lx, 2 - lx, ly, 1.5 - ly]); h += q * .03 * np.clip((bd - .03) / .02, 0, 1); c[q] = np.array([.028, .029, .032]) * R.uniform(.8, 1.4)
    for j in range(R.integers(5, 10)):
        w_, h_ = R.uniform(.12, .7), R.uniform(.10, .5); cx, cy = R.uniform(.1 + w_ / 2, 1.9 - w_ / 2), R.uniform(.1 + h_ / 2, 1.4 - h_ / 2); e = np.minimum(w_ / 2 - np.abs(lx - cx), h_ / 2 - np.abs(ly - cy)); k = np.clip(e / .012, 0, 1) * q; t = R.uniform(.02, .07); h = h * (1 - k) + (h + t) * k; c = mix(c, np.array([.030, .031, .034]) * R.uniform(.6, 2.4), k * .9)
        if R.random() < .35: ln = (np.abs((ly * 18) % 1 - .5) < .22) * k; h -= ln * .02; c = mix(c, (.006, .006, .007), ln * .9)
        if R.random() < .16: k2 = np.clip((np.minimum(.05 - np.abs(lx - cx), .025 - np.abs(ly - cy))) / .006, 0, 1) * q; em += k2; c = mix(c, (.5, .16, .03), k2)
    if i in (2, 5): r = np.hypot(lx - 1, ly - .75); th = np.arctan2(ly - .75, lx - 1); k = np.clip((.55 - r) / .012, 0, 1) * q; h = h * (1 - k) - .03 * k + k * .05 * (np.sin(th * 7 + r * 4) > 0) * (r > .12); c = mix(c, (.018, .019, .021), k); k = np.clip((.05 - np.abs(r - .58)) / .012, 0, 1) * q; h += k * .05; c = mix(c, (.07, .072, .078), k)
em = np.clip(em, 0, 1); c *= (1 + .10 * nn(24) + .05 * nn(5))[..., None]; e = np.clip(h - gf(h, 3, mode='wrap'), 0, .02) / .02; c = mix(c, (.11, .112, .118), np.clip(e * 1.2 + .3 * nn(6) - .25, 0, 1) * .45 * (em < .1)); src = ss(1.5, 2.4, nz(4, 6) + e * .8) * (em < .1); flat = (Y > EDGE[5]); c2, r2 = rust(c, ro, src * flat, 150, .55); c = np.where(flat[..., None], c2, c); ro = np.where(flat, r2, ro); sp_ = ss(1.0, 2.0, nn(18) + .5 * nn(6)) * (Y < EDGE[2]); c = mix(c, (.085, .036, .016), sp_ * .55); ro = ro + .15 * sp_      # pipes: spots of rust, no runs (the sheet goes around them); ro = np.clip(ro + .05 * nn(10), .1, 1)
ao = np.clip(1 - np.clip(gf(h, 7, mode='wrap') - h, 0, .05) * 14, .15, 1); sv(np.concatenate([g8(np.clip(c, 0, 1)), em[..., None]], -1), 'ship_trim_albedo.png'); sv(half(np.stack([ao, ro, np.clip(me, 0, 1)], -1)), 'ship_trim_orm.png'); sv(half(normal(gf(h, .8, mode='wrap'), ppm * .7) * .5 + .5), 'ship_trim_normal.png'); print('trim done', flush=True)
'''
TEXT = r'''
# ---- letters: NAUTRA, 01, sign (alpha only), 2048 x 1024
exec(open(H + '/sign.py').read()); A = np.zeros((1024, 2048)); t = Image.fromarray((text('NAUTRA', 2048) * 255).astype(np.uint8)); w = np.array(t) / 255.; r = np.where(w.max(1) > .1)[0]; w = w[r[0]:r[-1] + 1]; w = np.array(Image.fromarray((w * 255).astype(np.uint8)).resize((2000, 490), Image.LANCZOS)) / 255.; A[8:498, 24:2024] = w
w = text('01', 1024); q = np.argwhere(w > .1); w = w[q[:, 0].min():q[:, 0].max() + 1, q[:, 1].min():q[:, 1].max() + 1]; w = np.array(Image.fromarray((w * 255).astype(np.uint8)).resize((480, 480), Image.LANCZOS)) / 255.; A[532:1012, 20:500] = w; A[516:1016, 700:1200] = np.array(Image.fromarray((sign(1024) * 255).astype(np.uint8)).resize((500, 500), Image.LANCZOS)) / 255.
old = np.clip(1.15 - .55 * ss(.5, 1.6, nz(3, 5, A.shape) * .6 + nz(24, 6, A.shape) * .8), 0, 1); sv(np.stack([A, old, A * 0], -1), 'ship_text.png'); print('text done')
'''
for n_, f_ in (('hull', hull_), ('trim', trim_), ('text', text_)):
    if ONLY in ('', n_): f_()
