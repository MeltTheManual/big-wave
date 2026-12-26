# Step 8: puts everything together: skeleton, body (without the skin under the shorts), eyes, teeth, lashes, brows, shorts, hair. Writes model/surfer.glb and rig_data.gd
import bpy, bmesh, sys, os, numpy as np, json
from mathutils.bvhtree import BVHTree
from mathutils import Vector
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); OUT = H + '/build'; G = os.path.dirname(H); import rigdef as R, sculpt as S
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
D = np.load(OUT + '/low.npz'); SH = np.load(OUT + '/shorts.npz'); HR = np.load(OUT + '/hair.npz'); B0 = np.load(OUT + '/body.npz'); co, tris, uv, W, nr = D['co'], D['f'], D['uv'], D['W'], D['nr']; J = dict(zip(D['jn'], D['jp'])); T = BVHTree.FromPolygons(co.tolist(), tris.tolist()); rng = np.random.default_rng(3)
# ---- skeleton: every bone points up, so its rest turn is the identity and the driver can write world turns directly
arm = bpy.data.armatures.new('Rig'); ao = bpy.data.objects.new('Rig', arm); bpy.context.scene.collection.objects.link(ao); bpy.context.view_layer.objects.active = ao; bpy.ops.object.mode_set(mode='EDIT')
for b in R.BONES: e = arm.edit_bones.new(b); e.head = J[b]; e.tail = Vector(J[b]) + Vector((0, 0, .04)); e.roll = 0
bpy.ops.object.mode_set(mode='OBJECT')
def add(name, co, f, uv, W, col=None, normals=None):
    me = bpy.data.meshes.new(name); me.from_pydata(co.tolist(), [], f.tolist()); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.uv_layers.new(name='UVMap').data.foreach_set('uv', np.asarray(uv, np.float32).ravel())
    if col is not None: a = me.color_attributes.new('Color', 'BYTE_COLOR', 'CORNER'); c = np.concatenate([col, np.ones((len(col), max(4 - col.shape[1], 0)))], 1)[f.ravel()]; a.data.foreach_set('color_srgb', c.astype(np.float32).ravel())
    if normals is not None: me.normals_split_custom_set_from_vertices(normals.tolist())
    for i in range(W.shape[1]):
        k = np.nonzero(W[:, i] > 1e-4)[0]
        if len(k):
            g = o.vertex_groups.new(name=R.BONES[i])
            for v in k: g.add([int(v)], float(W[v, i]), 'REPLACE')
    o.parent = ao; o.modifiers.new('a', 'ARMATURE').object = ao; me.materials.append(bpy.data.materials.new(name)); print(name, len(co), 'verts', len(f), 'tris'); return o
def one(bone, n): w = np.zeros((n, len(R.BONES))); w[:, R.IDX[bone]] = 1; return w
# ---- thickness of the flesh behind each point (for light that shines through ears, fingers, nose)
th = np.zeros(len(co))
for i in range(len(co)):
    n = -nr[i]; s = 0
    for k in range(5):
        d = n + rng.normal(0, .45, 3) * (k > 0); d /= np.linalg.norm(d)
        if d @ n < .3: d = n
        h = T.ray_cast(Vector(co[i] + n * .0008), Vector(d), .2); s += h[3] if h[0] else .2
    th[i] = s / 5
