"""GIANT, step 5 (Blender): thin out, join lids, unwrap, normals -> model/giant.glb (objects near, far, eye) and work/giant_near.npz for the painter. run.py blender machines/src/giant_build.py [triangles near] [far]"""
import bpy, bmesh, sys, os, math, time, numpy as np
from mathutils.kdtree import KDTree
H = os.path.dirname(os.path.abspath(__file__)); W = H + '/work/'; OUT = os.path.dirname(H) + '/model/'; os.makedirs(OUT, exist_ok=True); a = sys.argv[sys.argv.index('--') + 1:]; NEAR = int(a[0]) if a else 47000; FAR = int(a[1]) if len(a) > 1 else 6000; t0 = time.time()
d = {k: v for k, v in np.load(W + 'giant_parts.npz').items()}; bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
B = lambda v: np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1); G = lambda v: np.stack([v[:, 0], v[:, 2], -v[:, 1]], 1); smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def mesh(n, V, F): me = bpy.data.meshes.new(n); me.from_pydata(B(V).tolist(), [], F.tolist()); o = bpy.data.objects.new(n, me); sc.collection.objects.link(o); return o
def act(o): [x.select_set(False) for x in sc.objects]; o.select_set(True); bpy.context.view_layer.objects.active = o
def co(me): v = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('co', v); return G(v.reshape(-1, 3))
body = mesh('body', d['V'], d['Q']); bm = bmesh.new(); bm.from_mesh(body.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS'); bm.to_mesh(body.data); bm.free()
V = co(body.data); g = body.vertex_groups.new(name='k'); face = np.exp(-(np.maximum(np.abs(V[:, 0]) - 5.5, 0) / 2.5) ** 2) * smooth(3, 7, V[:, 2]); w = 1 - .72 * face; w -= .25 * np.exp(-((np.abs(V[:, 0]) - 3) / 2) ** 2) * np.exp(-((V[:, 2] - 2.8) / 3.4) ** 2) * (V[:, 1] < 0)
w[(np.abs(V[:, 0]) < 4) & (V[:, 2] > 7) & (V[:, 2] < 10.6) & (V[:, 1] > -1.6) & (V[:, 1] < .6)] = .95; w[V[:, 2] < -14] = .25     # inside of the mouth: coarse, tail: fine
for q in range(21): i = np.where(np.round(w * 20) == q)[0]; (g.add(i.tolist(), q / 20, 'REPLACE') if len(i) else None)
act(body); n0 = sum(len(p.vertices) - 2 for p in body.data.polygons); m = body.modifiers.new('d', 'DECIMATE'); m.ratio = (NEAR - 2 * (len(d['PQ']) * 2 + 150)) / n0; m.vertex_group = 'k'; m.vertex_group_factor = 1.6; bpy.ops.object.modifier_apply(modifier='d'); print('thinned', n0, '->', sum(len(p.vertices) - 2 for p in body.data.polygons), '%.0f s' % (time.time() - t0), flush=True)
# join with the lids: bridge between the hole and the outer ring of the lids
nb = len(body.data.vertices); VB = co(body.data); fb = [list(p.vertices) for p in body.data.polygons]; V = np.concatenate([VB, d['P'], d['P2']]); F = fb + (d['PQ'] + nb).tolist() + (d['PQ2'] + nb + len(d['P'])).tolist(); lid = np.concatenate([np.zeros(nb), d['PA'], d['PA']]); pid = np.concatenate([np.zeros(nb, int), np.ones(len(d['P']), int), np.full(len(d['P2']), 2)])
me = bpy.data.meshes.new('near'); me.from_pydata(B(V).tolist(), [], F); near = bpy.data.objects.new('near', me); sc.collection.objects.link(near); bpy.data.objects.remove(body); bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
for k in (0, 1):
    ring = set((d['ring'] + nb + k * len(d['P'])).tolist()); s = 1 if k == 0 else -1; hole = [e for e in bm.edges if e.is_boundary and e.verts[0].index < nb and e.verts[1].index < nb and e.verts[0].co.x * s > 0]; re = [e for e in bm.edges if e.is_boundary and e.verts[0].index in ring and e.verts[1].index in ring]; r = bmesh.ops.bridge_loops(bm, edges=hole + re); print('bridge', k, len(hole), len(re), len(r['faces'])); bmesh.ops.triangulate(bm, faces=r['faces'])
bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.triangulate(bm, faces=bm.faces); print('open edges', sum(e.is_boundary for e in bm.edges)); bm.to_mesh(me); bm.free()
# corner data: normals of the true surface, weight of the head fins
V = co(me); kd = KDTree(len(d['V'])); [kd.insert(v, i) for i, v in enumerate(d['V'].tolist())]; kd.balance(); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.update(); vn = np.empty(len(V) * 3, np.float32); me.vertex_normals.foreach_get('vector', vn); vn = G(vn.reshape(-1, 3)); lw = np.zeros(len(V)); NN = vn.copy()
for i in range(len(V)):
    c = kd.find_n(V[i].tolist(), 5); j = [x[1] for x in c]; u = np.array([1 / (x[2] + .02) for x in c]); u /= u.sum(); lw[i] = u @ d['lw'][j]; n = u @ d['N'][j]
    if i < nb: NN[i] = n / np.linalg.norm(n)
r1 = np.concatenate([d['ring'] + nb, d['ring'] + nb + len(d['P'])])
for i in r1: j = kd.find(V[i].tolist())[1]; NN[i] = d['N'][j]
print('normals %.0f s' % (time.time() - t0), flush=True)
# seams: every triangle gets a sheet
T = np.empty(len(me.polygons) * 3, np.int32); me.polygons.foreach_get('vertices', T); T = T.reshape(-1, 3); C = V[T].mean(1); fn = np.empty(len(T) * 3, np.float32); me.polygons.foreach_get('normal', fn); fn = G(fn.reshape(-1, 3)); lab = np.where(fn[:, 1] > -.5, 1, 2); sx = np.sign(C[:, 0])
LA = d['V'][:0]; sys.path.insert(0, H)
LR = np.array([4.62, -.25, 9.0]); LAx = np.array([.10, -.11, 1.]); LAx /= np.linalg.norm(LAx); LN = np.cross([.16, 1., 0], LAx); LN /= np.linalg.norm(LN); q = C * np.stack([sx, sx * 0 + 1, sx * 0 + 1], 1) - LR; l = q @ LAx; fl = (fn * np.stack([sx, sx * 0 + 1, sx * 0 + 1], 1)) @ LN; isl = (lw[T].min(1) > .6) & (l > 1.1); lab[isl] = np.where(fl[isl] > 0, 3, 4) + 2 * (sx[isl] < 0)
inm = (np.abs(C[:, 0]) < 4.1) & (C[:, 2] > 7.0) & ~isl & (C[:, 1] > -1.6) & (C[:, 1] < .6) & (((fn[:, 1] < -.2) & (C[:, 1] > -.7 + .035 * C[:, 0] ** 2)) | ((fn[:, 1] > .2) & (C[:, 1] < -.5 + .035 * C[:, 0] ** 2)) | (np.abs(C[:, 2]) < 10.2)) & (C[:, 2] < 10.75); lab[inm] = 7
tl = C[:, 2] < -16.5; lab[tl] = np.where(fn[tl, 0] > 0, 8, 9); pf = pid[np.minimum(T, len(pid) - 1)].min(1); lab[pf == 1] = 10; lab[pf == 2] = 11
bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); E = np.array([[f.index for f in e.link_faces] for e in bm.edges if len(e.link_faces) == 2]); fixed = lab >= 7
for it in range(14):    # no small spots: majority of the neighbours
    s = np.zeros((len(T), 12)); np.add.at(s, (E[:, 0], lab[E[:, 1]]), 1); np.add.at(s, (E[:, 1], lab[E[:, 0]]), 1); s[np.arange(len(T)), lab] += .9; n = s.argmax(1); lab = np.where(fixed, lab, n)
