# The guard of the Riders: the body of the surfer in a black wetsuit with vest, gloves, boots and a closed helmet. Same skeleton. Writes model/guard.glb: "guard" (near, about 12,000 triangles) and "guard_far" (about 2,000).
# Vertex colour: R = part (0 suit, .33 hard rubber, .67 helmet shell, 1 visor), G = shade in the folds, B = orange mark (sharp at 0.5)
import bpy, sys, os, numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); OUT = H + '/build'; G = os.path.dirname(H); import rigdef as R
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
D = np.load(OUT + '/low.npz'); co, tris, uv, W, nr = D['co'].astype(float), D['f'], D['uv'], D['W'], D['nr'].astype(float); J = dict(zip(D['jn'], D['jp'])); N = len(co)
st = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); wsum = lambda *p: W[:, [i for b, i in R.IDX.items() if b.startswith(p)]].sum(1)
arm = bpy.data.armatures.new('Rig'); ao = bpy.data.objects.new('Rig', arm); bpy.context.scene.collection.objects.link(ao); bpy.context.view_layer.objects.active = ao; bpy.ops.object.mode_set(mode='EDIT')
for b in R.BONES: e = arm.edit_bones.new(b); e.head = J[b]; e.tail = Vector(J[b]) + Vector((0, 0, .04)); e.roll = 0
bpy.ops.object.mode_set(mode='OBJECT')
edges = np.unique(np.sort(np.vstack([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]]), 1), axis=0); deg = np.bincount(edges.ravel(), minlength=N)[:, None] + 1e-9
def smooth(P, mask, n, k=.6):
    P = P.copy(); m = mask[:, None] * k
    for _ in range(n): a = np.zeros_like(P); np.add.at(a, edges[:, 0], P[edges[:, 1]]); np.add.at(a, edges[:, 1], P[edges[:, 0]]); P = P * (1 - m) + a / deg * m
    return P
def normals(P): n = np.zeros_like(P); f = np.cross(P[tris[:, 1]] - P[tris[:, 0]], P[tris[:, 2]] - P[tris[:, 0]]); [np.add.at(n, tris[:, i], f) for i in range(3)]; return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
z = co[:, 2]; hand = np.clip(wsum('hand', 'f0', 'f1', 'f2', 'f3', 'f4'), 0, 1); trunk = np.clip(wsum('pelvis', 'spA', 'spine', 'spC', 'chest', 'clav', 'neck'), 0, 1); foot = np.clip(wsum('foot', 'toe'), 0, 1)
# ---- suit: the skin gets softer (neoprene), then thicker
P = smooth(co, (1 - hand) * (1 - st(1.50, 1.54, z)), 14); n = normals(P); vest = trunk * st(1.035, 1.05, z) * st(1.455, 1.435, z) * st(.190, .172, np.abs(co[:, 0])); hipz = np.clip(wsum('pelvis', 'spA', 'hip', 'thigh'), 0, 1) * st(.74, .80, z) * st(1.10, 1.04, z); P = smooth(P, np.maximum(vest, hipz), 70); n = normals(P); fill = np.maximum(((co - P) * n).sum(1) + .004, 0) * np.maximum(vest, hipz); fill = smooth(np.repeat(fill[:, None], 3, 1), np.maximum(vest, hipz), 12)[:, 0] * 1.25; P = P + n * fill[:, None]; n = normals(P); plate = vest * st(.125, .118, np.abs(co[:, 0])) * st(1.20, 1.207, z) * st(1.372, 1.365, z) * (co[:, 1] < -.04)      # the vest and the hips are smooth, with the volume of the body
fa = [(co - J['fore' + s]) @ ((J['hand' + s] - J['fore' + s]) / np.linalg.norm(J['hand' + s] - J['fore' + s])) for s in 'LR']; ft = np.where(co[:, 0] > 0, *fa); fore = np.clip(wsum('fore', 'tw', 'hand', 'elb'), 0, 1); cuff = fore * st(.170, .178, ft) * (1 - hand * st(.262, .275, ft)); boot = np.clip(wsum('shin', 'foot', 'toe', 'knee'), 0, 1) * st(.268, .258, z); knee = np.clip(wsum('shin', 'knee', 'thigh'), 0, 1) * st(.42, .435, z) * st(.60, .585, z) * st(-.02, -.05, co[:, 1] - J['shinL'][1])
P = P + n * (.0028 + .017 * vest + .008 * plate + .0055 * cuff + .0075 * boot + .007 * knee - .0012 * hand)[:, None]
part = np.where(np.maximum.reduce([vest, cuff, boot, knee]) > .5, .33, 0); part = np.where((hand > .5) & (cuff < .5), .33, part); part = np.where(plate > .5, .67, part)
mark = st(.010, .003, np.abs(ft - .235)) * fore * (np.abs(co[:, 0]) > .3)      # a ring on each glove; the bottles on his back are orange too
keep = (z < 1.515) & ~((foot > .5) & (z < .085)); kf = keep[tris].all(1); used = np.unique(tris[kf]); idx = np.full(N, -1); idx[used] = np.arange(len(used))
ao_ = np.clip(1 - .55 * st(.7, 1, trunk) * st(1.05, 1.02, z) * st(.9, .95, z), .4, 1)
def mesh(name, P, F, UV, W_, col):
    me = bpy.data.meshes.new(name); me.from_pydata(np.asarray(P).tolist(), [], np.asarray(F).tolist()); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.uv_layers.new(name='UVMap').data.foreach_set('uv', np.asarray(UV, np.float32).ravel()); a = me.color_attributes.new('Color', 'BYTE_COLOR', 'CORNER'); c = np.concatenate([col, np.ones((len(col), 1))], 1)[np.asarray(F).ravel()]; a.data.foreach_set('color', c.astype(np.float32).ravel())
    for i in range(W_.shape[1]):
        k = np.nonzero(W_[:, i] > 1e-3)[0]
        if len(k):
            g = o.vertex_groups.new(name=R.BONES[i])
            for v in k: g.add([int(v)], float(W_[v, i]), 'REPLACE')
    return o
