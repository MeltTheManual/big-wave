"""LAND 2: from the eroded height field to what the game draws.
The land is only seen from the sea (250 m away or more), so all maps live in polar coordinates around the zone centre: texels match pixels.
  u = (angle + A0) / 2 A0, angle 0 = +z, + = toward +x.   v: r = Rs(u) * (Rm(u) / Rs(u)) ^ v,  Rs = just in front of the waterline, Rm = last ground that can be seen
The sun never moves and the land does not turn, so shadow, sky light and light through leaves are calculated here once, down to single trees.
Out: ../tex/land_albedo.png  rgb = sqrt(colour), a = 1 waterfall;  ../tex/land_light.png  r = sun, g = sky, b = light from the ground around, all sqrt;  ../land.glb;  work/trees.npz"""
import numpy as np, cv2, os, sys, time, struct, json; cv2.setNumThreads(2)
from numba import njit, prange
from land_shape import noise, ss, W, X0, Z0, DX, maps
H_ = os.path.dirname(os.path.abspath(__file__)); T = H_ + '/../tex'; os.makedirs(T, exist_ok=True)
Q = int(sys.argv[1]) if len(sys.argv) > 1 else 1; NU, NV = 8192 // Q, 4096 // Q; A0 = np.radians(100.); S = np.array([-.550738, .420564, -.720967], np.float32); t0 = time.time()
def log(*a): print('%4.0f s' % (time.time() - t0), *a, flush=True)
SW = lambda c: np.array(c, np.float32)

# ------------------------------------------------ ground
d = np.load(W + '/dem.npz'); dem = d['h'].astype(np.float32); dx = float(d['dx']); area = d['area'].astype(np.float32); nz, nx = dem.shape
m = maps(dx); inl, dry, plain, sea = [m[i].astype(np.float32) for i in (5, 7, 8, 9)]; del m, d
x = (X0 + (np.arange(nx) + .5) * dx).astype(np.float32)[None]; z = (Z0 + (np.arange(nz) + .5) * dx).astype(np.float32)[:, None]; head = np.broadcast_to(ss(-1250, -1750, x), dem.shape).astype(np.float32)
out = cv2.distanceTransform((sea > 0).astype(np.uint8), cv2.DIST_L2, 5) * dx; ins = cv2.distanceTransform((sea == 0).astype(np.uint8), cv2.DIST_L2, 5) * dx
beach = 4.2 * (1 - np.exp(-ins / 42)) * (1 - head * .9); dem = np.where(sea > 0, -np.minimum(out * .06 + head * out * .3, 9), np.maximum(dem * ss(8, 90, ins + 400 * head), 0) + beach).astype(np.float32); sand_w = ss(58, 34, ins + 14 * noise(dem.shape, 60 / dx, 301, 3)) * (1 - head) * (sea == 0) + (sea > 0)
def sweep(h, reach=1500):   # height of the shadow plane above each cell
    st = 1.4 * dx; L = np.hypot(S[0], S[2]); k = st * S[1] / L; sx, sz = S[0] / L * st / dx, S[2] / L * st / dx; o = np.full_like(h, -999.); M = lambda i: np.array([[1, 0, sx * i], [0, 1, sz * i]], np.float32); i = 1.
    H = h.copy(); 
    # doubling: after n rounds the maximum over 2^n steps is known
    o = h.copy(); n = 1
    while n * st < reach: o = np.maximum(o, cv2.warpAffine(o, M(n), h.shape[::-1], flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP, borderValue=-99) - k * n); n *= 2
    return cv2.warpAffine(o, M(1), h.shape[::-1], flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP, borderValue=-99) - k
