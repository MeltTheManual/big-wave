"""GIANT, step 6: paints the skin in 3D: tex/giant_albedo, _normal (size), _mask (half size: R shade in hollows, G roughness, B lines of light). run.py cmd python machines/src/giant_paint.py [size]"""
import numpy as np, math, os, sys, time; from numba import njit, prange; from PIL import Image
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); import giant_shape as S, rast, giant_eye as E; from noise3 import vn, fbm, cell, h3
SZ = int(sys.argv[1]) if len(sys.argv) > 1 else 4096; W = H + '/work/'; TEX = os.path.dirname(H) + '/tex/'; t0 = time.time(); d = np.load(W + 'giant_near.npz'); V, T, uv, N, lab = d['V'].astype(np.float64), d['T'], d['uv'].astype(np.float64), d['N'].astype(np.float64), d['lab']; bc = np.load(W + 'giant_parts.npz')['bc']; free = d['free']
R = np.random.default_rng(12); s = T[lab < 12][R.integers(0, (lab < 12).sum(), 420)][:, 0]; old = np.concatenate([V[s], R.uniform(.05, .22, (420, 1))], 1)[:150]      # rings where barnacles once sat
SP = np.array([[R.normal(0, 2.4), R.uniform(-10, -1.5), R.uniform(.12, .30) ** 1. * (1 + 1.6 * (R.random() < .25)), R.uniform(0, 9)] for _ in range(58)] + [[R.uniform(-15, 15), R.uniform(-6, 1), R.uniform(.07, .16), R.uniform(0, 9)] for _ in range(70)] + [[.2, 2.6, .42, 1], [-.5, 1.3, .30, 2], [.55, .3, .36, 3], [-.1, -.8, .5, 4]])
def poly(P): return np.array(P, float)
SCAR = []   # x0 z0 x1 z1 bend width side(1 top, -1 belly) depth
for i in range(8): x, z = -3.6 - .92 * i, 2.7 - 1.02 * i; l = 1.35 + .35 * math.sin(i * 1.1); SCAR.append((x - l * .72, z + l * .62, x + l * .72, z - l * .62, .16, .10 + .035 * math.sin(i * 2.), 1, 1.))    # screw of a ship across the right shoulder
SCAR += [(1.7, 9.3, 5.9, 6.2, .22, .075, 1, .8), (2.2, 8.7, 4.6, 6.6, .20, .05, 1, .6), (7.5, -1.5, 14.8, 1.2, -.7, .07, 1, .7), (8.2, -2.1, 13.6, -.2, -.6, .05, 1, .5), (-15., 1.5, -21.5, -1.2, .5, .06, 1, .6), (2.2, -2.5, 6.8, -7.2, .8, .09, -1, .8), (-9, 3.0, -15.5, 1.0, .5, .07, -1, .6), (-1., -5.5, .6, -10.4, .35, .06, 1, .5)]; SCAR = np.array(SCAR)
C0 = np.array([.075, .20, .36, .555, .77]); U1 = np.array([.985, .94, .87, .80, .68])
@njit(cache=True, fastmath=True, error_model='numpy')
def ss(a, b, x): t = min(max((x - a) / (b - a), 0.), 1.); return t * t * (3 - 2 * t)
@njit(fastmath=True, error_model='numpy')
def line_z(i, ax, belly):
    u = ax / 30; le = S.t(S.LE, u); te = S.t(S.TE, u); c = C0[i] + .028 * math.sin(u * 8. + i * 1.7); k = ss(.0, .21, u); c = (.36 + .045 * i) * (1 - k) + c * k; return le - c * (le - te)
