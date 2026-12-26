# Step 6: skin pictures 4K. Base: two CC0 skins of the MakeHuman community, graded to a sun tan; places (nose, shoulders, knees, soles ...) are found with the 3D position of each texel.
import numpy as np, os, sys
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom
Image.MAX_IMAGE_PIXELS = None; H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); from uvraster import *; O = H + '/build/'; T = os.path.dirname(H) + '/tex/'; os.makedirs(T, exist_ok=True); SK = H + '/x_assets/skins/'
F3 = lambda *v: np.array(v, np.float32); SZ = int(sys.argv[1]) if len(sys.argv) > 1 else 4096; D = np.load(O + 'low.npz'); co, f, uv, nr = D['co'], D['f'], D['uv'], D['nr']; J = dict(zip(D['jn'], D['jp'])); HS = SZ // 2
pos, mask2 = raster(uv, np.concatenate([co[f], nr[f]], 2), HS); mask = np.array(Image.fromarray(mask2).resize((SZ, SZ), 0)); pos = fill(pos, mask2); p, n = pos[..., :3], pos[..., 3:]
im = lambda q, s=SZ: np.asarray(Image.open(q).convert('RGB').resize((s, s), Image.LANCZOS), np.float32) / 255
up = lambda a: np.asarray(Image.fromarray(a.astype(np.float32)).resize((SZ, SZ), Image.BICUBIC)); ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); lum = lambda a: a @ np.array([.3, .59, .11], np.float32)
def ball(c, r, mirror=True):                       # soft ball around a place
    q = p.copy(); q[..., 0] = np.abs(q[..., 0]) if mirror else q[..., 0]; return np.exp(-((q - np.asarray(c)) ** 2).sum(-1) / r ** 2)
A = im(SK + 'toigo_light_skin_male_bronze/young_lightskinned_male_diffuse_Bronze.png'); B = im(SK + 'mindfront_aksel_skin/Aksel_Skin_diffuse.png')
A = fill(A, mask); low = np.stack([gaussian_filter(A[..., k], SZ / 170) for k in range(3)], -1); det = (A - low).astype(np.float16); del A; Bl = lum(B).astype(np.float32); del B; dB = np.clip(Bl - gaussian_filter(Bl, SZ / 400), -.05, .05)   # hair and pore detail of the second skin
nose = J['eyeL'] * [0, 1, 1] + [0, -.028, -.035]; head = ss(1.50, 1.54, p[..., 2])
g = lum(low)[..., None]; low = g + (low - g) * .92; low = low * F3(.86, .865, .90); low = low.astype(np.float32)                # less orange, darker: a real tan
# ---- colour by place
x, y, z = np.abs(p[..., 0]), p[..., 1], p[..., 2]; bigno = noise((HS, HS), HS / 26, 3, 3); fine = noise((HS, HS), HS / 220, 5, 3)
sun = ss(-.2, .9, n[..., 2]) * .8 + ss(1.30, 1.45, z) * .45 + ball(nose, .035, 0) * .15; under = ss(.1, .9, -n[..., 2]) * ss(.25, .4, z) + ball(J['upL'] + [-.03, .0, -.09], .07) * 1.2
red = ball(nose, .020, 0) * .28 + ball(J['eyeL'] + [.012, -.02, -.045], .028) * .35 + ball(J['foreL'] + [0, .04, 0], .045) * .5 + ball(J['shinL'] + [0, -.05, 0], .05) * .45 + ball(J['footL'], .05) * .15 + ss(.02, .0, z) * .5 + ball(J['f11L'], .04) * .35
for fgr in range(5): red += ball(J['f%d1L' % fgr], .010) * .35 + ball(J['tip%dL' % fgr], .008) * .3
sole = ss(.75, .95, -n[..., 2]) * ss(.04, .015, z); D3 = 1 + .013 * bigno + .012 * fine
c = low * up(D3)[..., None]; k = up(np.clip(sun, 0, 1.4))[..., None]; c = c * (1 - k * F3(.10, .17, .20)); k = up(np.clip(under, 0, 1.2))[..., None]; c = c * (1 + k * F3(.10, .12, .13)); k = up(np.clip(red, 0, 1))[..., None]; c = c * (1 + k * F3(.05, -.16, -.13)); k = up(np.clip(sole, 0, 1))[..., None]; c = c * (1 - k) + k * F3(.80, .60, .50) * (.55 + .5 * g)
# ---- tan lines: paler where the shorts sit. Small red and yellow clouds, as in real skin
SHW = np.load(O + 'shorts.npz'); wl = 1.004 + .040 * ss(-.05, .10, y); pale = ss(.004, -.006, z - wl + .0015 * fine) * ss(-.004, .010, z - float(SHW['hem']) - .040 + .003 * fine) * (x < .27); k = up(np.clip(pale, 0, 1))[..., None]; c = c * (1 + k * F3(.10, .20, .26))
m1 = noise((HS, HS), HS / 60, 71, 2); m2 = noise((HS, HS), HS / 130, 72, 2); c = c * (1 + up(m1)[..., None] * F3(.010, -.016, -.014) + up(m2)[..., None] * F3(.012, .010, -.012))
# ---- veins: forearm, upper arm, back of the hand, foot, calf
sg = np.sign(p[..., 0]); q = np.stack([x, y, z], -1); vein = np.zeros((HS, HS), np.float32)
def limb(a, b):
    a, b = np.array(J[a]), np.array(J[b]); d = b - a; L = np.linalg.norm(d); d /= L; w = q - a; t = w @ d; r = w - t[..., None] * d; f = F3(0, -1., 0); f -= d * (f @ d); f /= np.linalg.norm(f); o = np.cross(f, d); return t / L, np.arctan2(r @ o, r @ f), np.linalg.norm(r, axis=-1)