# small loose pieces go to their biggest neighbour
import collections
for it in range(4):
    comp = np.full(len(T), -1); adj = [[] for _ in range(len(T))]; [(adj[i].append(j), adj[j].append(i)) for i, j in E.tolist()]; nc = 0; size = []
    for s0 in range(len(T)):
        if comp[s0] >= 0: continue
        st = [s0]; comp[s0] = nc; m = 0
        while st:
            f = st.pop(); m += 1
            for g2 in adj[f]:
                if comp[g2] < 0 and lab[g2] == lab[s0]: comp[g2] = nc; st.append(g2)
        size.append(m); nc += 1
    size = np.array(size); big = {l: np.where(np.array([lab[np.argmax(comp == c)] for c in range(nc)]) == l)[0] for l in range(12)} if nc < 400 else {}; ch = 0
    for c in range(nc):
        f = np.where(comp == c)[0]
        if size[c] < 60 and lab[f[0]] < 7:
            nb2 = collections.Counter(int(lab[g2]) for i in f for g2 in adj[i] if comp[g2] != c)
            if nb2: lab[f] = nb2.most_common(1)[0][0]; ch += 1
    if not ch: break
print('sheets', {l: int((lab == l).sum()) for l in range(12)}, 'pieces', nc)
for e in bm.edges: e.seam = len(e.link_faces) != 2 or bool(lab[e.link_faces[0].index] != lab[e.link_faces[1].index])
# the mouth bag and the lids are closed tubes or cups: fine as they are (discs with a hole)
bm.to_mesh(me); bm.free(); me.uv_layers.new(name='UVMap'); act(near); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.unwrap(method='ANGLE_BASED', margin=.0); bpy.ops.uv.select_all(action='SELECT')
try: bpy.ops.uv.minimize_stretch(iterations=60)
except Exception as e: print('no stretch pass', e)
bpy.ops.object.mode_set(mode='OBJECT'); print('unwrapped %.0f s' % (time.time() - t0), flush=True)
uv = np.empty(len(T) * 6, np.float32); me.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 3, 2); a3 = np.linalg.norm(np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]), axis=1); area = lambda u: np.abs(np.cross(u[:, 1] - u[:, 0], u[:, 2] - u[:, 0]))
SC = {1: 1., 2: 1., 3: 1.15, 4: 1.15, 5: 1.15, 6: 1.15, 7: .45, 8: .62, 9: .62, 10: 2.7, 11: 2.7}
for l in range(1, 12):
    f = lab == l
    if f.any(): k = math.sqrt(a3[f].sum() / area(uv[f]).sum()) * SC[l] / 80; uv[f] = uv[f] * k
