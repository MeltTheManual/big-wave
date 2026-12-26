# Small tiling pictures (pores, weave, water drops), the print of the shorts, eye and teeth. numpy only, saved with Blender.
import bpy, os, sys, numpy as np, shutil
H = os.path.dirname(os.path.abspath(__file__)); O = H + '/build/'; T = os.path.dirname(H) + '/tex/'; A = H + '/x_assets/'; rng = np.random.default_rng(4)
def save(a, name): h, w = a.shape[:2]; a = np.concatenate([a, np.ones((h, w, 4 - a.shape[2]))], 2) if a.shape[2] < 4 else a; im = bpy.data.images.new(name, w, h, alpha=True, is_data=True); im.alpha_mode = 'CHANNEL_PACKED'; im.pixels.foreach_set(np.clip(a, 0, 1)[::-1].astype(np.float32).ravel()); im.filepath_raw = T + name + '.png'; im.file_format = 'PNG'; im.save(); bpy.data.images.remove(im)
def load(p): im = bpy.data.images.load(p); im.colorspace_settings.name = 'Non-Color'; w, h = im.size; a = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(a); bpy.data.images.remove(im); return a.reshape(h, w, 4)[::-1]
def blur(a, s): h, w = a.shape; k = np.exp(-2 * (np.pi * s) ** 2 * (np.fft.fftfreq(h)[:, None] ** 2 + np.fft.rfftfreq(w)[None] ** 2)); return np.fft.irfft2(np.fft.rfft2(a) * k, (h, w))
def nz(sh, s): a = blur(rng.standard_normal(sh), s); return a / a.std()
def nrm(h, k): gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k; n = np.stack([-gx, gy, np.ones_like(h)], -1); return n / np.linalg.norm(n, axis=-1, keepdims=True) * .5 + .5
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def cells(sz, n, jitter=1):                     # distance to the nearest and second nearest point, tiling
    P = (np.stack(np.meshgrid(np.arange(n), np.arange(n)), -1).reshape(-1, 2) + .5 + (rng.random((n * n, 2)) - .5) * jitter) * sz / n; Y, X = np.mgrid[:sz, :sz]; d1 = np.full((sz, sz), 1e9); d2 = d1.copy(); g = {}
    for i, p in enumerate(P):
        r = int(sz / n * 1.8); xs = np.arange(int(p[0]) - r, int(p[0]) + r); ys = np.arange(int(p[1]) - r, int(p[1]) + r); d = np.hypot(xs[None] - p[0], ys[:, None] - p[1]); ix = np.ix_(ys % sz, xs % sz); a, b = d1[ix], d2[ix]; d2[ix] = np.minimum(np.maximum(a, np.minimum(d, b)), np.where(d < a, a, np.minimum(b, d))); d1[ix] = np.minimum(a, d)
    return d1 * n / sz, d2 * n / sz
# pores: small plates with furrows, plus round pores
d1, d2 = cells(512, 36); fur = ss(.0, .22, d2 - d1); p1, _ = cells(512, 22); pore = 1 - np.exp(-(p1 / .16) ** 2); h = blur(fur * .7 + pore * .6 + nz((512, 512), 1.2) * .10, .8); a = nrm(h, .85); a[..., 2] = .5 + (h - h.mean()) * .6; save(a, 'pores')
# weave of the shorts: fine ribs with small slubs
Y, X = np.mgrid[:256, :256]; w = np.sin(X * 2 * np.pi / 8) * np.cos(Y * 2 * np.pi / 8); h = w * .5 + np.maximum(np.sin((X + Y) * 2 * np.pi / 16), 0) * .4 + nz((256, 256), 2) * .12; a = nrm(h, .45); a[..., 2] = .5 + .25 * h / np.abs(h).max(); save(a, 'weave')
# water on skin and board: drops of many sizes and a few running lines. A = cover, B = height
S = 1024; h = np.zeros((S, S))
for n, lo, hi in ((60, 9, 17), (260, 5, 9), (1100, 2.2, 5)):
    for _ in range(n):
        r = rng.uniform(lo, hi); cx, cy = rng.random(2) * S; e = rng.uniform(1., 1.35); R = int(r * 1.6) + 2; xs, ys = np.arange(int(cx) - R, int(cx) + R), np.arange(int(cy) - R, int(cy) + R); wob = rng.uniform(-.12, .12); dx, dy = xs[None] - cx, (ys[:, None] - cy) / e; d2_ = (dx * (1 + wob * dy / r)) ** 2 + dy ** 2; b = np.sqrt(np.maximum(0, 1 - d2_ / r ** 2)) * r * .55; ix = np.ix_(ys % S, xs % S); h[ix] = np.maximum(h[ix], b)
for _ in range(16):
    x, L = rng.random() * S, int(rng.uniform(200, 520)); y0 = int(rng.random() * S); wd = rng.uniform(2.5, 5)
    for k in range(L): x += rng.normal(0, .35); xs = np.arange(int(x) - 8, int(x) + 9); b = np.sqrt(np.maximum(0, 1 - ((xs - x) / wd) ** 2)) * wd * .45 * min(1, k / 20, (L - k) / 20 + .2); h[(y0 + k) % S, xs % S] = np.maximum(h[(y0 + k) % S, xs % S], b)