def decimate(o, tri):
    bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); have = len(o.data.polygons); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, tri / have); m.use_collapse_triangulate = True; bpy.ops.object.modifier_apply(modifier='d'); print(o.name, have, '->', len(o.data.polygons)); return o
suit = mesh('suit', P[used], idx[tris[kf]], uv[kf], W[used], np.stack([part, ao_, mark], 1)[used])
one = lambda b, k: (lambda w: (w.__setitem__((slice(None), R.IDX[b]), 1), w)[1])(np.zeros((k, len(R.BONES))))
kd = KDTree(N); [kd.insert(co[i], i) for i in range(N)]; kd.balance()
def grid(rows, cols, close=True):
    F, U = [], []
    for i in range(rows - 1):
        for k in range(cols if close else cols - 1): a, b, c, d = i * cols + k, i * cols + (k + 1) % cols, (i + 1) * cols + (k + 1) % cols, (i + 1) * cols + k; F += [[a, b, c], [a, c, d]]; u = lambda r, q: (.02 + .1 * q / cols, .02 + .1 * r / rows); U += [[u(i, k), u(i, k + 1), u(i + 1, k + 1)], [u(i, k), u(i + 1, k + 1), u(i + 1, k)]]
    return np.array(F), np.array(U)
objs = [suit]
# ---- boots: a loft of round slices from heel to toe, flat sole
for s in 'LR':
    sg = 1 if s == 'L' else -1; sel = (foot > .35) & (z < .13) & (np.sign(co[:, 0]) == sg); Q = co[sel]; a, t = J['foot' + s], J['toe' + s]; d = (t - a) * [1, 1, 0]; d /= np.linalg.norm(d); r = np.array([-d[1], d[0], 0]); u = (Q - a) @ d; w = (Q - a) @ r; lo, hi = u.min() - .010, u.max() + .010; rows, cols = 13, 18; V = []; C = []
    for i in range(rows):
        e = lo + (hi - lo) * (.5 - .5 * np.cos(np.pi * i / (rows - 1))); near = np.abs(u - np.clip(e, u.min() + .02, u.max() - .02)) < .022; w0, w1, top = w[near].min() - .006, w[near].max() + .006, max(Q[near, 2].max() + .006, .040); end = np.sqrt(max(1 - (2 * i / (rows - 1) - 1) ** 6, 0)); mid = (w0 + w1) / 2; hw = (w1 - w0) / 2 * (.25 + .75 * end); top = .03 + (top - .03) * (.35 + .65 * end)
        for k in range(cols):
            an = 2 * np.pi * k / cols; cx, cz = np.cos(an), np.sin(an); ex = np.sign(cx) * abs(cx) ** .75 * hw; ez = (np.sign(cz) * abs(cz) ** .8 * .5 + .5); V.append(a * [1, 1, 0] + d * e + r * (mid + ex * (1.05 if cz < 0 else 1)) + np.array([0, 0, -.012 + ez * (top + .012)])); C.append([.33, 1 - .4 * (cz < -.5), float(cz < -.35 and cz > -.8) * .0])
    F, U = grid(rows, cols); n0 = len(V); V += [np.mean(V[:cols], 0), np.mean(V[-cols:], 0)]; C += [[.33, 1, 0]] * 2; F = F.tolist() + [[n0, (k + 1) % cols, k] for k in range(cols)] + [[n0 + 1, (rows - 1) * cols + k, (rows - 1) * cols + (k + 1) % cols] for k in range(cols)]; U = U.tolist() + [[(.02, .02)] * 3] * (2 * cols); V = np.array(V); F = np.array(F)
    if np.dot(np.cross(V[F[40][1]] - V[F[40][0]], V[F[40][2]] - V[F[40][0]]), V[F[40][0]] - V.mean(0)) < 0: F = F[:, ::-1]
    WW = np.array([W[kd.find(Vector(p))[1]] for p in V]); objs.append(mesh('boot' + s, V, F, U, WW, np.array(C)))