me.uv_layers[0].data.foreach_set('uv', uv.ravel()); act(near); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True, rotate_method='ANY', scale=True, margin_method='FRACTION', margin=.0025, shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT'); me.uv_layers[0].data.foreach_get('uv', uv := np.empty(len(T) * 6, np.float32)); uv = uv.reshape(-1, 3, 2); f = lab == 1; dens = math.sqrt(area(uv[f]).sum() / a3[f].sum()); print('picture dots per metre at 4096:', dens * 4096, 'used', area(uv).sum() / 2, 'time %.0f' % (time.time() - t0))
# free corner for the barnacles: find an empty square
occ = np.zeros((256, 256), bool)
for t in uv: lo = np.clip(t.min(0) * 256 - 1, 0, 255).astype(int); hi = np.clip(t.max(0) * 256 + 1, 0, 255).astype(int); occ[lo[1]:hi[1] + 1, lo[0]:hi[0] + 1] = True
best = (0, 0, 0); I = np.zeros((257, 257), int); I[1:, 1:] = occ.cumsum(0).cumsum(1)
for s in range(40, 3, -1):
    A = I[s:, s:] - I[:-s, s:] - I[s:, :-s] + I[:-s, :-s]; z = np.argwhere(A == 0)
    if len(z): best = (z[0][1] / 256, z[0][0] / 256, s / 256); break
print('free square', best)
# the glTF writer turns the second value of a UV upside down (1 - v), so it is stored turned here
def finish(o, V, T, uv, N, uv2, name):
    me = bpy.data.meshes.new(name); me.from_pydata(B(V).tolist(), [], T.tolist()); me.uv_layers.new(name='UVMap').data.foreach_set('uv', uv.astype(np.float32).ravel()); me.uv_layers.new(name='UV2').data.foreach_set('uv', (uv2 * [1, -1] + [0, 1])[T].astype(np.float32).ravel()); me.polygons.foreach_set('use_smooth', [True] * len(T)); me.normals_split_custom_set_from_vertices(B(N).tolist()); mt = bpy.data.materials.get('giant') or bpy.data.materials.new('giant'); me.materials.append(mt); ob = bpy.data.objects.new(name, me); sc.collection.objects.link(ob)
    if o: bpy.data.objects.remove(o)
    ob.name = name
    return ob