@njit(fastmath=True, error_model='numpy')
def glow_wing(ax, z, belly):
    g = 0.; u = ax / 30; a0 = 5.2 if belly else .75
    if ax < a0 * .8: return 0.
    st = ss(a0 * .8, a0 * 1.5, ax)
    for i in range(5):
        e = 1 - ss(U1[i] - .10, U1[i], u)
        if e > 0: zz = line_z(i, ax, belly); sl = (line_z(i, ax + .1, belly) - zz) * 10.; d = abs(z - zz) / math.sqrt(1 + sl * sl); w = .085 * (1.15 - .55 * u); g = max(g, (math.exp(-(d / w) ** 2) + .24 * math.exp(-d / .26)) * e * st)
        for b in range(5):       # side arms, like a river seen from the sky
            xb = 7. + 3.6 * b + 1.1 * math.sin(i * 2.3 + b); L = 3.4 - .28 * b
            if i == 4 or xb > U1[i] * 30 - 4 or ax < xb - .1 or ax > xb + L: continue
            q = (ax - xb) / L; zb = line_z(i, xb, belly); s1 = (line_z(i, xb + .1, belly) - zb) * 10; zz = zb + s1 * (ax - xb) - (1.35 - .1 * b) * L * .42 * q ** 1.6; sl = s1 - (1.35 - .1 * b) * .42 * 1.6 * q ** .6; d = abs(z - zz) / math.sqrt(1 + sl * sl); g = max(g, (math.exp(-(d / (.06 * (1 - .4 * q))) ** 2) + .16 * math.exp(-d / .2)) * (1 - q * q) * .8)
        if i < 4:               # rows of small lights between the lines
            m = round(ax / .86); xd = m * .86
            if xd > 6. and xd < U1[i + 1] * 30 - 1.5: zd = .5 * (line_z(i, xd, belly) + line_z(i + 1, xd, belly)) + .22 * math.sin(xd * .9 + i); d = math.sqrt((ax - xd) ** 2 + (z - zd) ** 2); r = .085 * (.6 + .8 * h3(m, i, 0, 3)); g = max(g, (math.exp(-(d / r) ** 4) + .20 * math.exp(-d / .16)) * .75)
    return g