def vein_line(l, t0, t1, a0, a1, wob, seed, w=.0017, amp=1., rmax=.075):
    global vein
    t, a, r = l; rr = np.random.default_rng(seed); ph = rr.uniform(0, 6.28, 3); u = np.clip((t - t0) / (t1 - t0), 0, 1); s_ = sg * .22 * rr.uniform(-1, 1); aa = a0 + (a1 - a0) * u + wob * (np.sin(u * 7 + ph[0]) * .6 + np.sin(u * 15 + ph[1] + s_ * 4) * .3) + s_; d = np.abs((a - aa + np.pi) % (2 * np.pi) - np.pi) * r; vein = np.maximum(vein, amp * np.exp(-(d / w) ** 2) * ss(t0, t0 + .10, t) * ss(t1, t1 - .12, t) * (r < rmax))
def vein_seg(a, b, w, amp, side_n, seed):          # straight-ish vein between two points in space
    global vein
    a, b = np.array(a), np.array(b); d = b - a; L = np.linalg.norm(d); d /= L; n = np.cross(d, side_n); v = q - a; t = v @ d / L; rr = np.random.default_rng(seed); off = .0022 * np.sin(np.clip(t, 0, 1) * 9 + rr.uniform(0, 6) + sg * .8); vein = np.maximum(vein, amp * np.exp(-((v @ n - off) / w) ** 2) * ss(-.02, .12, t) * ss(1.02, .85, t) * (np.abs(v @ side_n) < .035))
F1 = limb('foreL', 'handL'); vein_line(F1, .10, .98, .5, 1.1, .35, 1); vein_line(F1, .02, .85, -.4, .2, .30, 2, .0015, .8); vein_line(F1, .25, 1.0, 2.0, 1.7, .30, 3); vein_line(F1, .3, .75, 1.1, 1.9, .2, 4, .0013, .7); U1 = limb('upL', 'foreL'); vein_line(U1, .35, 1.0, .1, -.15, .25, 5, .0018, .8, .07); C1 = limb('shinL', 'footL'); vein_line(C1, .25, .95, -1.6, -1.1, .3, 6, .0018, .7); vein_line(C1, .1, .6, 2.2, 1.9, .3, 7, .0018, .5)
bk = np.cross(np.array(J['f10L']) - J['f40L'], np.array(J['f20L']) - J['handL']); bk /= np.linalg.norm(bk); bk *= np.sign(bk[2]) if abs(bk[2]) > .2 else 1; dor = ss(.0, .5, np.stack([n[..., 0] * sg, n[..., 1], n[..., 2]], -1) @ bk); v0 = vein.copy(); vein[:] = 0
for i in (1, 2, 3): vein_seg(np.array(J['f%d0L' % i]) * .5 + np.array(J['f%d0L' % (i + 1)]) * .5, np.array(J['handL']) + (np.array(J['f%d0L' % i]) - J['handL']) * .12, .0014, 1., bk, 20 + i)
vein *= dor; vH = vein.copy(); vein[:] = 0; up_ = F3(0, 0, 1.); an = np.array(J['footL'])
for i, (a, b) in enumerate((((-.012, -.125, -.05), (.0, -.03, .01)), ((.006, -.130, -.05), (.006, -.05, .0)), ((.026, -.115, -.055), (.018, -.03, -.005)))): vein_seg(an + a, an + b, .0015, 1., up_, 30 + i)
vein *= ss(.2, .6, n[..., 2]) * (z < .10); vein = np.maximum(np.maximum(v0, vH), vein) * (z < 1.45); k = up(vein)[..., None]; c = c * (1 - k * F3(.095, .035, .02))
# ---- short sun-bleached hair on forearms, shins and calves
hd = np.random.default_rng(15); hair = np.zeros((SZ, SZ), np.float32)
for l, dens, axis, t0 in ((F1, 5200, 'u', .05), (C1, 9000, 'v', -.05)):
    ww = ss(t0, t0 + .15, l[0]) * ss(1.0, .85, l[0]) * (l[2] < .075) * mask2; ys, xs = np.nonzero(ww > hd.random(ww.shape) * 1.0); i = hd.integers(0, len(ys), dens); Y0, X0 = ys[i] * 2., xs[i] * 2.; ln = hd.uniform(14, 40, dens); an_ = hd.normal(0, .28, dens) + (np.where(X0 > SZ * .19, 0, np.pi) if axis == 'u' else np.pi / 2); cu = hd.normal(0, .5, dens); op = hd.uniform(.2, .75, dens)
    for k_ in range(44): tt = k_ / 43; aa = an_ + cu * tt; X0 += np.cos(aa) * ln / 44; Y0 += np.sin(aa) * ln / 44; xi, yi = X0.astype(int) % SZ, Y0.astype(int) % SZ; np.maximum.at(hair, (yi, xi), op * (1 - tt * .8))
