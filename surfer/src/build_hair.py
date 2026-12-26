# Step 7: hair cards. Strands start on the scalp, follow a combed flow, fall with weight and stay outside the head. Each one becomes a narrow card. Also draws the strand picture (R tone, G depth, B thickness, A cover).
import bpy, sys, os, numpy as np
from mathutils.bvhtree import BVHTree
from mathutils import Vector
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); OUT = H + '/build'; TEX = os.path.dirname(H) + '/tex/'; os.makedirs(TEX, exist_ok=True); import look
D = np.load(OUT + '/low.npz'); co, tris = D['co'], D['f']; J = dict(zip(D['jn'], D['jp'])); T = BVHTree.FromPolygons(co.tolist(), tris.tolist()); rng = np.random.default_rng(5)
hd = co[(co[:, 2] > J['eyeL'][2] - .01)]; ymin, ymax = hd[:, 1].min(), hd[:, 1].max(); top = co[:, 2].max(); ez = J['eyeL'][2]; C = np.array([0, (ymin + ymax) / 2 + .005, ez + .012]); print('head y', ymin, ymax, 'x', np.abs(hd[:, 0]).max(), 'top', top, 'eye z', ez)
AZ = np.radians([0, 22, 42, 60, 78, 92, 112, 130, 150, 180]); ZH = ez + np.array([.060, .063, .066, .046, .004, .032, .010, -.036, -.055, -.060])
def line_z(az): return np.interp(np.abs(az), AZ, ZH)
lt = tris; a, b, c = (co[lt[:, i]] for i in range(3)); ar = np.linalg.norm(np.cross(b - a, c - a), axis=1); ctr = (a + b + c) / 3; ar = ar * (1 + 1.6 * np.clip((ctr[:, 2] - ez - .055) / .03, 0, 1)) * (ctr[:, 2] > ez - .09) * (np.abs(ctr[:, 0]) < .085); pr = ar / ar.sum()
def roots(n, lift=0.0):
    out = []
    while len(out) < n:
        i = rng.choice(len(lt), p=pr); u, v = rng.random(2)
        if u + v > 1: u, v = 1 - u, 1 - v
        p = a[i] * (1 - u - v) + b[i] * u + c[i] * v; az = np.arctan2(p[0], -(p[1] - C[1])); m = p[2] - line_z(az)
        if m > lift and not (abs(p[0]) > .071 and p[2] < ez + .032 and p[1] < C[1] + .045 and p[1] > C[1] - .012): out.append((p, m, az))
    return out
PART = .018                                     # the part is a little to his left
def surf(p):
    h = T.find_nearest(Vector(p)); q, n = np.array(h[0]), np.array(h[1]); d = p - q; s = d @ n; return q, n, (np.linalg.norm(d) if s > 0 else -np.linalg.norm(d))
def grow(p, L, off, seg, wild=0.0, ph=None):
    n = surf(p)[1]; side = np.clip((p[0] - PART) / .035, -1, 1); front = np.clip((C[1] - p[1]) / .08, -1, 1); side *= np.clip(.75 + .5 * front, .12, 1); up = np.clip((p[2] - ez - .04) / .07, 0, 1)
    flow = np.array([side * (.50 + .5 * (1 - up)), .95 + .25 * front, .06 * up]) + rng.normal(0, wild, 3); d = flow - n * (flow @ n) + n * (.13 * up + .16); d /= np.linalg.norm(d); st = L / seg; pts, nr = [p - n * .0015], [n]; q = p + n * .0008; ph = rng.uniform(0, 6.28) if ph is None else ph; w1 = 1 + .25 * np.sin(ph * 5)
    for k in range(seg):
        t = (k + 1) / seg; g = np.array([0, 0, -1.]); fl = np.array([side * .5 * up, .75 * (1 - t), 0]); wave = np.array([np.sin(ph + t * 6.0 * w1), np.cos(ph * 1.7 + t * 5.4 * w1), .3 * np.sin(ph * 2.3 + t * 7)]) * (.26 + wild * .4) * t; d = d * .55 + (fl * .22 + g * (.30 + .42 * t) + wave); d /= np.linalg.norm(d); q = q + d * st; s, n2, dist = surf(q); need = off * min(1, t * 1.7) + .0010
        if dist < need: q = s + n2 * need; d2 = q - pts[-1]; d = d2 / (np.linalg.norm(d2) + 1e-9)
        n = n2 if dist < .03 else n * .7 + n2 * .3; n = n / np.linalg.norm(n); pts.append(q.copy()); nr.append(n)
    return np.array(pts), np.array(nr)
