"""SKY: turns CC0 sky photographs (Poly Haven) into two textures for world/sky.gdshader.
 tex/sky_clear.hdr   1024 x 512 half float: cloudless sky with the glow of the sun but without its disc. Row 0 = zenith, last row = nadir
 tex/sky_clouds.png  8192 x 2048: clouds. rgb = sqrt(light / CMAX) premultiplied with alpha, a = how much of the clear sky they hide. Row 0 = 64 degrees high, last row = -1 degree
Column 0 = +z (land), growing toward +x ... see dir2u in the shader: u = atan2(x, -z) / 2pi + .5"""
import cv2, os, sys, numpy as np
os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
H = os.path.dirname(os.path.abspath(__file__)); D = H + '/dl'; O = H + '/../tex'; os.makedirs(O, exist_ok=True); os.makedirs(H + '/work', exist_ok=True)
SUN = np.array([-0.550738, 0.420564, -0.720967]); SEL = np.degrees(np.arcsin(SUN[1])); SU = np.arctan2(SUN[0], -SUN[2]) / (2 * np.pi) + .5
LUM = np.array([.2126, .7152, .0722], np.float32); ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); CMAX = 6.
def load(n):
    a = cv2.imread(n, -1)[..., ::-1].astype(np.float32); h, w, _ = a.shape; b = cv2.resize(a, (1024, 512), interpolation=cv2.INTER_AREA) @ LUM; i = np.unravel_index(cv2.GaussianBlur(b, (0, 0), 2).argmax(), b.shape)
    return np.roll(a, int(round(w * (SU - (i[1] + .5) / 1024))), 1), 90 - (i[0] + .5) / 512 * 180
def angles(w, el): # sun angle in degrees for a panorama with the rows el (degrees)
    u = (np.arange(w) + .5) / w; a = (u - .5) * 2 * np.pi; e = np.radians(el)[:, None]; return a, e
def sunang(w, el, sel):
    a, e = angles(w, el); s = np.radians(sel); sa = (SU - .5) * 2 * np.pi; return np.degrees(np.arccos(np.clip(np.sin(e) * np.sin(s) + np.cos(e) * np.cos(s) * np.cos(a - sa), -1, 1))).astype(np.float32)

def clear():
    a, sel = load(D + '/hdr1k/rustig_koppie_puresky.hdr'); b, sel2 = load(D + '/hdr1k/qwantani_puresky.hdr'); W, HH = 1024, 512; el = 90 - (np.arange(HH) + .5) / HH * 180
    out = np.zeros((HH, W, 3), np.float32)
    def fit(p, se):   # smooth model of the photograph: mean over the two sides of the sun, then low pass. No clouds, no stars of the lens
        src = np.interp(el, [-90, 0, SEL, 90], [-90, 0, se, 90]); q = cv2.remap(p, np.tile(np.arange(W, dtype=np.float32), (HH, 1)), np.repeat(((90 - src) / 180 * HH - .5)[:, None], W, 1).astype(np.float32), cv2.INTER_LINEAR)
        c = int(round(SU * W)); i = np.arange(W); m = q[:, (2 * c - i) % W]; q = np.minimum(q, m); ang = sunang(W, el, SEL); lim = 60 * np.exp(-ang / 2.2) + 9 * np.exp(-ang / 9) + 3.2; l = q @ LUM; q *= np.minimum(1, lim / np.maximum(l, 1e-6))[..., None]
        g = q.copy()
        for s, lo, hi in ((3, 3, 8), (10, 12, 25)):
            t = np.concatenate([q[:, -80:], q, q[:, :80]], 1); t = cv2.GaussianBlur(t, (0, 0), s * 1.6, sigmaY=s * .55)[:, 80:-80]; k = ss(lo, hi, ang)[..., None]; g = g * (1 - k) + t * k
        return g
    A, B = fit(a, sel), fit(b, sel2); mA, mB = [np.median((x[60:200] @ LUM)) for x in (A, B)]; print('median lum', mA, mB, 'sun el', sel, sel2)
    return A / mA, B / mB, el

def clouds():
    a, sel = load(D + '/sunflowers_puresky_8k.hdr'); h, w, _ = a.shape; el = 64 - (np.arange(2048) + .5) / 2048 * 65; r = (90 - el) / 180 * h - .5
    p = cv2.remap(a, np.tile(np.arange(w, dtype=np.float32), (2048, 1)), np.repeat(r[:, None], w, 1).astype(np.float32), cv2.INTER_LINEAR); del a; ang = sunang(w, el, sel); print('cloud photo sun', sel)
    med = np.median(p[::8, ::8] @ LUM); p /= med
    lum = p @ LUM; rb = p[..., 0] / np.maximum(p[..., 2], 1e-4)
    # colour of the clear sky in the photograph: the bluest pixels in a wide area
    s = 32; rs = cv2.resize(rb, (w // s, 2048 // s), interpolation=cv2.INTER_AREA); L = cv2.resize(lum, (w // s, 2048 // s), interpolation=cv2.INTER_AREA)
    pad = 40; q = np.concatenate([rs[:, -pad:], rs, rs[:, :pad]], 1); lo = cv2.erode(q, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (31, 9))); lo = cv2.GaussianBlur(lo, (0, 0), 5)[:, pad:-pad]
    np.savez(H + '/work/cl_stats.npz', rb=rs, lum=L, lo=lo, el=el[::s]); lo = cv2.resize(lo, (w, 2048), interpolation=cv2.INTER_LINEAR)
    return p, lum, rb, lo, el, ang

if __name__ == '__main__':
    A, B, el = clear(); np.savez(H + '/work/clear.npz', A=A, B=B, el=el)
    tm = lambda x: (np.clip(x / (1 + x) * 1.2, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)[..., ::-1]
    cv2.imwrite(H + '/work/clear.jpg', np.vstack([tm(A[:270] * .5), tm(B[:270] * .5)]))
    p, lum, rb, lo, el, ang = clouds(); np.save(H + '/work/cl_p.npy', p.astype(np.float16)); np.save(H + '/work/cl_lo.npy', lo.astype(np.float16))
    cv2.imwrite(H + '/work/cl.jpg', np.vstack([cv2.resize(tm(p * .5), (2048, 512), interpolation=cv2.INTER_AREA), np.repeat((np.clip(cv2.resize(np.clip((rb - lo) / np.maximum(1.0 - lo, .05), 0, 1), (2048, 512), interpolation=cv2.INTER_AREA), 0, 1) * 255).astype(np.uint8)[..., None], 3, 2)]))
    for e in (40, 30, 20, 12, 8, 5, 3, 1): i = np.argmin(abs(el - e)); print(e, 'rb percentiles', np.percentile(rb[i], (1, 10, 50, 90, 99)).round(2), 'lo', np.percentile(lo[i], (10, 50, 90)).round(2))