# ---- helmet: closed shell, a wide visor that lies a little deeper, chin with two filters, a ridge over the top
c = np.array([0, -.040, 1.655]); rows, cols = 22, 36; V, C = [], []
for i in range(rows):
    el = np.pi / 2 - (np.pi / 2 + 1.02) * i / (rows - 1)
    for k in range(cols):
        az = 2 * np.pi * k / cols; front = np.cos(az); f3 = max(front, 0); x, y, zz = np.sin(az) * np.cos(el), -np.cos(az) * np.cos(el), np.sin(el); rx, ry, rz = .118, .142 + .010 * f3, .138 + (.018 * f3 if el < 0 else 0)
        p = np.array([x * rx, y * ry, zz * rz]); saz = np.arctan2(np.sin(az), np.cos(az)); vis = max(abs(saz) / 1.16, 1e-9) ** 4 + abs((el - .02 - .10 * (1 - abs(saz))) / .37) ** 4; k_ = 1 + 0 + .035 * f3 ** 3 * st(-.30, -.55, el) + .030 * st(.10, .03, abs(saz) if front > 0 else abs(abs(saz) - np.pi)) * st(.45, .75, el)
        p = p * k_; V.append(c + p); C.append([.67, 1 - .5 * float(st(-.75, -1.0, el)), float((st(.30, .22, abs(abs(saz) - .52)) * st(.62, .70, el)) * .0 + st(.055, .03, abs(abs(saz) - 1.75)) * st(-.35, -.25, el) * st(.55, .45, el))])
F, U = grid(rows, cols); V = np.array(V); C = np.array(C)
if np.dot(np.cross(V[F[600][1]] - V[F[600][0]], V[F[600][2]] - V[F[600][0]]), V[F[600][0]] - c) < 0: F = F[:, ::-1]
objs.append(mesh('helmet', V, F, U, one('head', len(V)), C))
def shell(az, el):
    f3 = max(np.cos(az), 0); p = np.array([np.sin(az) * np.cos(el) * .118, -np.cos(az) * np.cos(el) * (.142 + .010 * f3), np.sin(el) * (.138 + (.018 * f3 if el < 0 else 0))]); return c + p * (1 + .035 * f3 ** 3 * st(-.30, -.55, el))
def edge(q): cq, sq = np.cos(q), np.sin(q); return 1.14 * np.sign(cq) * abs(cq) ** .55, np.sign(sq) * abs(sq) ** .62 * (.34 if sq > 0 else .36) + .06      # outline of the visor: a wide rounded band
m_, rings = 40, 7; V, C = [], []
for i in range(rings):
    for k in range(m_): a_, e_ = edge(2 * np.pi * k / m_); t = i / (rings - 1); q = shell(a_ * t, .06 + (e_ - .06) * t); V.append(q + (q - c) / np.linalg.norm(q - c) * (.0065 if t < 1 else .001)); C.append([1., 1., 0.])
F, U = grid(rings, m_); V = np.array(V)
if np.dot(np.cross(V[F[200][1]] - V[F[200][0]], V[F[200][2]] - V[F[200][0]]), V[F[200][0]] - c) < 0: F = F[:, ::-1]
objs.append(mesh('visor', V, F, U, one('head', len(V)), np.array(C)))
V = []       # the rim round the visor
for k in range(m_):
    a_, e_ = edge(2 * np.pi * k / m_); q = shell(a_, e_); o_ = (q - c) / np.linalg.norm(q - c); a2, e2 = a_ * 1.07, .06 + (e_ - .06) * 1.17; q2 = shell(a2, e2); q3 = shell(a_ * .975, .06 + (e_ - .06) * .95); V += [q3 + o_ * .004, q3 + o_ * .0115, (q + q2) / 2 + o_ * .013, q2 - o_ * .003]