V, F, UV, COL, NR = [], [], [], [], []
def card(pts, nr, w, tip, tile, tone, ao, twist):
    n0 = len(V); m = len(pts); fl = rng.random() < .5; v0 = rng.uniform(0, .05)
    for k in range(m):
        t = k / (m - 1); tg = pts[min(k + 1, m - 1)] - pts[max(k - 1, 0)]; tg /= np.linalg.norm(tg) + 1e-9; n = nr[k]; b = np.cross(tg, n); b /= np.linalg.norm(b) + 1e-9; n = np.cross(b, tg); an = twist * (.15 + t); b, n = b * np.cos(an) + n * np.sin(an), n * np.cos(an) - b * np.sin(an); wd = w * (.55 + .45 * min(1, t * 4)) * (1 - (1 - tip) * max(0, (t - .30) / .70) ** 1.3)      # a lock ends in a point
        for s in (-1, 1): V.append(pts[k] + b * s * wd * .5 - nr[k] * .0009); UV.append(((tile + .5 + (s if fl else -s) * .485) / 8, 1 - (.01 + .98 * (v0 + (1 - v0) * t)))); COL.append((t, ao, tone, 1)); NR.append(n * .8 + b * s * .6)
        if k: i = n0 + 2 * k; F.extend([(i - 2, i - 1, i + 1), (i - 2, i + 1, i)])
def length(p, m, az, lo, hi):                   # shorter at the ears and the neck, never two the same
    return max(.030, min(rng.uniform(lo, hi) * rng.choice([1, 1, 1, .78, 1.12]), .040 + (p[2] - (ez - .080)) * .82 + rng.uniform(-.012, .012))) * (.62 if (1.1 < abs(az) < 1.75 and m < .03) else 1)
GUIDE = []                                      # salt water glues the hair into locks: strands run to the end of the nearest guide
for p, m, az in roots(210, .001): GUIDE.append((p, grow(p, length(p, m, az, .070, .115), rng.uniform(.004, .012), 8)[0], rng.random()))
GP = np.array([g[0] for g in GUIDE])
def lock(pts, k):
    d = np.linalg.norm(GP - pts[0], axis=1); i = int(np.argmin(d)); g = GUIDE[i][1]; t = np.linspace(0, 1, len(pts)); tt = np.linspace(0, 1, len(g)); q = np.stack([np.interp(t, tt, g[:, c]) for c in range(3)], 1); w = (k * np.clip(t * 1.25, 0, 1) ** 1.2)[:, None] * np.exp(-(d[i] / .026) ** 2); return pts * (1 - w) + (q + (pts[0] - g[0]) * .30 * (1 - t[:, None])) * w, GUIDE[i][2]
def layer(n, off, L, w, tip, ao, seg, lift, tw, tiles, hold, wild=.0):
    for p, m, az in roots(n, lift):
        pts, nr = grow(p, length(p, m, az, *L), rng.uniform(*off), seg, wild); pts, lt = lock(pts, hold * rng.uniform(.6, 1.1)); card(pts, nr, rng.uniform(*w), rng.uniform(tip * .6, tip * 1.4), rng.integers(*tiles), np.clip(lt * .7 + rng.random() * .3, 0, 1), ao, rng.uniform(-tw, tw))