@njit(parallel=True, cache=True)
def bigao(h, dx, na, rs):
    o = np.empty_like(h); nz, nx = h.shape
    for j in prange(nz):
        for i in range(nx):
            s = 0.
            for a in range(na):
                c = np.cos((a + .5) * 6.28318 / na); n = np.sin((a + .5) * 6.28318 / na); m = 0.
                for r in rs:
                    ii = int(i + c * r / dx); jj = int(j + n * r / dx)
                    if ii < 0 or jj < 0 or ii >= nx or jj >= nz: break
                    m = max(m, (h[jj, ii] - h[j, i]) / r)
                s += 1. / (1. + m * m)     # cos^2 of the horizon = open part of a sky with cosine weight
            o[j, i] = s / na
    return o
shp = cv2.GaussianBlur(sweep(cv2.GaussianBlur(dem, (0, 0), 1.0)), (0, 0), 1.6); aob = bigao(dem, dx, 12, np.array([12., 24, 45, 85, 160, 300, 550], np.float32)); log('shadow and sky of the big shape')
gz, gx = np.gradient(cv2.GaussianBlur(dem, (0, 0), 6 / dx), dx); slope = np.hypot(gx, gz).astype(np.float32); curv = cv2.Laplacian(cv2.GaussianBlur(dem, (0, 0), 10 / dx), cv2.CV_32F) * 1.0 / dx ** 2; wet = np.log1p(cv2.GaussianBlur(np.minimum(area, 4e4), (0, 0), 5 / dx) / 300.); area0 = area; sg = cv2.GaussianBlur(dem, (0, 0), 14 / dx); GZ, GX = [a.astype(np.float32) for a in np.gradient(sg, dx)]; del gz, gx, sg
n1 = noise(dem.shape, 260 / dx, 311, 4); n2 = noise(dem.shape, 60 / dx, 313, 3); n3 = noise(dem.shape, 18 / dx, 315, 2)
rock = ss(1.45, 2.3, slope + .45 * n1 + .35 * n2 - .10 * np.clip(wet, 0, 4) + .55 * head * (.3 + ss(90, 10, ins))) * (1 - sand_w); rock = np.maximum(rock, .8 * ss(.75, 1.3, slope + .4 * n2) * dry)
tree = np.clip(.50 + .55 * n1 + .5 * n2 + .22 * (wet - 1.6) + .55 * ss(220, 40, dem) - .5 * ss(350, 650, dem) - .5 * np.maximum(slope - 1.1, 0) + 3.0 * np.clip(curv, -.05, .1), 0, 1) * (1 - .72 * dry) * (1 - rock) * (1 - sand_w); tree = np.maximum(tree, .92 * plain * (1 - sand_w) * (1 - .5 * dry))
soil = ss(.62, 1.0, .5 * n1 + .55 * n2 + .25 * ss(-.02, -.07, curv) + .35 * dry) * (1 - tree) * (1 - rock) * (1 - sand_w); del curv, wet, out; log('ground kinds')

# memory is short on this PC: the big maps go to files and come back as views of these files
def park(n, a): f = f'{W}/park_{n}.npy'; np.save(f, np.ascontiguousarray(a)); return np.load(f, mmap_mode='r')
sand_w = sand_w.astype(np.float32); dem, shp, aob, slope, rock, tree, soil, sand_w, dry, head, n1, n2, n3, GX, GZ, area0, ins, inl = [park(k, v) for k, v in dict(dem=dem, shp=shp, aob=aob, slope=slope, rock=rock, tree=tree, soil=soil, sand_w=sand_w, dry=dry, head=head, n1=n1, n2=n2, n3=n3, GX=GX, GZ=GZ, area0=area0, ins=ins, inl=inl).items()]; del plain, sea