EO, EF, EU = E.O, E.FR, E.UP
@njit(fastmath=True, error_model='numpy')
def one(x, y, z, nx, ny, nz, lb, out, small):
    ax = abs(x); sx = 1. if x > 0 else -1.; u = ax / 30; le = S.t(S.LE, u); te = S.t(S.TE, u); c = min(max((le - z) / max(le - te, .3), 0.), 1.); f1 = fbm(x * .35, y * .35, z * .35, 1, 5); f2 = fbm(x * 1.6, y * 1.6, z * 1.6, 9, 4); f3 = fbm(x * 7, y * 7, z * 7, 20, 3)
    top = ss(-.45, .10, ny + .20 * f2 + .10 * f1); inlobe = 3 <= lb <= 6; h = 0.
    lx, ly, lz = ax - S.LR[0], y - S.LR[1], z - S.LR[2]; ll = lx * S.LA[0] + ly * S.LA[1] + lz * S.LA[2]; lw = lx * S.LB[0] + ly * S.LB[1] + lz * S.LB[2]
    il = ss(.7, 4.0, ll + .6 * f1) if inlobe else 0.
    if inlobe: top += (max(1. if (lb == 3 or lb == 5) else ss(.50, .95, abs(lw) / 1.7 + .25 * f1) , ss(5.2, 7.2, ll + f1)) - top) * il
    if lb == 8 or lb == 9: top = 1.
    # --- back: dark slate, faded and stained by age; pale shoulders
    m = ss(-.35, .55, f1); r, g, b = .098 + .068 * m, .140 + .082 * m, .182 + .096 * m; v = 1 + .16 * f2 + .12 * f3; r *= v; g *= v; b *= v
    alg = ss(.05, .5, fbm(x * .55 + 7, y * .5, z * .55, 40, 4)) * ss(16, 3, ax); r += .045 * alg; g += .055 * alg; b += .010 * alg
    p = (ax - 4.3) / 9.5; pc = 3.9 - 2.2 * p * p + .5 * f1; hw = 1.75 * max(1 - p, 0.) ** .6; q = (z - pc) / max(hw, .05); sh = 0.
    if 0 < p < 1.: sh = ss(1.10, .72, q + .25 * f2) * ss(-1.75, -.25, q + .5 * f2) * ss(0, .13, p) * ss(1., .72, p + .15 * f1)
    sh *= (.80 + .30 * f2); r += (.50 - r) * sh * .72; g += (.555 - g) * sh * .72; b += (.575 - b) * sh * .72
    ed = ss(.90, 1.0, c) * ss(.25, .5, u) + ss(.90, 1., u) * .8; r += .10 * ed; g += .115 * ed; b += .12 * ed
    # --- belly: pale, grey border, own pattern of spots
    br, bg, bb = .745 + .05 * f1 + .05 * f2, .765 + .045 * f1 + .05 * f2, .745 + .035 * f1 + .05 * f2; dk = max(ss(.62, .97, c + .16 * f1) * ss(.10, .32, u), .9 * ss(.10, .0, c + .04 * f2) * ss(.2, .3, u)); dk = max(dk, ss(.80, 1.02, u + .06 * f1) * .75); dk = min(1., dk * (1 + .25 * f2)); br += (.200 - br) * dk; bg += (.235 - bg) * dk; bb += (.262 - bb) * dk
    if lb == 2 or lb == 1:
        wx, wz = x + .35 * f2 + .12 * f3, z + .35 * fbm(x * 1.6 + 5, y, z * 1.6, 60, 3); sp = 0.
        for i in range(len(SP)):
            dx, dz = wx - SP[i, 0], wz - SP[i, 1]; rr = SP[i, 2]
            if abs(dx) < 2 * rr and abs(dz) < 2 * rr: a = SP[i, 3]; e1 = dx * math.cos(a) + dz * math.sin(a); e2 = (dz * math.cos(a) - dx * math.sin(a)) * 1.5; sp = max(sp, ss(1.15, .75, math.sqrt(e1 * e1 + e2 * e2) / rr))
        br += (.105 - br) * sp * .93; bg += (.125 - bg) * sp * .93; bb += (.145 - bb) * sp * .93
    stain = ss(.1, .7, fbm(x * .8, y * .8, z * .8 + 20, 70, 4)); br -= .10 * stain; bg -= .075 * stain; bb -= .095 * stain
    r, g, b = br + (r - br) * top, bg + (g - bg) * top, bb + (b - bb) * top; ro = .40 + .10 * f2 + .05 * f3 + .08 * alg * top
    if lb == 7: k = ss(10.9, 9.2, z); r, g, b = .42 + (.055 - .42) * k, .40 + (.050 - .40) * k, .41 + (.060 - .41) * k; ro = .30
    # --- relief: soft fin rays along the wings, folds at the root, lumps
    ray = c * (26 - 10 * u) + 1.1 * f1; h += .010 * (.25 + .75 * ss(-.35, .35, fbm(x * .5, y * .5, z * .9, 44, 3))) * math.sin(ray * 6.283) * ss(.16, .32, u) * ss(1.0, .8, c) * (1 - .4 * u) * (1 - il); h += .010 * math.sin((ax * 1.9 + 1.2 * f1 + .25 * z) * 6.283) * ss(3.5, 5.5, ax) * ss(10.5, 7., ax) * (.4 + .6 * ss(-.2, .4, f2)) * (z < 6.) ; h += .020 * f2 + .0055 * f3
    if inlobe: h += .012 * math.sin((lw * 2.6 + .5 * f1) * 6.283) * ss(1., 3., ll)
    w1, w2, _q = cell(x * 2.1 + .5 * f2, y * 2.1, z * 2.1, 80); h -= .0045 * ss(.22, .0, w2 - w1) * ss(-.4, .3, f1)      # old skin: net of fine folds
    # --- gill slits
    if ny < .3 and ax < 5.4 and -1.5 < z < 7: rr, _s = S.gill(x, z); k = math.exp(-(rr / .13) ** 2); r *= 1 - .93 * k; g *= 1 - .90 * k; b *= 1 - .88 * k; e = math.exp(-((_s + .30) / .10) ** 2) * (rr < .7); r += .05 * e; g += .05 * e; b += .05 * e; out[6] = .55 * math.exp(-(rr / .085) ** 2)
    # --- wounds
    sd = 1 if ny > -.15 else -1
    for i in range(len(SCAR)):
        q = SCAR[i]
        if q[6] * sd < 0 or inlobe: continue
        dx, dz = q[2] - q[0], q[3] - q[1]; L = math.sqrt(dx * dx + dz * dz); px, pz = x - q[0], z - q[1]; a = (px * dx + pz * dz) / L / L
        if a < -.1 or a > 1.1: continue
        t = min(max(a, 0.), 1.); D = (px * dz - pz * dx) / L - q[4] * 4 * t * (1 - t) + .05 * f2 + .02 * f3; D = math.sqrt(D * D + ((a - t) * L) ** 2) * (1 if D > 0 else -1); w = q[5] * (math.sin(math.pi * min(max(t, .03), .97)) ** .5) ; k = math.exp(-(D / w) ** 2); rim = math.exp(-((abs(D) - 1.9 * w) / (.8 * w)) ** 2); dp = q[7]
        h += dp * (-.055 * k + .030 * rim) * (w / .09); mk = min(1., (k + .45 * rim) * (.55 + .45 * dp)); r += (.50 - r) * mk * .75; g += (.47 - g) * mk * .75; b += (.47 - b) * mk * .75; ro += .06 * mk
    if inlobe and sx > 0: k = math.exp(-((ll - 3.1 + .15 * math.sin(lw * 2.)) / .085) ** 2); rim = math.exp(-((abs(ll - 3.1 + .15 * math.sin(lw * 2.)) - .19) / .08) ** 2); h += -.05 * k + .028 * rim; r += (.46 - r) * (k + rim) * .55; g += (.45 - g) * (k + rim) * .55; b += (.45 - b) * (k + rim) * .55     # mark of a rope
    # --- hundreds of small scratches
    for lay in range(2):
        cs = 1.7 if lay == 0 else .8; i, j = int(math.floor(x / cs)), int(math.floor(z / cs)); lv = int(ny > 0) + 2 * int(y > .6) + 7 * lay
        for a in range(i - 1, i + 2):
            for e in range(j - 1, j + 2):
                if h3(a, e, lv, 90) > .30: continue
                an = 1.2 * vn(a * .3, e * .3, 0., 95) * 3 + h3(a, e, lv, 91) * .8; L = cs * (.25 + .55 * h3(a, e, lv, 92)); px, pz = x - (a + h3(a, e, lv, 93)) * cs, z - (e + h3(a, e, lv, 94)) * cs; t = px * math.cos(an) + pz * math.sin(an); D = -px * math.sin(an) + pz * math.cos(an) + .06 * t * t / cs + .012 * f3
                if abs(t) < L: w = .013 * cs ** .5 * (1 - (t / L) ** 2) + .003; k = math.exp(-(D / w) ** 2) * (.4 + .5 * h3(a, e, lv, 96)); h -= .007 * k; r += (.40 - r) * k * .55; g += (.43 - g) * k * .55; b += (.44 - b) * k * .55
    # --- barnacles: dirt and swollen skin around them, pale rings of lost ones
    for i in range(len(bc)):
        rr = bc[i, 3]; dx, dy, dz = x - bc[i, 0], y - bc[i, 1], z - bc[i, 2]
        if abs(dx) < 2.2 * rr and abs(dy) < 2.2 * rr and abs(dz) < 2.2 * rr: q = math.sqrt(dx * dx + dy * dy + dz * dz) / rr * (1 + .15 * f3); k = ss(2.1, .95, q); r *= 1 - .45 * k; g *= 1 - .45 * k; b *= 1 - .48 * k; h += .020 * math.exp(-((q - 1.25) / .25) ** 2) * min(rr * 6, 1.); ro += .2 * k
    for i in range(len(old) if (ax - 5.4) ** 2 + (y - .5) ** 2 + (z - 7.8) ** 2 > 3.2 else 0):
        rr = old[i, 3]; dx, dy, dz = x - old[i, 0], y - old[i, 1], z - old[i, 2]
        if abs(dx) < 1.6 * rr and abs(dy) < 1.6 * rr and abs(dz) < 1.6 * rr: q = math.sqrt(dx * dx + dy * dy + dz * dz) / rr * (1 + .22 * f3 + .25 * f2); k = (math.exp(-((q - 1) / .16) ** 2) * .55 + .35 * ss(1., .7, q)) * ss(-.5, .3, f2); r += (.48 - r) * k * .5; g += (.50 - g) * k * .5; b += (.49 - b) * k * .5; h += .006 * math.exp(-((q - 1) / .16) ** 2) - .005 * ss(1., .7, q)
    # --- lines of light
    gl = out[6]; bel = ny < -.1
    if lb == 1 or lb == 2: gl = max(gl, glow_wing(ax, z, bel) * (1 if z < le - .02 else 0.))
    if ny > .1 and not inlobe and lb < 8: xs = .62 + .22 * math.sin(z * .33 + 1.) ; e = ss(8.6, 7.4, z) * ss(-15.5, -12.6, z); D = abs(ax - xs * (.55 + .45 * ss(-14, -4, z))); gl = max(gl, (math.exp(-(D / .075) ** 2) + .22 * math.exp(-D / .25)) * e)
    if lb == 8 or lb == 9: D = abs(y - .15); gl = max(gl, (math.exp(-(D / .055) ** 2) + .2 * math.exp(-D / .15)) * ss(-38.5, -30, z))
    qx, qy, qz = ax - S.EYE[0], y - S.EYE[1], z - S.EYE[2]; dd = math.sqrt(qx * qx + qy * qy + qz * qz)
    if dd < 3.2:
        o = (qx * EO[0] + qy * EO[1] + qz * EO[2]) / dd; f = (qx * EF[0] + qy * EF[1] + qz * EF[2]); up = (qx * EU[0] + qy * EU[1] + qz * EU[2]); th = math.acos(min(max(o, -1.), 1.)); ph = math.atan2(up, f); ne = ss(2.3, 1.45, dd); dirt = ss(1.15, .75, th) * ne; r *= 1 - .45 * dirt; g *= 1 - .42 * dirt; b *= 1 - .38 * dirt
        for i in range(3): t1 = 1.02 + .16 * i + .05 * math.sin(ph * 2 + i); e = ss(-3.2 + .3 * i, -2.5 + .3 * i, ph) * ss(.4 - .45 * i, -.3 - .45 * i, ph) * ne; D = abs(th - t1) * .95; gl = max(gl, (math.exp(-(D / (.017 - .003 * i)) ** 2) + .16 * math.exp(-D / .07)) * e * (1 - .2 * i))       # rays under and behind the eye
        n = round(ph / .21); D = math.hypot((ph - n * .21) * .84, th - .90); gl = max(gl, (math.exp(-(D / .022) ** 4) + .2 * math.exp(-D / .05)) * .8 * (ne if -2.9 < n * .21 < .35 else 0))
        h += .010 * math.sin(th * 34. + .8 * f2) * ss(1.25, .95, th) * ss(.62, .78, th) * .5 * ne + .002 * math.sin((ph * 13 + f2) * 1.) * ss(.6, .75, th) * ss(1.2, .9, th)
    if inlobe:
        for i in range(3): D = abs(lw + .22 * (ll / 7.6) ** 2 - (i - 1) * .52 * math.sin(min(max(ll / 7.6, 0.), 1.) * 2.6 + .25)); e = ss(.8, 1.8, ll) * ss(7.3 - .9 * abs(i - 1), 5.4 - .9 * abs(i - 1), ll); gl = max(gl, (math.exp(-(D / .060) ** 2) + .22 * math.exp(-D / .2)) * e * (1. if i == 1 else .75))
    k = min(gl, 1.); r += (.36 - r) * k * .30; g += (.52 - g) * k * .30; b += (.52 - b) * k * .30; h += .008 * k
    out[0] = h; out[1] = r; out[2] = g; out[3] = b; out[4] = ro; out[6] = min(gl, 1.)