hk = (hair * mask)[..., None]; c = c * (1 - hk * .55) + hk * .55 * F3(.62, .44, .26)
c += det * .95 + dB[..., None] * F3(.8, .9, .9) * .8
# ---- freckles on shoulders, upper back, nose and cheeks
r = np.random.default_rng(8); w = ss(1.28, 1.42, z) * ss(1.53, 1.47, z) * ss(-.35, .35, n[..., 2] + .35 * np.sign(n[..., 1])) * .9 + (ball(nose, .045, 0) + ball(J['eyeL'] + [.01, -.02, -.035], .03)) * 1.6 + ss(1.0, 1.3, z) * .08; w = np.clip(w, 0, 1.6) * mask2; fr = np.zeros((SZ, SZ), np.float32); ys, xs = np.nonzero(w > .03); pk = r.random(len(ys)) < w[ys, xs] * .0032 * (2048 / HS) ** 2 * .55
YY, XX = np.mgrid[-7:8, -7:8]
for a, b in zip(ys[pk] * 2 + r.integers(0, 2, pk.sum()), xs[pk] * 2 + r.integers(0, 2, pk.sum())):
    if 8 < a < SZ - 9 and 8 < b < SZ - 9: s = r.gamma(3, .55) + .8; e = r.uniform(.7, 1.4); fr[a - 7:a + 8, b - 7:b + 8] = np.maximum(fr[a - 7:a + 8, b - 7:b + 8], r.uniform(.25, .9) * np.exp(-(XX ** 2 * e + YY ** 2 / e) / s ** 2))