# ------------------------------------------------ polar frame
ua = ((np.arange(NU) + .5) / NU * 2 - 1) * A0; rr = np.arange(150, 5600, dx, dtype=np.float32); PX = np.sin(ua)[:, None] * rr; PZ = np.cos(ua)[:, None] * rr; I = ((PX - X0) / dx - .5).astype(np.float32); J = ((PZ - Z0) / dx - .5).astype(np.float32); inside = (PX > X0 + 60) & (PX < -X0 - 60) & (PZ < 2950) & (PZ > Z0 + 5)
hp = cv2.remap(dem, I[::4], J[::4], cv2.INTER_LINEAR, borderValue=-9); hp[~inside[::4]] = -9; land = hp > -1.4; has = land.any(1); a = np.where(has, rr[land.argmax(1)], 5000.)
Rs = np.minimum(a, 5000); k = 41 * 2 // Q | 1; Rs = -cv2.dilate((-Rs).reshape(-1, 1).astype(np.float32), np.ones((k, 1))).ravel(); Rs = cv2.GaussianBlur(Rs.reshape(-1, 1), (1, 0 or 2 * k + 1), k / 4).ravel() * .985
sl = np.where(hp > 0, (hp - 140) / rr, -9); run = np.maximum.accumulate(sl, 1); vis = (sl >= run - 1e-6) & (hp > 0); last = np.where(vis.any(1), rr[hp.shape[1] - 1 - vis[:, ::-1].argmax(1)], 0); last = np.maximum(last + 90, Rs * 1.25); last = cv2.GaussianBlur(cv2.dilate(last.reshape(-1, 1).astype(np.float32), np.ones((k * 3, 1))), (1, 2 * k + 1), k / 3).ravel(); Rm = np.minimum(last, 5500)
Rs = np.interp(np.arange(NU), np.arange(0, NU, 4) + 1.5, Rs).astype(np.float32); Rm = np.interp(np.arange(NU), np.arange(0, NU, 4) + 1.5, Rm).astype(np.float32); del PX, PZ, I, J, inside, hp, land, sl, run, vis; log('near', Rs.min(), Rs.max(), 'far', Rm.min(), Rm.max())
np.savez(W + '/frame.npz', Rs=Rs, Rm=Rm, A0=A0)

@njit(cache=True)
def hsh(a, b, c): return abs(np.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453) % 1.
@njit(parallel=True, cache=True)
def crowns(px, py, pz, kt, kr, ks, kd, kn, seed):
    """trees and bushes as balls in space that the ground cuts: round on every slope, never stretched. Height over the ground, number of the plant (0..1), place in the crown (1 = top)"""
    nv, nu = px.shape; o = np.zeros((nv, nu), np.float32); idn = np.zeros((nv, nu), np.float32); top = np.ones((nv, nu), np.float32); C = np.array([8.6, 5.4, 3.4, 2.1, 1.3]); Hm = np.array([6.6, 4.2, 2.5, 1.5, .9])
    for j in prange(nv):
        for i in range(nu):
            if ks[j, i] > .97: continue
            best = 0.; bi = .5; bt = 1.; t = kt[j, i]; open_ = (1. - ks[j, i]) * (1. - .8 * kn[j, i])
            for q in range(5):
                c = C[q]; gx = px[j, i] / c + q * 37.3; gy = py[j, i] / c + q * 5.1; gz = pz[j, i] / c + q * 11.7; a0 = np.floor(gx); e0 = np.floor(gy); b0 = np.floor(gz); w = t * 1.2 - .25 if q == 0 else (t * .9 if q < 3 else .78 - .15 * t); w *= open_ * (1. - .93 * kr[j, i])
                if q >= 2: w = max(w, .20 * kr[j, i] * open_) * (1. - .45 * kd[j, i])
                if w <= .01: continue
                for b in range(-1, 2):
                    for a in range(-1, 2):
                        for e in range(-1, 2):
                            A = a0 + a; B = e0 + e; D = b0 + b; s = seed + q * 3.3
                            if hsh(A + .3, B + s, D) > w: continue
                            r1 = hsh(A, B + s + 11.1, D); r2 = hsh(A, B + s + 23.7, D); r3 = hsh(A, B + s + 31.3, D); r4 = hsh(A, B + s + 47.9, D); ex = gx - (A + r1); ey = gy - (B + r2); ez = gz - (D + r3); rad = .50 + .34 * r4; lob = 1. + .13 * np.sin(ex * 7. + r1 * 40) + .13 * np.sin(ez * 7. + r2 * 40) + .10 * np.sin(ey * 8. + r3 * 40); dd = (ex * ex + ey * ey + ez * ez) / (rad * lob) ** 2
                            if dd < 1.:
                                f = np.sqrt(1. - dd); hh = Hm[q] * (.6 + .6 * r4) * (.30 + .70 * f)
                                if hh > best: best = hh; bi = (r2 * 7.13 + r4 * 3.7) % 1.; bt = f
            o[j, i] = best; idn[j, i] = bi; top[j, i] = bt
    return o, idn, top