lidv = np.zeros(len(V)); lidv[:len(lid)] = lid[:len(V)]; bv, bt = d['bv'], d['bt']; bu = d['bu'] * best[2] * .96 + np.array(best[:2]) + best[2] * .02; bn = np.zeros_like(bv); f = np.cross(bv[bt[:, 1]] - bv[bt[:, 0]], bv[bt[:, 2]] - bv[bt[:, 0]]); [np.add.at(bn, bt[:, k], f) for k in range(3)]; bn /= np.linalg.norm(bn, axis=1, keepdims=True) + 1e-9
blw = np.array([lw[np.argmin(((V[:, :] - p) ** 2).sum(1))] for p in d['bc'][:, :3]]); blw = np.repeat(blw, len(bv) // len(blw)); n0 = len(V); uv2 = np.stack([lidv, lw], 1)
AV, AT, AU, AN, A2 = np.concatenate([V, bv]), np.concatenate([T, bt + n0]), np.concatenate([uv, bu[bt]]), np.concatenate([NN, bn]), np.concatenate([uv2, np.stack([0 * blw, blw], 1)])
np.savez(W + 'giant_near.npz', V=AV, T=AT, uv=AU, N=AN, uv2=A2, lab=np.concatenate([lab, np.full(len(bt), 12)]), free=np.array(best))
nearo = finish(near, AV, AT, AU, AN, A2, 'near')
# far: closed lids, no barnacles
Vc = V.copy()
FRONT = d.get('FR'); import importlib.util
E3 = np.array([5.02, .50, 7.75]); O3 = np.array([1., .10, .20]); O3 /= np.linalg.norm(O3); F3 = np.array([0, 0, 1.]) - O3[2] * O3; F3 /= np.linalg.norm(F3); U3 = np.cross(O3, F3); U3 = U3 if U3[1] > 0 else -U3
for s in (1, -1): i = (lidv != 0) & (V[:, 0] * s > 0); q = V[i] * [s, 1, 1] - E3; o, u, f = q @ O3, q @ U3, q @ F3; c, n = np.cos(lidv[i]), np.sin(lidv[i]); Vc[i] = (E3 + (o * c - u * n)[:, None] * O3 + (o * n + u * c)[:, None] * U3 + f[:, None] * F3) * [s, 1, 1]
far = finish(None, Vc, T, uv, NN, np.stack([0 * lw, lw], 1), 'far'); g = far.vertex_groups.new(name='k'); g.add(list(range(nb)), .45, 'REPLACE'); act(far); g.add(list(range(nb, len(V))), 1., 'REPLACE'); m = far.modifiers.new('d', 'DECIMATE'); m.ratio = FAR / len(T); m.vertex_group = 'k'; m.vertex_group_factor = 1.; bpy.ops.object.modifier_apply(modifier='d')
fv = co(far.data); fnn = np.array([(lambda j: d['N'][j])(kd.find(v)[1]) for v in fv.tolist()]); far.data.normals_split_custom_set_from_vertices(B(fnn).tolist())
bv2 = d['B']; me = bpy.data.meshes.new('eye'); me.from_pydata(B(bv2).tolist(), [], d['BQ'].tolist()); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.uv_layers.new(name='UVMap'); me.materials.append(bpy.data.materials.new('eye')); eye = bpy.data.objects.new('eye', me); sc.collection.objects.link(eye)
[o.select_set(True) for o in (nearo, far, eye)]; tri = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in (nearo, far, eye)}; bpy.ops.export_scene.gltf(filepath=OUT + 'giant.glb', export_format='GLB', use_selection=True, export_tangents=True, export_materials='PLACEHOLDER', export_yup=True); fm = far.data; fT = np.empty(len(fm.polygons) * 3, np.int32); fm.polygons.foreach_get('vertices', fT); np.savez(W + 'giant_far.npz', V=fv, T=fT.reshape(-1, 3), N=fnn); print('TRIANGLES', tri, 'time %.0f s' % (time.time() - t0))