thin = np.exp(-th / .016); mth = J['jaw'] * [0, 0, 1] + [0, co[:, 1].min() + .03, -.045]
for c_, r_ in ((J['eyeL'], .040), (J['eyeR'], .040), (np.array([0, J['eyeL'][1] - .025, J['eyeL'][2] - .062]), .045)): thin *= np.clip((np.linalg.norm(co - c_, axis=1) - r_) / .012, 0, 1)
thin *= 1 - .6 * np.exp(-(np.linalg.norm(co - (J['eyeL'] * [0, 1, 1] + [0, -.028, -.035]), axis=1) / .028) ** 2)      # nose: only a little
# ---- skin under the shorts is not needed
wz, hz = float(SH['waist']), float(SH['hem']); x = np.abs(co[:, 0]); # the skin ends 16 mm below the upper edge of the waistband, all around: skin under the band can fold over it in a deep crouch
sc0 = SH['co'][SH['co'][:, 2] > .95]; az_ = lambda p: np.arctan2(p[:, 0], -(p[:, 1] + .02)); bins = np.linspace(-np.pi, np.pi, 49); mid_ = (bins[1:] + bins[:-1]) / 2; ia = np.digitize(az_(sc0), bins) - 1; edge = np.array([sc0[ia == k, 2].max() if (ia == k).any() else wz for k in range(48)]); edge = np.minimum(np.minimum(edge, np.roll(edge, 1)), np.roll(edge, -1)); bk_ = np.interp(az_(co), mid_, edge, period=2 * np.pi) - .016 - (wz - .028); print('waistband edge', edge.min(), edge.max())
hide = (co[:, 2] < wz - .028 + bk_) & (co[:, 2] > hz + .045) & (x < .27) & (W[:, [R.IDX[b] for b in R.BONES if b.startswith(('hand', 'fore', 'tw', 'f0', 'f1', 'f2', 'f3', 'f4', 'elb'))]].sum(1) < .1); kf = ~hide[tris].all(1)
used = np.unique(tris[kf]); idx = np.full(len(co), -1); idx[used] = np.arange(len(used)); prox = np.clip((hz + .075 - co[:, 2]) / .03, 0, 1) * (co[:, 2] < wz)
# alpha: 0 = under the glove (left forearm). The shader pulls this skin in, so it never comes through the metal
fa = J['foreL']; fv = J['handL'] - fa; fl = np.linalg.norm(fv); fv = fv / fl; ft = (co - fa) @ fv; fr = np.linalg.norm(co - fa - ft[:, None] * fv, axis=1); st = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); under = st(.042, .066, ft) * st(.236, .214, ft) * (fr < .09) * (co[:, 0] > .3); print('under the glove', (under > .5).sum(), 'radius', fr[under > .5].min(), fr[under > .5].max())
add('body', co[used], idx[tris[kf]], uv[kf], W[used], np.stack([thin, np.where((co[:, 2] > hz) & (co[:, 2] < wz), prox, 1), np.clip((co[:, 2] - 1.50) / .04, 0, 1), 1 - under], 1)[used], nr[used])
# ---- face parts
SC = R.SCALE; ec, ef, eu = B0['eye_co'] * SC, B0['eye_f'], B0['eye_uv']; w = np.zeros((len(ec), len(R.BONES))); left = ec[:, 0] > 0; w[left, R.IDX['eyeL']] = 1; w[~left, R.IDX['eyeR']] = 1
rad = np.linalg.norm(ec - np.where(left[:, None], J['eyeL'], J['eyeR']), axis=1); print('eye radius', rad.min(), rad.max(), 'front', ec[:, 1].min(), 'uv', eu.min(), eu.max()); add('eyes', ec, ef, eu, w)
def near(P):
    out = np.zeros((len(P), len(R.BONES)))
    for i, p in enumerate(P): h = T.find_nearest(Vector(p)); t = tris[h[2]]; q = np.array(h[0]); d = 1 / (np.linalg.norm(co[t] - q, axis=1) + 1e-5); out[i] = (W[t] * d[:, None]).sum(0) / d.sum()
    return R.top4(out)