@njit(parallel=True, cache=True)
def vn(x_, y_, z_, c, seed):   # value noise in space, -1..1
    o = np.empty_like(x_)
    for j in prange(x_.shape[0]):
        for i in range(x_.shape[1]):
            x = x_[j, i] / c + seed; y = y_[j, i] / c + seed * 2.3; z = z_[j, i] / c + seed * 1.7; a = np.floor(x); b = np.floor(y); d = np.floor(z); u = x - a; v = y - b; w = z - d; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v); w = w * w * (3 - 2 * w); r = 0.
            for q in range(8): p = q & 1; s = (q >> 1) & 1; t = q >> 2; r += hsh(a + p, b + s, d + t) * (u if p else 1 - u) * (v if s else 1 - v) * (w if t else 1 - w)
            o[j, i] = r * 2 - 1
    return o
@njit(parallel=True, cache=True)
def light(h, px, pz, Rs, Rm, A0, st, S, veg):
    """n = normal of the full shape, sun = open way to the sun over the near shape, ao = sky seen between the trees"""
    nv, nu = h.shape; N = np.empty((nv, nu, 3), np.float32); sun = np.empty((nv, nu), np.float32); ao = np.empty((nv, nu), np.float32); L = np.sqrt(S[0] ** 2 + S[2] ** 2); el = S[1] / L; lk = np.log(Rm / Rs)
    def at(x, z):
        a = (np.arctan2(x, z) + A0) / st; i = int(a)
        if i < 0 or i >= nu - 1: return -9.
        r = np.sqrt(x * x + z * z); b = np.log(r / Rs[i]) / lk[i] * nv - .5; j = int(b)
        if b < 0: return -9.
        if j >= nv - 1: return h[nv - 1, i]
        f = a - i; q = b - j; return (h[j, i] * (1 - f) + h[j, i + 1] * f) * (1 - q) + (h[j + 1, i] * (1 - f) + h[j + 1, i + 1] * f) * q
    for j in prange(nv):
        for i in range(nu):
            i0 = max(i - 1, 0); i1 = min(i + 1, nu - 1); j0 = max(j - 1, 0); j1 = min(j + 1, nv - 1)
            ax = px[j, i1] - px[j, i0]; az = pz[j, i1] - pz[j, i0]; ay = h[j, i1] - h[j, i0]; bx = px[j1, i] - px[j0, i]; bz = pz[j1, i] - pz[j0, i]; by = h[j1, i] - h[j0, i]
            n0 = by * az - bz * ay; n1 = bz * ax - bx * az; n2 = bx * ay - by * ax; q = np.sqrt(n0 * n0 + n1 * n1 + n2 * n2) + 1e-9
            if n1 < 0: q = -q
            N[j, i, 0] = n0 / q; N[j, i, 1] = n1 / q; N[j, i, 2] = n2 / q
            x = px[j, i]; z = pz[j, i]; y = h[j, i] + .12; t = .5; s = 1.
            while t < 46.:
                dd = y + t * el - at(x + S[0] / L * t, z + S[2] / L * t); s = min(s, .5 + dd / (.25 + t * .035))
                if s <= 0: s = 0.; break
                t *= 1.17; t += .12
            sun[j, i] = s; o = 0.
            for a in range(8):
                c = np.cos(a * .7854 + .3); n = np.sin(a * .7854 + .3); m = 0.; r = .8
                for k in range(5): m = max(m, (at(x + c * r, z + n * r) - y) / r); r *= 1.9
                o += 1. / (1. + m * m)
            ao[j, i] = o / 8
    return N, sun, ao