layer(460, (.0010, .0022), (.045, .070), (.011, .016), .6, .34, 5, .000, .12, (0, 2), .45)            # dark ground near the skin
layer(760, (.0018, .0046), (.060, .100), (.0046, .0078), .22, .70, 6, .001, .35, (2, 4), .95)          # wet locks, pointed
layer(1080, (.0030, .0078), (.065, .115), (.0026, .0048), .22, 1., 6, .001, .5, (4, 6), .90)           # thin locks with gaps
layer(620, (.0030, .0105), (.055, .125), (.0018, .0036), .45, 1., 6, .000, 1.2, (6, 8), .40, .12)      # loose hairs
for p, m, az in roots(900, .0):                 # wet strands that stick to the neck
    if abs(az) > 2.15 and m < .035 and rng.random() < .55: pts, nr = grow(p, rng.uniform(.070, .118), rng.uniform(.0008, .0020), 8, .05); card(pts, nr, rng.uniform(.0028, .0056), .22, rng.integers(2, 6), rng.random(), .8, rng.uniform(-.2, .2))
for p, m, az in roots(2600, .0):                # the hair line: short fine hairs, so that skin and hair do not meet in a hard edge
    if m < .012 and abs(az) < 2.6: pts, nr = grow(p, rng.uniform(.012, .034), rng.uniform(.0010, .0035), 4, .16); card(pts, nr, rng.uniform(.004, .008), .6, rng.integers(6, 8), rng.random(), .85, rng.uniform(-.5, .5))
V, F, UV, COL, NR = map(np.array, (V, F, UV, COL, NR)); NR = NR / np.linalg.norm(NR, axis=1, keepdims=True); print('hair', len(V), 'verts', len(F), 'tris', V.min(0), V.max(0)); np.savez_compressed(OUT + '/hair.npz', co=V, f=F, uv=UV, col=COL, nr=NR)
# ---- strand picture, 8 columns: 0-1 dense, 2-3 wet locks that run together, 4-5 half open, 6-7 loose hairs.
# A card is 4 to 12 mm wide and only 10 to 30 pixels on the screen, so the picture needs bundles of 0.5 to 1 mm with gaps and clear tone differences; single fine hairs lie on top.
W, Hh = 2048, 2048; acc = np.zeros((Hh, W), np.float32); tone = np.zeros((Hh, W), np.float32); dep = np.zeros((Hh, W), np.float32); cw = W // 8; t = np.linspace(0, 1, Hh * 2); YI = (t * (Hh - 1)).astype(int)
SPEC = ((24, 30, 6, (.05, .35)), (24, 30, 6, (.05, .35)), (15, 22, 2, (.55, .92)), (14, 22, 3, (.5, .9)), (9, 18, 3, (.3, .85)), (8, 18, 4, (.25, .85)), (3, 9, 4, (.0, .4)), (2, 9, 4, (.0, .35)))
for tile, (nb, nf, nc, pl) in enumerate(SPEC):
    clump = np.sort(rng.uniform(.18, .82, nc)); X0 = (np.arange(nb) + rng.uniform(.1, .9, nb)) / nb * .90 + .05
    for i in range(nb + nf):
        big = i < nb; x0 = X0[i] if big else rng.uniform(.04, .96); ci = int(np.argmin(np.abs(clump - x0) + rng.uniform(0, .15, nc))); pull = rng.uniform(*pl); end = rng.uniform(.72, 1.0) if rng.random() < .7 else rng.uniform(.40, .80); st = rng.uniform(0, .16) if big else rng.uniform(0, .30); wa = rng.uniform(.006, .030) * (2 if tile > 5 else 1)
        x = np.clip(x0 + (clump[ci] - x0) * pull * t ** 1.15 + wa * np.sin(t * rng.uniform(3, 12) + rng.uniform(0, 6.3)) * t ** .5, .03, .97); tn = np.clip((rng.beta(1.1, 1.2) if big else rng.beta(1.6, 1.0)), .04, 1) * (.86 + .14 * np.sin(t * rng.uniform(4, 16) + rng.uniform(0, 6))); wd = rng.uniform(3.2, 7.0) if big else rng.uniform(1.0, 2.2); wt = wd * np.clip((t - st) / .06, .15, 1) * (1 - .72 * np.clip((t - .25) / max(end - .25, .1), 0, 1)); fade = np.clip((end - t) / .05, 0, 1) * (t > st); X = tile * cw + x * cw; z = i / (nb + nf); fib = rng.uniform(.6, 1.0, 17)
        for dx in range(-8, 9):
            xi = np.floor(X).astype(int) + dx; r = np.abs(xi + .5 - X); al = np.clip(wt - r + .5, 0, 1) * fade; ok = (al > .05) & (xi >= tile * cw) & (xi < (tile + 1) * cw); a_, y_, x_ = al[ok], YI[ok], xi[ok]; acc[y_, x_] = np.maximum(acc[y_, x_], a_); m = a_ > .3; tone[y_[m], x_[m]] = tn[ok][m] * (1 - .45 * (r[ok][m] / np.maximum(wt[ok][m], .6)).clip(0, 1) ** 2) * fib[dx + 8]; dep[y_[m], x_[m]] = z
