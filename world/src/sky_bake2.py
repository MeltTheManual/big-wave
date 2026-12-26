"""SKY step 2: uses work/clear.npz and work/cl_p.npy of sky_bake.py. Writes tex/sky_clear.hdr and tex/sky_clouds.png (see sky_bake.py)."""
import os; os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
import cv2, numpy as np
import cv2; cv2.setNumThreads(2)
from sky_bake import H, O, LUM, SEL, SU, ss, sunang, CMAX
SHIFT = -.045           # turn of the cloud photograph against its own sun: a gap in the clouds comes to the place of the game sun
def wrapblur(x, sx, sy, pad=600):
    t = np.concatenate([x[:, -pad:], x, x[:, :pad]], 1); return cv2.GaussianBlur(t, (0, 0), sx, sigmaY=sy)[:, pad:-pad]
z = np.load(H + '/work/clear.npz'); A, B, el = z['A'], z['B'], z['el']; W, HH = 1024, 512
# --- clear sky: deep blue of a sea climate, warm and bright low over the sea on the side of the sun
ang = sunang(W, el, SEL)[..., None]; a = (((np.arange(W) + .5) / W - SU + .5) % 1 - .5) * 2 * np.pi; side = np.repeat((np.cos(a) * .5 + .5)[None], HH, 0)[..., None]; e = np.maximum(el, 0)[:, None, None]
C = (A * .62 + B * .38); l = (C @ LUM)[..., None]; C = np.maximum(l + (C - l) * np.where(ang < 25, 1.0 + ang / 25 * .06, 1.06), 0)
C *= np.array([.90, 1.0, 1.06]); C *= .30 / np.median(C[90:200] @ LUM)
# side of the sun: the blue of the far side goes on, and the sun adds its own warm light (glow, band over the horizon). So the sky keeps colour up to the sun
far = np.where(ang[..., 0] > 75, 1., np.nan)[..., None]; base = np.nanmedian(C * far, 1); base = np.where(np.isnan(base), C[:, 10], base); base = cv2.GaussianBlur(base.astype(np.float32).reshape(HH, 1, 3), (1, 0 or 15), 3)[:, 0][:, None]; k = ss(95, 40, ang); C = C * (1 - k) + base * k
hz = np.exp(-e / 6.5); C *= 1 - (.22 + .28 * side ** 2) * hz; C *= 1 + (np.array([1.12, .90, .60]) - 1) * hz * side ** 1.6
C = C + np.array([1, .60, .22]) * .56 * side ** 3 * np.exp(-e / 7.5) + np.array([1, .80, .50]) * .17 * np.exp(-ang / 34) + np.array([1, .87, .62]) * .62 * np.exp(-ang / 11) + np.array([1, .93, .76]) * 3.0 * np.exp(-ang / 3.4)
i0 = np.argmin(abs(el - .5)); hor = cv2.GaussianBlur(np.concatenate([C[i0:i0 + 1]] * 3, 1), (0, 0), 20)[:, W:2 * W]
b = np.clip(-el, 0, 90)[:, None, None]; sea = np.array([.012, .060, .085]) + hor * .10; low = hor * (1 - ss(.6, 9, b)) + sea * ss(.6, 9, b); C = np.where(el[:, None, None] < .5, low, C).astype(np.float32)
cv2.imwrite(O + '/sky_clear.hdr', C[..., ::-1]); print('clear: zenith', C[5, 0], 'blue', C[200, 0], 'horizon land', C[i0, 10], 'horizon sun', C[i0, int(SU * W)], 'max', C.max())
# --- clouds, in bands of 256 rows (memory is short)
P = np.load(H + '/work/cl_p.npy', mmap_mode='r'); LO = np.load(H + '/work/cl_lo.npy', mmap_mode='r'); hh, w, _ = P.shape; ce = 64 - (np.arange(hh) + .5) / hh * 65; s = 16; B = 256; R_ = range(0, hh, B)
def band(y): p = np.nan_to_num(np.array(P[y:y + B], np.float32), posinf=50); lo = np.array(LO[y:y + B], np.float32); rb = p[..., 0] / np.maximum(p[..., 2], 1e-4); t = np.clip((rb - lo - .035) / np.maximum(1.0 - lo - .035, .05), 0, 1); return p, (t * t * (3 - 2 * t) * .6 + t * .4).astype(np.float32)
small = lambda a, k=s: cv2.resize(a, (a.shape[1] // k, a.shape[0] // k), interpolation=cv2.INTER_AREA)
q, m = [np.concatenate(a) for a in zip(*[(small(p), small(al)) for p, al in map(band, R_)])]; al_s = wrapblur(m.astype(np.float32), 5, 3, 60); m = (m < .10).astype(np.float32); ql = q @ LUM
for it in range(4):   # sky behind the clouds; again without all pixels that are darker than it (bluish shade of clouds)
    num = 0; den = 0
    for sg, k in ((4, 1), (16, .02), (60, .0004)): num = num + k * wrapblur(q * m[..., None], sg * 1.6, sg, 200); den = den + k * wrapblur(m, sg * 1.6, sg, 200)
    S_ = (num / np.maximum(den, 1e-9)[..., None]).astype(np.float32); m = m * (ql > .94 * (S_ @ LUM))
Q = int(SHIFT * w); u = (np.arange(w) + .5) / w; sidec = (np.cos(((u - SU + .5) % 1 - .5) * 2 * np.pi) * .5 + .5)[None, :, None].astype(np.float32); LL, AA = [], []
Lf = np.lib.format.open_memmap(H + '/work/park_L.npy', 'w+', np.float16, (hh, w, 4))
for y in R_:
    p, al = band(y); e = ce[y:y + B]; rows = (np.arange(y, y + B) + .5) / s - .5; S = cv2.remap(S_, np.tile(((np.arange(w) + .5) / s - .5).astype(np.float32), (B, 1)), np.repeat(rows[:, None], w, 1).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    psun = sunang(w, e, 43.07); gsun = np.roll(sunang(w, e, SEL), -Q, 1); lp = p @ LUM; ls = np.maximum(S @ LUM, .05); dark = ss(.10, .30, 1 - lp / ls) * ss(75, 45, psun); al = np.maximum(al, cv2.GaussianBlur(dark.astype(np.float32), (0, 0), 1.5))      # bluish dark bottoms are cloud too
    al = np.maximum(al, ss(8, 3.5, e)[:, None] * ss(110, 80, psun)).astype(np.float32); L = np.maximum(p - S * (1 - al[..., None]), 0); al = 1 - (1 - al) * np.clip(lp / ls, 0, 1); L *= (1 / (1 + 2.6 * np.exp(-psun / 16)))[..., None]; lum = L @ LUM
    veil = cv2.remap(al_s, np.tile(((np.arange(w) + .5) / s - .5).astype(np.float32), (B, 1)), np.repeat(rows[:, None], w, 1).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE); thin = np.clip(veil, .05, 1) ** (.45 * ss(85, 45, psun)); al = al * thin; L *= thin[..., None]; lum = lum * thin       # the veil around the sun of the photograph becomes thinner, so blue comes through
    # colour: neutral photograph -> warm where the sun hits, cool in shade; more contrast
    g = np.clip(lum / np.maximum(al, .02) / 1.45, 0, 4); g2 = np.where(g < 1, g ** 1.65, 1 + 1.1 * np.tanh((g - 1) / 1.1)); kk = .17 * ss(95, 50, gsun); g2 = kk + (1 - kk) * g2; w2 = ss(.45, 1.15, g)[..., None]; col = np.array([.80, .93, 1.14]) * (1 - w2) + np.array([1.10, 1.0, .875]) * w2
    L = (al * g2)[..., None] * col * (.97 - .36 * np.roll(sidec, -Q, 1) ** 2 + .55 * np.exp(-gsun / 15)[..., None]) * (1 + (np.array([1.20, .96, .62]) - 1) * np.exp(-gsun / 55)[..., None] * (.12 + .88 * w2))
    L, al, psun = [np.roll(a, Q, 1).astype(np.float32) for a in (L, al, psun)]
    k = ss(15, 8, psun).astype(np.float32); d = int(-.115 * w); L = L * (1 - k[..., None]) + np.roll(L, -d, 1) * k[..., None]; al = al * (1 - k) + np.roll(al, -d, 1) * k     # the sun of the photograph goes away: a piece of the same height from another place covers it
    Lf[y:y + B, :, :3] = L; Lf[y:y + B, :, 3] = al; LL.append(small(L @ LUM, 8)); AA.append(small(al, 8))
mean_ = np.maximum(wrapblur(np.concatenate(LL), 40, 4, 200) / np.maximum(wrapblur(np.concatenate(AA), 40, 4, 200), .02), .05).astype(np.float32); out = np.empty((hh, w, 4), np.uint8); prev = []; tm = lambda x: (np.clip(x * 1.3 / (1 + x * 1.3) * 1.25, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)[..., ::-1]; top = 0
for y in R_:    # far clouds sink into the haze of the new sky
    L = np.array(Lf[y:y + B, :, :3], np.float32); al = np.array(Lf[y:y + B, :, 3], np.float32); e = ce[y:y + B]; X = np.tile(((np.arange(w) + .5) / w * W - .5).astype(np.float32), (B, 1)); Cn = cv2.remap(C, X, np.repeat((((90 - e) / 180 * HH) - .5)[:, None], w, 1).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    mean = cv2.remap(mean_, X * 1.0, np.repeat(((np.arange(y, y + B) + .5) / 8 - .5)[:, None], w, 1).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE); hz = (.86 * np.exp(-np.maximum(e, 0) / 5.5))[:, None, None]; rel = np.clip((L @ LUM) / np.maximum(al, .02) / mean, .4, 1.9)[..., None]
    L = L * (1 - hz) + hz * Cn * (.50 + .55 * rel) * al[..., None]; f = ss(.5, 3.2, e)[:, None]; al = al * f; L = L * f[..., None]; top = max(top, np.percentile(L, 99.9)); o = np.dstack([np.sqrt(np.clip(L / CMAX, 0, 1)), np.clip(al, 0, 1)]); out[y:y + B] = (o[..., [2, 1, 0, 3]] * 255 + .5).astype(np.uint8); prev.append(small((Cn * (1 - al[..., None]) + L).astype(np.float32), 4))
cv2.imwrite(O + '/sky_clouds.png', out, [cv2.IMWRITE_PNG_COMPRESSION, 3]); cv2.imwrite(H + '/work/sky.jpg', tm(np.concatenate(prev))); print('L 99.9 %', top)