# ------------------------------------------------ colour
PH = {}
def photo(n, tile, u, w):   # high part of a photograph, mean = 1
    if n not in PH: PH[n] = photo_(n)
    return cv2.remap(PH[n], ((u / tile) % 1 * 1023).astype(np.float32), ((w / tile) % 1 * 1023).astype(np.float32), cv2.INTER_LINEAR), 0
def photo_(n):
    a = cv2.imread(f'{H_}/dl/tex/{n}_Diffuse.jpg')[..., ::-1].astype(np.float32) / 255; a = a ** 2.2; a = cv2.resize(a, (1024, 1024), interpolation=cv2.INTER_AREA); m = a.mean((0, 1)); b = cv2.resize(cv2.GaussianBlur(np.tile(cv2.resize(a, (128, 128), interpolation=cv2.INTER_AREA), (3, 3, 1)), (0, 0), 20)[128:256, 128:256], (1024, 1024)); return a / np.maximum(b, .01)
lit_big = park('lit', cv2.GaussianBlur(np.clip((dem + 2 - shp) / 9, 0, 1).astype(np.float32), (0, 0), 60 / dx)); fallmap = park('fall', cv2.GaussianBlur(((area0 > 5.5e4) & (slope > 1.02) & (dem > 45) & (dry < .3)).astype(np.float32), (0, 0), 1.1)); np.save(W + '/ground.npy', dem)
enc = lambda a: (np.sqrt(np.clip(a, 0, 1)) * 255 + .5).astype(np.uint8); ALB = np.empty((NV, NU, 4), np.uint8); LIT = np.empty((NV, NU, 4), np.uint8)
def strip(c0, c1, pad=256 // Q):
    q0, q1 = max(c0 - pad, 0), min(c1 + pad, NU); uu = ua[q0:q1]; rs, rm = Rs[q0:q1], Rm[q0:q1]; cut = slice(c0 - q0, c1 - q0)
    v = ((np.arange(NV) + .5) / NV).astype(np.float32)[:, None]; R = rs[None] * (rm / rs)[None] ** v; px = (np.sin(uu)[None] * R).astype(np.float32); pz = (np.cos(uu)[None] * R).astype(np.float32); del R
    pi, pj = ((px - X0) / dx - .5).astype(np.float32), ((pz - Z0) / dx - .5).astype(np.float32); smp = lambda f, it=cv2.INTER_LINEAR: cv2.remap(f, pi, pj, it, borderMode=cv2.BORDER_REPLICATE)
    g = smp(dem, cv2.INTER_CUBIC); edge = (px > X0 + 50) & (px < -X0 - 50) & (pz < 2960); g[~edge] = -9; kr, kt, ks, kd, kn = [smp(f) for f in (rock, tree, sand_w.astype(np.float32), dry, soil)]; sl_, n1_, n2_ = smp(slope), smp(n1), smp(n2)
    cr, cid, ctop = crowns(px, g, pz, kt, kr, ks, kd, kn, 5.)
    b1, b2, b3 = vn(px, g, pz, .85, 3.), vn(px, g, pz, 2.1, 9.), vn(px, g, pz, 7.5, 5.); ups = np.minimum(np.sqrt(1 + smp(slope) ** 2), 2.2)      # a bump along the normal is higher when it is measured straight up
    veg = np.minimum(cr / 1.5, 1); tot = g + ups * (cr + veg * (.55 * b1 + .42 * b2) + kr * (1 - veg) * (.55 * b2 + 1.5 * b3 + .25 * b1) + (1 - kr) * (1 - veg) * (1 - ks) * .16 * b1); fine = b1
    N, sun, ao = light(tot.astype(np.float32), px, pz, rs.astype(np.float64), rm.astype(np.float64), float(-uu[0]), float(uu[1] - uu[0]), S.astype(np.float64), veg)
    far = np.clip((g + cr + 1.5 - smp(shp)) / 9 + .25, 0, 1); sun *= far; ao *= smp(aob); ao *= np.clip(.72 + .42 * (N @ SW([-.52, .30, -.80])), .3, 1.15);      # the sky over the sea near the sun is the brighter half
    ndl = N @ S
    thr = np.clip(.30 - ndl, 0, .8) * .35 * veg * ctop                # light through leaves on the side away from the sun
    D = np.clip(ndl, 0, 1); D = D * (1 - veg * .25) + veg * .25 * np.clip((ndl + .35) / 1.35, 0, 1); lit = sun * (D + thr)
    bounce = smp(lit_big) * (1 - ao) * (.35 + .65 * np.clip(1 - N[..., 1], 0, 1))
    s_ = (px * .8 + pz * .6)
    al = np.zeros((NV, uu.size, 3), np.float32); r = cid[..., None]; mix = lambda a, b, t: a * (1 - t) + b * t
    wood = mix(SW([.024, .046, .011]), SW([.062, .094, .021]), r); wood = np.where((cid * 13.7 % 1 > .86)[..., None], wood * SW([1.55, 1.25, .8]), wood); wood = np.where((cid * 29.3 % 1 > .93)[..., None], wood * SW([.62, .8, 1.25]), wood)
    low = mix(SW([.036, .060, .013]), SW([.076, .092, .024]), np.clip(.5 + .45 * n2_[..., None] + .3 * b3[..., None], 0, 1)); al = mix(low, wood * (.55 + .6 * ctop[..., None]) * np.clip(1 + .42 * b1 + .30 * b2, .3, 2)[..., None], veg[..., None]); al *= (1 + .20 * n1_[..., None] * SW([1.0, .55, .2])) * (1 + .12 * b3[..., None])
    dg = mix(SW([.165, .128, .058]), SW([.240, .190, .092]), np.clip(.5 + .5 * n2_[..., None] + .25 * b3[..., None], 0, 1)); dg = mix(dg, wood * SW([1.25, 1.0, .9]), (veg * .9)[..., None]); al = mix(al, dg, kd[..., None] * .92)
    so = mix(SW([.150, .070, .034]), SW([.235, .125, .062]), np.clip(.5 + .6 * b3[..., None], 0, 1)); al = mix(al, so, (kn * (1 - veg))[..., None])
    P, _ = photo('cliff_side', 46., s_, -tot); P2, _ = photo('rock_face_03', 150., s_ + 17, -tot * 1.1); st = np.sin(tot * .21 + 1.7 * np.sin(tot * .053) + .6 * n2_) * .5 + .5; ro = mix(SW([.050, .043, .036]), SW([.118, .082, .056]), np.clip(st * .6 + .35 * n2_ + .15, 0, 1)[..., None]); ro = ro * np.clip(P, .3, 2.6) ** .9 * np.clip(P2, .4, 2.) ** .8
    streak = vn(s_, g * .06, s_ * 0, 6., 21.) + .6 * vn(s_, g * .06, s_ * 0, 2.3, 31.); ro *= (1 + .22 * streak[..., None]); moss = np.clip(.35 + .5 * n2_ - .4 * b3 + .5 * (N[..., 1] - .35), 0, 1) * .75; ro = mix(ro, SW([.050, .072, .018]), moss[..., None]); al = mix(al, ro, (kr * (1 - veg))[..., None]); del P, P2, ro, so, dg, wood, low
    yb = g; Sd, _ = photo('aerial_beach_01', 38., px, pz); san = SW([.47, .375, .262]) * (1 + .10 * n2_[..., None]) * np.clip(Sd, .6, 1.5) ** .8; wetb = ss(1.15, .45, yb + .12 * b3); san = san * (1 - .60 * wetb[..., None]) ; wrack = ss(.12, .03, abs(yb - 1.75 - .25 * n2_ - .15 * b3)) * np.clip(b2 + .3, 0, 1); san = mix(san, SW([.10, .07, .04]), (wrack * .5)[..., None]); al = mix(al, san, (ks * (1 - veg))[..., None])
    hd = smp(head) * ss(7, 1, g + 2 * b3); al = mix(al, SW([.030, .028, .026]) * (1 + .3 * b2[..., None]), (hd * .85)[..., None])
    al = np.clip(al, .004, .9)
    # waterfalls: strong flow over steep ground
    fall = np.clip(smp(fallmap) * 2.2, 0, 1) * ss(.0, .5, .6 + b1 * .6); al = mix(al, SW([.62, .68, .70]), fall[..., None] * .85); lit = lit * (1 - fall * .4) + fall * .4 * .7 * far; ao = mix(ao, np.maximum(ao, .5), fall)
    ALB[:, c0:c1] = np.dstack([enc(al[..., 2]), enc(al[..., 1]), enc(al[..., 0]), (255 - fall * 255).astype(np.uint8)])[:, cut]; LIT[:, c0:c1] = np.dstack([enc(bounce), enc(ao), enc(lit * .8), (255 * np.clip(ks, 0, 1) * (1 - veg)).astype(np.uint8)])[:, cut]
# each finished strip is kept in work/strip_*.npz: after a stop the bake goes on from there. `--new` starts again (needed after a change of the land or of the colours)
for c0 in range(0, NU, NU // 32):
    f = f'{W}/strip_{Q}_{c0}.npz'; c1 = c0 + NU // 32
    if os.path.exists(f) and '--new' not in sys.argv: z_ = np.load(f); ALB[:, c0:c1] = z_['a']; LIT[:, c0:c1] = z_['l']; continue
    strip(c0, c1); np.savez(f, a=ALB[:, c0:c1], l=LIT[:, c0:c1]); log('part', c0)
cv2.imwrite(T + '/land_albedo.png', ALB[::-1], [cv2.IMWRITE_PNG_COMPRESSION, 3]); cv2.imwrite(T + '/land_light.png', LIT[::-1], [cv2.IMWRITE_PNG_COMPRESSION, 3])
A_ = (ALB[::2, ::4, :3] / 255.) ** 2; L_ = (LIT[::2, ::4, :3] / 255.) ** 2; f_ = A_ * (L_[..., 2:] / .8 * np.array([1.9, 2.5, 3.]) + L_[..., 1:2] * np.array([1., .65, .45])); cv2.imwrite(W + '/flat.jpg', (np.clip(f_ * 1.6, 0, 1)[::-1] ** (1 / 2.2) * 255).astype(np.uint8)); del ALB, LIT; log('textures')

# ------------------------------------------------ trees that stand up from the ground: near the beach, and on every outline
rng = np.random.default_rng(8); L = []
seen = np.zeros(dem.shape, np.uint8)      # ground that can be seen from the places where he rides
for vx, vy, vz in ((0, 3, 0), (-430, 3, 0), (430, 3, 0), (0, 60, 0), (0, 5, -160), (200, 8, 100), (-200, 8, -90), (-430, 40, 60), (430, 40, 60)):
    a = np.linspace(-A0, A0, 7000); r = np.arange(200, 5000, 3.); X = vx + np.sin(a)[:, None] * r; Z = vz + np.cos(a)[:, None] * r; ok = (X > X0 + 60) & (X < -X0 - 60) & (Z < 2950) & (Z > Z0 + 5); I, J = ((X - X0) / dx - .5).astype(np.float32), ((Z - Z0) / dx - .5).astype(np.float32); h = cv2.remap(dem, I, J, cv2.INTER_LINEAR, borderValue=-9); h[~ok] = -9
    s = np.where(h > .5, (h - vy) / r, -9); run = np.maximum.accumulate(s, 1); v = ok & (h > .5) & ((h + 5 - vy) / r >= run); seen[J[v].astype(int), I[v].astype(int)] = 1
seen = cv2.dilate(seen, np.ones((5, 5), np.uint8)); np.save(W + '/park_seen.npy', seen); log('seen ground', seen.mean())
def put(xs, zs, kind):
    i, j = (xs - X0) / dx - .5, (zs - Z0) / dx - .5; q = lambda f: cv2.remap(f.astype(np.float32), i.astype(np.float32).reshape(-1, 1), j.astype(np.float32).reshape(-1, 1), cv2.INTER_LINEAR).ravel(); h = q(dem); su = np.clip((h + 4 - q(shp)) / 9 + .25, 0, 1)
    L.append(np.stack([xs, h, zs, su, q(aob), q(tree), q(rock), q(dry), q(sand_w.astype(np.float32)), np.full_like(xs, kind), q(slope), q(ins)], 1).astype(np.float32))
def grid(c, x0, x1, z0, z1): X, Z = np.meshgrid(np.arange(x0, x1, c), np.arange(z0, z1, c)); X = X.ravel() + rng.uniform(0, c, X.size); Z = Z.ravel() + rng.uniform(0, c, Z.size); return X, Z, ((X - X0) / dx).astype(int), ((Z - Z0) / dx).astype(int)
X, Z, i, j = grid(5., -3000, 3000, 380, 1400); D_ = ins[j, i]; k = (D_ > 30) & (D_ < 640) & (seen[j, i] > 0) & (slope[j, i] < 1.35) & (rng.uniform(0, 1, X.size) < tree[j, i] * ss(640, 200, D_) * .75); put(X[k], Z[k], 0)      # forest at the foot
X, Z, i, j = grid(4.2, -3300, 3300, -250, 2700); D_ = ins[j, i]; dist = np.hypot(X, Z); k = (D_ > 40) & (seen[j, i] > 0) & (rng.uniform(0, 1, X.size) < (.10 + .9 * tree[j, i]) * (1 - .8 * rock[j, i]) * (1 - .55 * dry[j, i]) * .62 * ss(3000, 900, dist)); put(X[k], Z[k], 3)      # bushes and small trees on all slopes
X, Z, i, j = grid(4., -2600, 2600, 380, 700); D_ = ins[j, i]; k = (D_ > 20) & (D_ < 62) & (head[j, i] < .3) & (rng.uniform(0, 1, X.size) < .035 + .11 * (noise(dem.shape, 160 / dx, 331, 2)[j, i] > .1)); put(X[k], Z[k], 1)      # palms
X, Z, i, j = grid(1.9, -2300, 2300, 380, 700); D_ = ins[j, i] + 7 * n3[j, i]; k = (D_ > 27) & (D_ < 52) & (head[j, i] < .3) & (rng.uniform(0, 1, X.size) < .5 * ss(26, 40, D_)); put(X[k], Z[k], 4)      # low green hedge behind the sand
for vx, vz in ((0, 0), (-430, 0), (430, 0), (0, -160), (200, 100), (-200, -90)):   # outline: the last seen ground before the view jumps far behind it
    a = np.linspace(-A0, A0, 5200); r = np.arange(200, 5200, 3.); X = vx + np.sin(a)[:, None] * r; Z = vz + np.cos(a)[:, None] * r; ok = (X > X0 + 60) & (X < -X0 - 60) & (Z < 2950) & (Z > Z0 + 5); h = cv2.remap(dem, ((X - X0) / dx - .5).astype(np.float32), ((Z - Z0) / dx - .5).astype(np.float32), cv2.INTER_LINEAR, borderValue=-9); h[~ok] = -9
    s = np.where(h > 1, (h - 4) / r, -9); run = np.maximum.accumulate(s, 1); vis = s >= run; w = 14; nv_ = np.cumsum(vis, 1); hid = np.zeros_like(vis); hid[:, :-w] = (nv_[:, w:] - nv_[:, :-w]) == 0; e = vis & hid & (h > 1); p = np.argwhere(e); p = p[rng.uniform(0, 1, len(p)) < .5]; put(X[p[:, 0], p[:, 1]] + rng.uniform(-2, 2, len(p)), Z[p[:, 0], p[:, 1]] + rng.uniform(-2, 2, len(p)), 2)
tr = np.concatenate(L); np.save(W + '/trees.npy', tr); log('trees', [(k, int((tr[:, 9] == k).sum())) for k in range(5)])