def strands(key, keep, wd, seg=4):              # the real hairs of the set (small tubes) become narrow bent ribbons
    c = B0[key + '_co'] * SC; f = B0[key + '_f']; par = np.arange(len(c))
    def root(i):
        while par[i] != i: par[i] = par[par[i]]; i = par[i]
        return i
    for a, b_, d in f: ra = root(a); par[root(b_)] = ra; par[root(d)] = ra
    lab = np.array([root(i) for i in range(len(c))]); ids, inv = np.unique(lab, return_inverse=True); order = np.argsort(inv); cut = np.split(order, np.cumsum(np.bincount(inv))[:-1]); P, F = [], []; r = np.random.default_rng(1)
    for q in cut:
        if r.random() > keep or len(q) < 6: continue
        x = c[q]; m = x.mean(0); u = np.linalg.svd(x - m, full_matrices=False)[2][0]; t = (x - m) @ u; lo, hi = t.min(), t.max(); e = np.linspace(lo, hi, seg + 1); h = (hi - lo) / seg * .75; line = np.array([np.average(x, axis=0, weights=np.exp(-((t - v) / h) ** 2) + 1e-9) for v in e]); line += np.outer(e - (line - m) @ u, u)
        near_ = [np.linalg.norm(p - np.array(T.find_nearest(Vector(p))[0])) for p in (line[0], line[-1])]
        if near_[0] > near_[1]: line = line[::-1]
        n = np.array(T.find_nearest(Vector(m))[1]); n0 = len(P); s_ = np.cross(np.gradient(line, axis=0), n); s_ /= np.linalg.norm(s_, axis=1, keepdims=True) + 1e-9
        for k_ in range(seg + 1): w_ = wd * (1 - (k_ / seg) ** 2 * .85) * .5; P += [line[k_] - s_[k_] * w_, line[k_] + s_[k_] * w_]
        for k_ in range(seg): a = n0 + 2 * k_; F += [[a, a + 1, a + 3], [a, a + 3, a + 2]]
    print(key, len(cut), 'hairs'); return np.array(P), np.array(F)
bc, bf = strands('brow', .85, .00027); lc, lf = strands('lash', .8, .00034); nb = len(bc); c = np.vstack([bc, lc]); f = np.vstack([bf, lf + nb]); add('brows', c, f, np.zeros((len(f), 3, 2)), near(c), np.stack([np.r_[np.zeros(nb), np.ones(len(lc))]] * 3, 1))
tc, tf, tu = B0['teeth_co'] * SC, B0['teeth_f'], B0['teeth_uv']; add('teeth', tc, tf, tu, one('head', len(tc)))
def cuff():                                    # leash cuff around the right ankle: follows the leg, 4 mm thick
    a, b = J['footR'], J['shinR']; ax = (b - a) / np.linalg.norm(b - a); cn = a + ax * .062; u = np.array([1., 0, 0]); u -= ax * (u @ ax); u /= np.linalg.norm(u); v = np.cross(ax, u); n = 28; P, F, Q = [], [], []; prof = [(-.024, .0012), (-.025, .0048), (-.012, .0058), (.012, .0058), (.025, .0048), (.024, .0012)]
    for i in range(n):
        t = 2 * np.pi * i / n; d = u * np.cos(t) + v * np.sin(t)
        for h, r in prof: c = cn + ax * h; k = T.ray_cast(Vector(c + d * .10), Vector(-d), .10); P.append(c + d * ((.10 - k[3] if k[0] else .03) + r))
    m = len(prof)
    for i in range(n):
        for k in range(m - 1): q = [i * m + k, ((i + 1) % n) * m + k, ((i + 1) % n) * m + k + 1, i * m + k + 1]; F += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]; w = lambda k: k / (m - 1); Q += [[(0, w(k)), (0, w(k)), (0, w(k + 1))], [(0, w(k)), (0, w(k + 1)), (0, w(k + 1))]]
    P = np.array(P); add('cuff', P, np.array(F), np.array(Q), one('shinR', len(P)))