F = []
for k in range(m_):
    for r_ in range(3): a0, b0 = k * 4 + r_, ((k + 1) % m_) * 4 + r_; F += [[a0, b0, b0 + 1], [a0, b0 + 1, a0 + 1]]
V = np.array(V); F = np.array(F); f0 = F[2 * 1 + 1]
if np.dot(np.cross(V[F[3][1]] - V[F[3][0]], V[F[3][2]] - V[F[3][0]]), V[F[3][0]] - c) < 0: F = F[:, ::-1]
objs.append(mesh('rim', V, F, np.full((len(F), 3, 2), .02), one('head', len(V)), np.tile([.33, 1, 0.], (len(V), 1))))
def tube(p0, p1, r0, r1, n=14, part=.33, mark=0.0, bone='head'):
    ax = (p1 - p0) / np.linalg.norm(p1 - p0); u = np.cross(ax, [0, 0, 1.0] if abs(ax[2]) < .9 else [1.0, 0, 0]); u /= np.linalg.norm(u); v = np.cross(ax, u); V = [p + (u * np.cos(q) + v * np.sin(q)) * r for p, r in ((p0, r0), (p0 + (p1 - p0) * .75, r0), (p0 + (p1 - p0) * .9, r1), (p1, r1 * .82), (p1 - ax * .004, r1 * .55)) for q in np.arange(n) * 2 * np.pi / n]; F, U = grid(5, n); V = np.array(V + [p1 - ax * .004]); F = np.vstack([F, [[len(V) - 1, 4 * n + k, 4 * n + (k + 1) % n] for k in range(n)]]); U = np.vstack([U, np.full((n, 3, 2), .02)])
    if np.dot(np.cross(V[F[2][1]] - V[F[2][0]], V[F[2][2]] - V[F[2][0]]), V[F[2][0]] - (p0 + p1) / 2) < 0: F = F[:, ::-1]
    return mesh('tube', V, F, U, one(bone, len(V)), np.tile([part, 1, mark], (len(V), 1)).astype(float))
for m in (1, -1): objs.append(tube(np.array([m * .052, -.135, 1.572]), np.array([m * .078, -.196, 1.552]), .026, .024)); objs.append(tube(np.array([m * .105, -.030, 1.655]), np.array([m * .128, -.030, 1.655]), .036, .030, 16, .33))
# ---- collar between suit and helmet, belt, air bottle on the back of the vest
rows, cols = 5, 24; V = [np.array([np.cos(q) * r * .96, -.012 - .012 * h + np.sin(q) * r * 1.05, 1.455 + .030 * h]) for h, r in ((0, .088), (.4, .084), (1, .078), (2.2, .080), (3, .084)) for q in np.arange(cols) * 2 * np.pi / cols]; F, U = grid(rows, cols); V = np.array(V)
if np.dot(np.cross(V[F[50][1]] - V[F[50][0]], V[F[50][2]] - V[F[50][0]]), V[F[50][0]] - V.mean(0)) < 0: F = F[:, ::-1]
objs.append(mesh('collar', V, F, U, one('neck', len(V)), np.tile([.33, .8, 0.], (len(V), 1))))
yb = P[(vest > .9) & (np.abs(co[:, 0]) < .08) & (np.abs(z - 1.25) < .06), 1].max()
for m in (1, -1): objs.append(tube(np.array([m * .052, yb + .022, 1.135]), np.array([m * .052, yb + .022, 1.395]), .036, .028, 14, .67, 1.0, 'chest'))
decimate(suit, 7900); near = objs
def join(l, name):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in l]; bpy.context.view_layer.objects.active = l[0]; bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; o.name = name; o.data.name = name; return o
g = join(near, 'guard'); f = g.copy(); f.data = g.data.copy(); f.name = 'guard_far'; f.data.name = 'guard_far'; bpy.context.scene.collection.objects.link(f); decimate(f, 1450)
for o in (g, f): o.parent = ao; o.modifiers.new('a', 'ARMATURE').object = ao; o.data.materials.clear(); o.data.materials.append(bpy.data.materials.new('guard')); bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.object.vertex_group_limit_total(limit=4); print(o.name, len(o.data.polygons), 'triangles')
for o in (g, f): print('fixed', o.data.validate(verbose=False))
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT + '/guard_tmp.glb', export_format='GLB', use_selection=True, export_tangents=True, export_materials='PLACEHOLDER', export_skins=True, export_animations=False, export_yup=True, export_vertex_color='ACTIVE', export_all_influences=False); os.replace(OUT + '/guard_tmp.glb', G + '/model/guard.glb'); print('GUARD OK')