cov = ss(.3, 1.2, h); a = nrm(blur(h, .7), .5); a[..., 2] = np.clip(h / 9, 0, 1); save(np.concatenate([a, cov[..., None]], 2), 'drops')
# ---- print of the shorts (own design): navy with height lines, three swells that run around the legs
hx = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)]) / 255; NAVY, DEEP, CORAL, SAND, TEAL, CREAM = map(hx, ('1b3450', '10202f', 'e2623c', 'e6bd7e', '2a8a8e', 'e9e2d2'))
S = 2048; vs, us = np.mgrid[:S, :S]; U = (us + .5) / S; V = (vs + .5) / S; side = U >= .5; a = ((U - .5 * side) - .012) / .476 * 76; r = (V - .03) / .94 * 58; X, Yc = a * 1.0, r * .69; aa = .035; m = lambda d: ss(aa, -aa, d); mix = lambda c, q, w: c * (1 - w[..., None]) + q * w[..., None]
XX = np.where(side, 76 - X, X)                 # different on both legs
f = Yc - (22.5 + 2.6 * np.sin(XX * .165 + .6) + 1.2 * np.sin(XX * .37 + 2.2) - .05 * XX); c = np.broadcast_to(NAVY, (S, S, 3)) * (1 + .05 * nz((S, S), 60)[..., None]); fld = nz((S, S), 90) * 1.0 + nz((S, S), 45) * .25 + Yc * .05; con = np.abs((fld * 5) % 1 - .5) / (np.hypot(*np.gradient(fld * 5)) + 1e-4); c = mix(c, NAVY * 1.55, ss(2.2, 1.0, con) * .55 * m(f + .6))
c = mix(c, CREAM, m(np.abs(f - .25) - .22)); c = mix(c, CORAL, m(np.abs(f - 2.5) - (1.55 + .5 * np.sin(XX * .21 + 1)))); c = mix(c, SAND, m(np.abs(f - 5.2) - .42)); c = mix(c, TEAL, m(np.abs(f - 8.2) - (1.5 + .4 * np.sin(XX * .17 + 3)))); c = mix(c, CREAM, m(np.abs(f - 10.6) - .16)); c = mix(c, DEEP, m(11.6 - f) * .7)
band = ss(3.55, 3.45, Yc); c = mix(c, DEEP, band * .9); st = lambda q, p: ss(.05, .025, np.abs(q)) * (np.sin(p * 2 * np.pi / .32) > -.35)
stitch = np.zeros((S, S)); 
for y0 in (.35, 3.25, 3.75, 38.4): stitch = np.maximum(stitch, st(Yc - y0, X))
for x0 in (24.2, 24.9): stitch = np.maximum(stitch, st(X - x0, Yc) * (Yc > 3.6))
pk = (X > 32) & (X < 44) & side; pd = np.maximum(np.abs(X - 38) - 5.6, np.abs(Yc - 12.5) - 6.0); stitch = np.maximum(stitch, st(pd, X + Yc) * side); c = mix(c, CREAM * .8, stitch * .75); seam = np.minimum(np.abs(X - 24), np.minimum(np.abs(X), np.abs(X - 48))); c = c * (1 - .28 * ss(.12, .0, seam)[..., None])
q = np.stack([(X - 12.5) / 1.9, (Yc - 33.6) / 1.9]); dd = np.hypot(*q); wv = np.abs(q[1] - .28 - .22 * np.sin(q[0] * 3.4)) - .10; bd = (~side); mm = lambda d: ss(.03, -.03, d) * bd; c = mix(c, CREAM, mm(np.abs(dd - .9) - .07)); c = mix(c, CREAM, mm(np.maximum(wv, dd - .85))); c = mix(c, CORAL, mm(np.hypot(q[0] - .05, q[1] + .25) - .24))      # badge near the hem
lace = ((np.abs(np.abs(X - 1.1 - .5 * np.sin(Yc * .9)) - .5) < .13) & (Yc > 1.6) & (Yc < 9.5)) | (np.abs(np.hypot(X - .9, (Yc - 1.8)) - .35) < .10); c = mix(c, CREAM, lace * .95); save(np.concatenate([c, (1 - .6 * stitch)[..., None]], 2), 'shorts_albedo')
n = load(O + 'shorts_nrm.png')[..., :3]; h = stitch * .5 - ss(.10, 0, seam) * .8 + lace * 1.2; dn = nrm(blur(h, .8), .55); n[..., :2] = np.clip(n[..., :2] + (dn[..., :2] - .5), 0, 1); save(n, 'shorts_normal')
shutil.copy(A + 'eyes/materials/bluegreen_eye.png', T + 'eye.png'); shutil.copy(A + 'teeth/teeth_base/teeth.png', T + 'teeth.png'); e = load(A + 'eyes/materials/bluegreen_eye.png'); print('eye', e.shape, 'alpha', e[..., 3].min(), e[..., 3].max()); print('done')