cuff()
add('shorts', SH['co'], SH['f'], SH['uv'], SH['W'], np.stack([SH['sway'], SH['inner'], 0 * SH['inner']], 1)); h = HR; add('hair', h['co'], h['f'], h['uv'][h['f']], one('head', len(h['co'])), h['col'][:, :3], h['nr'])
# ---- smooth body under the hair that throws the shadow: thin cards in a shadow map only make noise
bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1); sv = np.array([v.co for v in bm.verts]); bm.verts.index_update(); sf0 = np.array([[v.index for v in f_.verts] for f_ in bm.faces]); bm.free()
pick = np.random.default_rng(2).choice(len(h['co']), 5200, replace=False); inn = np.where(h['col'][pick, 0] < .75, .0095, .003)[:, None]; rr = np.where(h['col'][pick, 0] < .7, .0068, .0045); ce = h['co'][pick] - h['nr'][pick] * inn
me = bpy.data.meshes.new('hs'); me.from_pydata((ce[:, None] + sv[None] * rr[:, None, None]).reshape(-1, 3).tolist(), [], (sf0[None] + np.arange(len(pick))[:, None, None] * len(sv)).reshape(-1, 3).tolist()); o = bpy.data.objects.new('hs', me); bpy.context.scene.collection.objects.link(o); m = o.modifiers.new('r', 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = .0042; m = o.modifiers.new('s', 'SMOOTH'); m.iterations = 3; m = o.modifiers.new('d', 'DECIMATE'); m.ratio = .16
ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); sc_ = np.array([v.co for v in ev.vertices]); ev.calc_loop_triangles(); sf = np.array([t.vertices for t in ev.loop_triangles]); bpy.data.objects.remove(o); add('shade', sc_, sf, np.zeros((len(sf), 3, 2)), one('head', len(sc_)))
os.makedirs(G + '/model', exist_ok=True); bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT + '/surfer_tmp.glb', export_format='GLB', use_selection=True, export_tangents=True, export_materials='PLACEHOLDER', export_skins=True, export_animations=False, export_yup=True, export_vertex_color='ACTIVE', export_all_influences=False)
os.replace(OUT + '/surfer_tmp.glb', G + '/model/surfer.glb')     # in one step: another import may run at the same time
# ---- numbers for the solver, in game axes (x left, y up, z forward)
g = lambda p: [round(float(p[0]), 5), round(float(p[2]), 5), round(float(-p[1]), 5)]; L = ['extends RefCounted', '## Made by src/build_model.py. Rest pose of the skeleton in game axes: x left, y up, z forward. Do not edit.', 'const BONES := ' + json.dumps(R.BONES), 'const REST := {']
for b in R.BONES + ['tip%d%s' % (i, s) for s in 'LR' for i in range(5)]: L.append('\t"%s": Vector3(%s, %s, %s),' % (b, *g(J[b])))
L.append('}'); sole = {}
for s in 'LR':
    a, t = J['foot' + s], J['toe' + s]; d = (t - a) * [1, 1, 0]; d /= np.linalg.norm(d); m = 1 if s == 'L' else -1; sel = (co[:, 2] < .012) & (np.sign(co[:, 0]) == m); floor = np.percentile(co[sel, 2], 20); q = lambda k: np.array([a[0] + d[0] * k, a[1] + d[1] * k, floor]); L.append('const FOOT_%s := [Vector3(%s, %s, %s), Vector3(%s, %s, %s), Vector3(%s, %s, %s)]   # direction, middle of the sole, ball' % (s, *g(d), *g(q(.065)), *g(q(.145))))
    wr, k1, k4 = J['hand' + s], J['f10' + s], J['f40' + s]; hdr = J['f20' + s] - wr; hdr /= np.linalg.norm(hdr); bk = np.cross(k1 - k4, hdr); bk -= hdr * (bk @ hdr); bk /= np.linalg.norm(bk); tip = J['tip2' + s] - J['f20' + s]; bk *= -np.sign(bk @ tip); L.append('const HAND_%s := [Vector3(%s, %s, %s), Vector3(%s, %s, %s)]   # direction of the fingers, back of the hand' % (s, *g(hdr), *g(bk)))
open(G + '/rig_data.gd', 'w', newline='\n').write('\n'.join(L) + '\n'); print('\n'.join(L[-4:]))