c = c * (1 - fr[..., None] * F3(.17, .27, .33))
# ---- hair skin, beard shadow, brows. The hair cards stand on this.
eL = J['eyeL']; cz = J['head'][2]; q = p - np.array([0, -.035 * .97, cz + .045]); AZ = np.radians([0, 22, 42, 60, 78, 92, 112, 130, 150, 180]); ZH = eL[2] + np.array([.060, .063, .066, .046, .004, .032, .010, -.036, -.055, -.060])   # the same hairline as build_hair.py
hz_ = z - np.interp(np.arctan2(x, -(y + .051)), AZ, ZH); hairM = ss(-.006, .012, hz_ + .0018 * fine) * head; ear = ball(J['eyeL'] * [0, 0, 1] + [.076, -.035, -.012], .034); hairM *= 1 - np.clip(ear * 1.6, 0, 1)
hm = up(hairM); nz = .5 + .5 * np.clip(noise((SZ, SZ), 3.0, 11, 1) * .5, -1, 1); c = c * (1 - hm[..., None] * .80) + hm[..., None] * .80 * (F3(.36, .25, .16) * (.75 + .5 * nz[..., None]))
beard = ss(cz - .035, cz - .06, z) * ss(cz - .15, cz - .10, z) * ss(.03, -.03, y + .02) * head * ss(.35, -.2, n[..., 2]) + ball([0, eL[1] - .045, cz - .035], .022, 0) * .7; beard *= 1 - ball([0, eL[1] - .035, cz - .060], .017, 0) * .9
dots = np.clip(noise((SZ, SZ), 2.4, 21, 1) - .8, 0, 1.2); bd = up(np.clip(beard, 0, 1)); c = c * (1 - bd[..., None] * (F3(.11, .10, .06) + dots[..., None] * .13))
del det, dB, low, g; k = up(ball(eL, .026) + ball([0, eL[1] - .02, eL[2] - .012], .020, 0) * .8).clip(0, 1)[..., None] * .55; tone = F3(.68, .50, .39); lm_ = (c @ F3(.3, .59, .11))[..., None]; c = c * (1 - k) + k * (lm_ / .55 * tone * .5 + c * F3(.80, 1.02, 1.08) * .5)      # lids and bridge of the nose: less red
c = c * (1 + up(ball(nose + [0, .008, .010], .024, 0))[..., None] * F3(.10, .13, .13))
c = np.clip(c, .02, 1).astype(np.float32); c = fill(c, mask); Image.fromarray((c * 255 + .5).astype(np.uint8)).save(T + 'skin_albedo.png'); del c
# ---- normal: sculpt + skin detail of the second skin (hands, feet, face wrinkles) + pores
N1 = im(O + 'bake_nrm.png') * 2 - 1; N2 = im(SK + 'mindfront_aksel_skin/Aksel_Skin_NRM.png') * 2 - 1; N2 = N2[..., :2].copy(); hx = [gaussian_filter(N2[..., k], SZ / 256) for k in (0, 1)]; loww = up(np.clip(ss(.12, .09, z) + (x > .42) * 1.0, 0, 1)) * .75 + .22   # muscles of the second skin only on hands and feet
d2 = np.stack([(N2[..., k] - hx[k]) * .85 + hx[k] * loww for k in (0, 1)], -1); hd_ = up(ss(1.42, 1.46, z)); d2 *= (1 - hd_ * .72)[..., None]; d2 *= 1 - up(ball(eL, .032) + ball([0, eL[1] - .03, cz - .03], .02, 0) * .5).clip(0, 1)[..., None] * .8
h = noise((SZ, SZ), 5.0, 31, 1); cell = np.abs(gaussian_filter(h, 1.0)); hh = gaussian_filter(np.minimum(cell, .5), .7) * .9; gy, gx = np.gradient(hh); d3 = np.stack([-gx, gy], -1) * .30
hv = gaussian_filter(up(vein), 1.2) * .00062; vy, vx = np.gradient(hv); d3 = d3 + np.stack([-vx, vy], -1) * 3300; hh2 = gaussian_filter(hair, .6) * .00006; vy, vx = np.gradient(hh2); d3 = d3 + np.stack([-vx, vy], -1) * 3300
xy = N1[..., :2] / np.maximum(N1[..., 2:3], .2) + d2 * 1.0 + d3; N = np.concatenate([xy, np.ones_like(xy[..., :1])], -1); N /= np.linalg.norm(N, axis=-1, keepdims=True); N = fill(N, mask); Image.fromarray(((N * .5 + .5) * 255 + .5).astype(np.uint8)).save(T + 'skin_normal.png')
# ---- R occlusion, G roughness, B gloss of the skin oil, at half size
ao = np.asarray(Image.open(O + 'bake_ao.png').convert('L').resize((HS, HS), Image.BICUBIC), np.float32) / 255; sp = np.asarray(Image.open(SK + 'mindfront_aksel_skin/Aksel_Skin_SPEC.png').convert('L').resize((HS, HS), Image.LANCZOS), np.float32) / 255; ds = np.clip((sp - gaussian_filter(sp, HS / 100)) * 2.5, -.12, .12)
oil = ball(nose, .03, 0) + ball([0, eL[1] - .01, cz + .085], .045, 0) * .7; lip = ball([0, eL[1] - .035, cz - .060], .015, 0); ro = .52 - .045 * oil - .09 * lip + .05 * sole + .035 * fine * .5 - ds; cav = np.clip(.5 + ds * 3, 0, 1)
orm = np.stack([ao, np.clip(ro, .2, .8), cav], -1); orm = fill(orm, mask2); Image.fromarray((orm * 255 + .5).clip(0, 255).astype(np.uint8)).save(T + 'skin_orm.png'); print('done', T, 'freckles', pk.sum())
np.savez_compressed(O + 'scalp.npz', hairM=hairM[::4, ::4])
