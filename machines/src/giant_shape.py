"""GIANT, step 1: the shape as one smooth field (negative inside), metres, +Z = front, +X = left side, Y up. Used by giant_net.py (mesh), giant_eye.py (lids) and giant_paint.py.
Every part is a formula F; F divided by its slope is almost a distance, so parts can melt together softly (smin)."""
import numpy as np, math
from numba import njit, prange
from scipy.interpolate import PchipInterpolator as P
HALF = 30.; N = 2048; U = np.linspace(0, 1.06, N)
def tab(x, y): f = P(x, y, extrapolate=False); v = f(np.minimum(U, 1.)); s = (f(1.) - f(.985)) / .015; return np.where(U > 1, f(1.) + s * (U - 1), v)
LE = tab([0, .1, .15, .2, .28, .36, .45, .55, .65, .75, .85, .93, .98, 1], [6.0, 6.0, 6.1, 6.45, 6.75, 6.6, 6.0, 5.0, 3.65, 2.0, .15, -1.7, -3.1, -4.1])
TE = tab([0, .05, .1, .16, .24, .33, .43, .53, .63, .73, .83, .9, .96, 1], [-13.2, -13.1, -12.1, -10.3, -8.4, -6.9, -5.7, -4.85, -4.25, -3.95, -4.0, -4.15, -4.35, -4.4])
HT = tab([0, .06, .12, .2, .3, .4, .5, .6, .7, .8, .9, 1], [3.35, 3.2, 2.65, 1.85, 1.28, .95, .72, .55, .41, .30, .21, .13])
HB = tab([0, .06, .12, .2, .3, .4, .5, .6, .7, .8, .9, 1], [2.55, 2.5, 2.2, 1.5, 1.0, .72, .54, .42, .32, .24, .17, .11])
norm = lambda v: np.array(v, float) / np.linalg.norm(v)
# head fin (left one, the right one is the mirror image): root, axis, across (up), flat side normal
LR = np.array([4.62, -.25, 9.0]); LA = norm([.10, -.11, 1.]); LN = np.cross([.16, 1., 0], LA); LN = norm(LN); LB = np.cross(LA, LN); LLEN = 7.6
EYE = np.array([5.02, .50, 7.75]); EYE_R = .66; EYE_OUT = norm([1., .10, .20])   # centre of the eyeball, radius, direction it looks when at rest
@njit(cache=True, fastmath=True)
def t(T, u): k = min(max(u, 0.), 1.0599) / 1.06 * (N - 1); i = int(k); f = k - i; return T[i] * (1 - f) + T[min(i + 1, N - 1)] * f
@njit(cache=True, fastmath=True)
def smin(a, b, k): h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * h * k / 6.
@njit(cache=True, fastmath=True)
def F_wing(x, y, z):
    u = abs(x) / HALF; le = t(LE, u); te = t(TE, u); L = max(le - te, .5); c = (le - z) / L; T1 = t(HT, u); T0 = t(HB, u); T = T0 + (T1 - T0) * (.5 + .5 * math.tanh(y / (.35 * T1)))   # soft change, else the front edge gets a ridge
   
    if c < 0: s = 5.1 * c
    elif c > 1: s = -2.2 * (c - 1)
    else: s = 5.1 * c * (1 - c) ** 1.4
    if u > 1: s -= (u - 1) * 300
    return (y / T) ** 2 - s
@njit(cache=True, fastmath=True)
def F_head(x, y, z):
    k = min(max((z - 3.) / 8., 0.), 1.); hh = 2.75 - 1.25 * k; hb = 2.35 - .75 * k; q = abs(y + .1) / (hb + (hh - hb) * (.5 + .5 * math.tanh((y + .1) / .8))); ax = 4.95 - .25 * k; return (abs(x) / ax) ** 4 + q ** 2.6 + (abs(z - 5.9 + .012 * x * x) / 5.1) ** 4 - 1
@njit(cache=True, fastmath=True)
def F_lobe(x, y, z):
    dx, dy, dz = abs(x) - LR[0], y - LR[1], z - LR[2]; l = dx * LA[0] + dy * LA[1] + dz * LA[2]; w = dx * LB[0] + dy * LB[1] + dz * LB[2]; h = dx * LN[0] + dy * LN[1] + dz * LN[2]
    v = l / LLEN; W = (1.25 + .62 * math.sin(min(max(v, 0.), 1.) * 2.6)); e = max(0., (v - .45) / .55); H = .50 * (1 - min(max(v, 0.), 1.)) ** .8 + .13; w += .25 * max(v, 0.) ** 2 ; return (w / W) ** 2 + (h / H) ** 2 + (e * e * e if v > 0 else (v / .35) ** 2) - 1
@njit(cache=True, fastmath=True)
def F_mouth(x, y, z):
    q = abs(x) / 3.95; yc = -.62 + .035 * min(x * x, 20.); hh = .50 * math.exp(-1.6 * q ** 4) + .10; return (abs(x) / 3.95) ** 4 + ((y - yc) / hh) ** 2 + ((z - 11.2) / 3.6) ** 4 - 1
@njit(cache=True, fastmath=True)
def F_tail(x, y, z):
    k = min(max((-11. - z) / 27., 0.), 1.); r = .10 + .78 * (1 - k) ** 2.6; return ((x / r) ** 2 + ((y - .15) / (r * .9)) ** 2 - 1) + max(0., z + 9.) * .5 + max(0., -38. - z) * 9.