for _ in range(60):                             # tone and depth flow out, so that mipmaps stay clean
    e = acc < .3
    for A in (tone, dep): s = (np.roll(A, 1, 1) + np.roll(A, -1, 1) + np.roll(A, 1, 0) + np.roll(A, -1, 0)); k = ((np.roll(A, 1, 1) > 0).astype(np.float32) + (np.roll(A, -1, 1) > 0) + (np.roll(A, 1, 0) > 0) + (np.roll(A, -1, 0) > 0)); A[e] = np.where(k[e] > 0, s[e] / np.maximum(k[e], 1), A[e])
px = np.stack([tone, dep, np.ones_like(tone), acc], -1)[::-1]; im = bpy.data.images.new('hair', W, Hh, alpha=True, is_data=True); im.alpha_mode = 'CHANNEL_PACKED'; im.pixels.foreach_set(px.astype(np.float32).ravel()); im.filepath_raw = TEX + 'hair.png'; im.file_format = 'PNG'; im.save(); print('cover', [round(float(acc[:, i * cw:(i + 1) * cw].mean()), 2) for i in range(8)])
if '--look' in sys.argv:
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    def obj(name, co, f): me = bpy.data.meshes.new(name); me.from_pydata(co.tolist(), [], f.tolist()); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); return o
    b = obj('b', co, tris); mt = bpy.data.materials.new('s'); mt.use_nodes = True; mt.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.5, .29, .18, 1); b.data.materials.append(mt)
    h = obj('h', V, F); h.data.uv_layers.new().data.foreach_set('uv', UV[F].astype(np.float32).ravel()); mt = bpy.data.materials.new('h'); mt.use_nodes = True; nt = mt.node_tree; bs = nt.nodes['Principled BSDF']; ti = nt.nodes.new('ShaderNodeTexImage'); ti.image = im; rp = nt.nodes.new('ShaderNodeValToRGB'); rp.color_ramp.elements[0].color = (.13, .07, .025, 1); rp.color_ramp.elements[1].color = (.75, .55, .28, 1); nt.links.new(ti.outputs[0], rp.inputs[0]); nt.links.new(rp.outputs[0], bs.inputs['Base Color']); mth = nt.nodes.new('ShaderNodeMath'); mth.operation = 'GREATER_THAN'; mth.inputs[1].default_value = .4; nt.links.new(ti.outputs[1], mth.inputs[0]); nt.links.new(mth.outputs[0], bs.inputs['Alpha']); bs.inputs['Roughness'].default_value = .4; h.data.materials.append(mt); h.data.normals_split_custom_set_from_vertices(NR.tolist())
    look.setup((700, 760)); z = ez + .01
    for i, e in enumerate(((0, -.75, z), (.72, -.25, z + .05), (.2, .78, z + .12), (0, -.3, z + .8))): look.shot(OUT + '/k%d.png' % i, e, (0, C[1], z), 72)
