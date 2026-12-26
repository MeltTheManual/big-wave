"""Quick look at the height field without Godot: python look.py out.jpg  (four views from the sea)"""
import numpy as np, cv2, os, sys
from numba import njit, prange
W = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'work'); d = np.load(W + '/dem.npz'); h = d['h']; dx = float(d['dx']); S = np.array([-.550738, .420564, -.720967])
def shadow(h):   # height of the shadow plane, swept along the light in the grid
    n = np.array(S); st = 1.5 * dx; k = st * n[1] / np.hypot(n[0], n[2]); sx, sz = n[0] / np.hypot(n[0], n[2]) * st / dx, n[2] / np.hypot(n[0], n[2]) * st / dx; H = h.copy(); M = np.array([[1, 0, sx], [0, 1, sz]], np.float32); o = np.full_like(h, -999.)
    for i in range(int(1100 / st * dx / dx)): 
        H = cv2.warpAffine(H, M, h.shape[::-1], flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP, borderValue=0) - k; o = np.maximum(o, H)
        if i > 1100 / st: break
    return o
@njit(parallel=True, cache=True)
def render(h, c, dx, cam, f, r, u, foc, W, H):
    o = np.zeros((H, W, 4), np.float32)
    for y in prange(H):
        for x in range(W):
            a = (x - W / 2) / foc; b = (H / 2 - y) / foc; v = f + a * r + b * u; v /= np.sqrt((v * v).sum()); t = 60.; hit = False
            while t < 6000:
                p = cam + v * t; i = (p[0] + 4096) / dx - .5; j = (p[2] + 1000) / dx - .5
                if p[1] < 0 or p[1] > 1300: break
                if i >= 0 and j >= 0 and i < h.shape[1] - 1 and j < h.shape[0] - 1:
                    ii = int(i); jj = int(j); fi = i - ii; fj = j - jj; g = (h[jj, ii] * (1 - fi) + h[jj, ii + 1] * fi) * (1 - fj) + (h[jj + 1, ii] * (1 - fi) + h[jj + 1, ii + 1] * fi) * fj
                    if p[1] < g and g > .01: hit = True; break
                    t += max(dx * .4, min((p[1] - g) * .35, 30.))
                else: t += 10
            if hit: o[y, x, 0:3] = c[jj, ii]; o[y, x, 3] = t
            elif v[1] < 0: o[y, x, 3] = -1
    return o
if __name__ == '__main__':
    gz, gx = np.gradient(h, dx); q = np.sqrt(1 + gx * gx + gz * gz); l = np.clip((-gx * S[0] + S[1] - gz * S[2]) / q, 0, 1); sh = np.clip((h - shadow(h)) / 6 + .5, 0, 1); ny = 1 / q
    al = np.where((ny < .42)[..., None], [.10, .085, .06], [.055, .085, .018]) if 1 else 0; dry = d['dry'][..., None]; al = al * (1 - dry) + dry * np.array([.16, .12, .06]); c = (al * (l * sh * 5.)[..., None] + al * np.array([.5, .7, 1.1]) * (.35 + .65 * ny[..., None])).astype(np.float32)
    R = []
    for cam, dr, fov in (((0, 3, 0), (-.64, .04, .77), 54), ((0, 3, 0), (.35, .1, .94), 60), ((0, 4, 0), (-.98, .06, .1), 62), ((0, 4, 0), (.98, .06, .1), 62)):
        f = np.array(dr, np.float64); f /= np.linalg.norm(f); r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r); u = np.cross(r, f); w, hh = 1280, 720
        o = render(h, c, dx, np.array(cam, np.float64), f, r, u, hh / 2 / np.tan(np.radians(fov / 2)), w, hh); t = o[..., 3:]; hz = np.exp(-np.maximum(t, 0) * np.array([1., 1.35, 2.]) * .9e-4); m = o[..., :3] * hz + np.array([.55, .7, .9]) * (1 - hz); m = np.where(t == 0, [.35, .55, .9], np.where(t < 0, [.05, .15, .22], m)); m = m * 1.1 / (1 + m) * 1.2; R.append((np.clip(m, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)[..., ::-1])
    cv2.imwrite(W + '/' + (sys.argv[1] if len(sys.argv) > 1 else 'look.jpg'), np.vstack([np.hstack(R[:2]), np.hstack(R[2:])]), [1, 90])