@njit(parallel=True, fastmath=True, error_model='numpy')
def paint(P, mask, tid, lab, out, ao, full):
    n = P.shape[0]
    for y in prange(n):
        o = np.zeros(8)
        for x in range(n):
            if mask[y, x] == 0: continue
            lb = lab[tid[y, x]]
            if lb == 12: continue
            o[:] = 0; a, b, c, nx, ny, nz = P[y, x, 0], P[y, x, 1], P[y, x, 2], P[y, x, 3], P[y, x, 4], P[y, x, 5]; q = 1 / math.sqrt(nx * nx + ny * ny + nz * nz + 1e-12); nx *= q; ny *= q; nz *= q; one(a, b, c, nx, ny, nz, lb, o, 0)
            for k in range(7): out[y, x, k] = o[k]
            if full:
                s = 0.
                for r, w in ((.18, .30), (.5, .28), (1.3, .26), (3., .16)): s += w * min(max(1 - S.field(a + nx * r, b + ny * r, c + nz * r, 0) / r, 0.), 1.)
                ao[y, x] = 1 - s
def run(size, full):
    P = np.zeros((size, size, 6), np.float32); mask = np.zeros((size, size), np.uint8); tid = np.zeros((size, size), np.int32); rast.raster(uv, np.concatenate([V[T], N[T]], 2), size, P, mask, tid); out = np.zeros((size, size, 7), np.float32); ao = np.ones((size, size), np.float32); paint(P, mask, tid, lab, out, ao, full); return P, mask, tid, out, ao