@njit(cache=True, fastmath=True)
def F_pelvic(x, y, z): ax = abs(x) - 1.35 - .25 * (-13.6 - z); return (ax / .95) ** 2 + ((y + .05) / .20) ** 2 + ((z + 13.7) / 1.9) ** 2 - 1
@njit(cache=True, fastmath=True)
def F_dorsal(x, y, z): h = (y - .3) / 1.9; zc = -12.4 - 1.1 * max(h, 0.); return (x / (.20 * (1.15 - .6 * min(max(h, 0.), 1.)))) ** 2 + ((z - zc) / (1.55 * (1.1 - .62 * min(max(h, 0.), 1.)))) ** 2 + max(h, 0.) ** 4 + max(-h - .3, 0.) ** 2 * 20. - 1
GILL = np.array([[5.35, 4.15, 1.75], [4.0, 4.35, 1.7], [2.7, 4.35, 1.65], [1.45, 4.15, 1.6], [.35, 3.75, 1.55]])   # z, outer x, inner x
@njit(cache=True, fastmath=True)
def gill(x, z):
    """distance (in the picture from below) to the nearest gill slit and the place along z behind it: returns (across, end) ; across > 0 = behind the slit"""
    best = 9.; sg = 0.; ax = abs(x)
    for i in range(5):
        m = (GILL[i, 1] + GILL[i, 2]) * .5; w = (GILL[i, 1] - GILL[i, 2]) * .5; q = (ax - m) / w; zc = GILL[i, 0] - .42 * q * q + .10 * q; e = max(abs(q) - 1, 0.) * w; d = zc - z; r = math.sqrt(d * d + e * e * 2.)
        if r < abs(best): best = r; sg = d
    return best, sg
@njit(cache=True, fastmath=True)
def nd(F, x, y, z, cap):
    f = F(x, y, z); e = .012; gx = F(x + e, y, z) - f; gy = F(x, y + e, z) - f; gz = F(x, y, z + e) - f; g = math.sqrt(gx * gx + gy * gy + gz * gz) / e; return max(-cap, min(cap, f / (g + .06)))
@njit(cache=True, fastmath=True)
def field(x, y, z, eye):
    """eye: 0 = closed bump (far mesh and outer skin), 1 = with the hollow for the eyeball"""
    d = nd(F_wing, x, y, z, 4.) - .055
    if z > -7 and abs(x) < 9:
        d = smin(d, nd(F_head, x, y, z, 4.) + .02 * max(0., 2. - z) ** 2, 1.9); m = math.sqrt((abs(x) - 4.62) ** 2 + (y - .42) ** 2 + (z - 7.72) ** 2) - 1.08; d = smin(d, m, 1.0)
        if z > 5: q = -nd(F_mouth, x, y, z, 4.); d = -smin(-d, -q, .45)
        if z > 2: d = smin(d, nd(F_lobe, x, y, z, 4.), 1.3)
    if z < -7 and abs(x) < 4: d = smin(d, nd(F_tail, x, y, z, 4.), 1.4); d = smin(d, nd(F_pelvic, x, y, z, 4.) - .02, .5); d = smin(d, nd(F_dorsal, x, y, z, 4.) - .02, .5)
    if y < .5 and abs(x) < 5.5 and -1.5 < z < 7:
        r, s = gill(x, z); d += .30 * math.exp(-(r / .115) ** 2) + .10 * math.exp(-((s + .28) / .20) ** 2) * (r < .6) * -.55   # slit and the swollen flap in front of it
    # wounds of a long life: a bite out of the back edge of the left wing, a tear in the right wing
    if x > 10 and z < 0: r = math.sqrt((x - 17.2) ** 2 + (z + 5.75) ** 2) - 1.75 - .10 * math.sin(math.atan2(x - 17.2, z + 5.75) * 9.); r = min(r, math.sqrt((x - 19.1) ** 2 + (z + 5.2) ** 2) - 1.15); d = -smin(-d, r, .30)
    if x < -20 and z < 0: a = (x + 23.6) * .97 + (z + 4.4) * .25; b = (z + 4.4) * .97 - (x + 23.6) * .25; d = -smin(-d, math.sqrt((a / .55) ** 2 + (b / 1.7) ** 2) * .55 - .55, .22)
    if eye == 1: s = x if x > 0 else -x; d = -smin(-d, math.sqrt((s - EYE[0]) ** 2 + (y - EYE[1]) ** 2 + (z - EYE[2]) ** 2) - .80, .05)
    return d
@njit(parallel=True, cache=True, fastmath=True)
def points(V, eye):
    n = len(V); D = np.empty(n, np.float64); G = np.empty((n, 3), np.float64); e = .02
    for i in prange(n):
        x, y, z = V[i, 0], V[i, 1], V[i, 2]; D[i] = field(x, y, z, eye); a = field(x + e, y, z, eye) - field(x - e, y, z, eye); b = field(x, y + e, z, eye) - field(x, y - e, z, eye); c = field(x, y, z + e, eye) - field(x, y, z - e, eye); g = math.sqrt(a * a + b * b + c * c) + 1e-12; G[i, 0] = a / g; G[i, 1] = b / g; G[i, 2] = c / g
    return D, G