def save(a, n): Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(TEX + n)
P, mask, tid, out, _ = run(SZ, False); del P; print('painted', SZ, '%.0f s' % (time.time() - t0), flush=True); ppm = rast.dots(uv, V, T)[tid].astype(np.float32); isb = (lab[tid] == 12) & (mask > 0)
# barnacle picture: chalk ribs round a dark mouth
fx, fy, fs = free; Y, X = np.mgrid[0:SZ, 0:SZ][:, isb]; a = ((X + .5) / SZ - fx) / fs / .96 - .52; b = ((1 - (Y + .5) / SZ) - fy) / fs / .96 - .52; r = np.hypot(a, b) / .48; th = np.arctan2(b, a); rib = .5 + .5 * np.cos(th * 14 + 2 * np.sin(r * 9)); nz = np.random.default_rng(1).random(len(r)); c = np.stack([.50 + .13 * rib, .48 + .13 * rib, .41 + .13 * rib], 1) * (.86 + .14 * nz[:, None]); c *= np.clip(.35 + 1.3 * (1 - r), .55, 1)[:, None]; dk = np.clip((.36 - r) / .08, 0, 1)[:, None]; c = c * (1 - dk) + np.array([.10, .10, .09]) * dk; out[isb, 1:4] = c; out[isb, 0] = .02 * rib * np.clip(r * 2, 0, 1); out[isb, 4] = .72; ppm[isb] = fs / .5
from scipy.ndimage import gaussian_filter
h = rast.fill(out[..., 0], mask > 0); cav = np.clip(1 + (h - gaussian_filter(h, 5 * SZ / 4096)) * 14, .72, 1.12); n = rast.normal(out[..., 0], mask, ppm, SZ); save(n * .5 + .5, 'giant_normal.png'); del n; col = rast.fill(out[..., 1:4] * cav[..., None], mask > 0); save(col, 'giant_albedo.png'); del col, h, cav, out; print('saved %.0f s' % (time.time() - t0), flush=True)
P, m2, tid, out, ao = run(SZ // 2, True); isb = (lab[tid] == 12) & (m2 > 0); out[isb, 4] = .72; save(rast.fill(np.stack([ao, out[..., 4], out[..., 6]], -1), m2 > 0), 'giant_mask.png'); print('all done %.0f s' % (time.time() - t0))
