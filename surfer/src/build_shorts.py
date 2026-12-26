# Step 5: board shorts. A trouser pattern is laid around the legs and falls with the Blender cloth simulation, so the folds are real. Low mesh = every second point, the rest goes into the normal map.
import bpy, sys, os, numpy as np
from mathutils.bvhtree import BVHTree
from mathutils import Vector
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); OUT = H + '/build'; import look, rigdef as R, sculpt as S
A = sys.argv[sys.argv.index('--') + 1:]; D = np.load(OUT + '/low.npz'); co, tris, WB = D['co'], D['f'], D['W']; J = dict(zip(D['jn'], D['jp']))
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
def obj(name, co, f):
    me = bpy.data.meshes.new(name); me.from_pydata(np.asarray(co).tolist(), [], np.asarray(f).tolist()); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); return o
body = obj('body', co, tris); T = BVHTree.FromPolygons(co.tolist(), tris.tolist())
mid = (np.abs(co[:, 0]) < .012) & (co[:, 2] > .7) & (co[:, 2] < 1.0); CR = co[mid, 2].min(); print('crotch z', CR)
WZ, HZ = 1.005, .645                                         # waist and hem height
hip, knee = J['thighL'], J['shinL']; NO, NI, RT, RL = 48, 28, 20, 38; N = NO + NI   # columns outside and inside, rows above and below the crotch
CZ = CR - .022
def radius(c, d, far=.35):                                    # body surface seen from far outside toward the axis
    h = T.ray_cast(Vector(c + d * far), Vector(-d), far); return far - h[3] if h[0] else .0
V = []; ID = {}
def add(k, p): ID[k] = len(V); V.append(p)
def leg_axis(z): t = (hip[2] - z) / (hip[2] - knee[2]); return np.array([hip[0] + (knee[0] - hip[0]) * t, hip[1] + (knee[1] - hip[1]) * t, z])
yf = co[(np.abs(co[:, 0]) < .015) & (np.abs(co[:, 2] - CR - .03) < .02), 1].min() - .012; yb = co[(np.abs(co[:, 0]) < .015) & (np.abs(co[:, 2] - CR - .03) < .02), 1].max() + .012; print('front, back of the crotch', yf, yb)
for r in range(RT + 1):                                       # torso rows, waist (0) to crotch row (RT): half rings from front middle over the outside to back middle
    v = r / RT; z = WZ + (CZ - WZ) * v; z0 = z + (.018 * (1 - v) if True else 0)
    for a in range(NO + 1):
        ang = np.pi * a / NO; d = np.array([np.sin(ang), -np.cos(ang), 0]); back = .046 * (1 - v) * (a / NO) ** 1.5; zz = z + back; c = np.array([0, .012, zz]); ease = .004 + .013 * v ** .8
        if v < .75: rad = radius(c, d) + ease; p = c + d * rad
        else:
            l = leg_axis(zz); l2 = l + np.array([.0, 0, 0]); rad = radius(c, d); p = c + d * (rad + ease)
        if a in (0, NO): p[0] = 0
        add((r, a), p)
seam = np.linspace(0, 1, NI + 1)
for r in range(1, RL + 1):                                    # leg rows
    v = r / RL; z = CZ + (HZ - CZ) * v; c = leg_axis(z)
    for a in range(N):
        if a <= NO: ang = np.pi * (a / NO)
        else: ang = np.pi * (1 + (a - NO) / NI)
        d = np.array([np.sin(ang), -np.cos(ang), 0]); rad = radius(c, d, .16) if np.sin(ang) < 0 else radius(c, d); rad = max(rad, .055) + .013 + .012 * v; p = c + d * rad; p[0] = max(p[0], .006 + .02 * v); add((RT + r, a), p)
for a in range(1, NI):                                        # crotch seam on x = 0, from the back (a = 0) to the front
    t = a / NI; add((RT, NO + a), np.array([0, V[ID[(RT, NO)]][1] * (1 - t) + V[ID[(RT, 0)]][1] * t, CZ - .010 * np.sin(np.pi * t)]))
F, uvs, keys = [], [], list(ID)
def quad(r, a, r2, b):
    F.append([ID[(r, a)], ID[(r2, a)], ID[(r2, b)], ID[(r, b)]])
for r in range(RT): [quad(r, a, r + 1, a + 1) for a in range(NO)]
for r in range(RT, RT + RL): [quad(r, a, r + 1, (a + 1) % N) for a in range(N)]
V = np.array(V); n = len(V); mirror = np.arange(n); m2 = []; seamv = np.abs(V[:, 0]) < 1e-9
for i in range(n):
    if seamv[i]: continue
    mirror[i] = n + len(m2); m2.append(V[i] * [-1, 1, 1])
VV = np.vstack([V, np.array(m2)]); FF = F + [[mirror[i] for i in q[::-1]] for q in F]; print('cloth', len(VV), len(FF))
cl = obj('shorts', VV, FF); vg = cl.vertex_groups.new(name='pin')
rows = np.zeros(len(VV), int); cols = np.zeros(len(VV), int)
for (r, a), i in ID.items(): rows[i] = r; cols[i] = a; rows[mirror[i]] = r; cols[mirror[i]] = a
for i in range(len(VV)):
    if rows[i] <= 4: vg.add([i], 1.0 if rows[i] <= 3 else .5, 'REPLACE')
body.modifiers.new('c', 'COLLISION'); body.collision.thickness_outer = .004; body.collision.cloth_friction = 6
cm = cl.modifiers.new('cloth', 'CLOTH'); st = cm.settings; st.quality = 5; st.mass = .25; st.tension_stiffness = 25; st.compression_stiffness = 20; st.shear_stiffness = 6; st.bending_stiffness = 1.2; st.air_damping = 2; st.vertex_group_mass = 'pin'; st.pin_stiffness = 2; st.shrink_min = -.03
cm.collision_settings.distance_min = .005; cm.collision_settings.collision_quality = 2; cm.collision_settings.use_self_collision = False
sc = bpy.context.scene; sc.frame_start = 1; sc.frame_end = 70; cm.point_cache.frame_end = 70
import time; t0 = time.time()
for fr in range(1, 46):
    sc.frame_set(fr)
    if fr % 10 == 1: print('frame', fr, round(time.time() - t0, 1), flush=True)
    if time.time() - t0 > 300: break
ev = cl.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); P = np.array([v.co for v in ev.vertices]); print('moved', np.abs(P - VV).max(), 'z', P[:, 2].min(), P[:, 2].max())
np.savez_compressed(OUT + '/shorts_sim.npz', P=P, F=np.array(FF), rows=rows, cols=cols, side=np.arange(len(VV)) >= n, seam=np.concatenate([seamv, np.zeros(len(m2), bool)]), dims=np.array([NO, NI, RT, RL]), mirror=mirror, V0=VV)
cl.modifiers.remove(cm); cl.data.vertices.foreach_set('co', P.ravel()); mt = bpy.data.materials.new('p'); mt.use_nodes = True; mt.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.05, .13, .22, 1); mt.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = .7; cl.data.materials.append(mt); m = cl.modifiers.new('s', 'SUBSURF'); m.render_levels = 1
look.setup((700, 700)); bpy.data.objects['Key'].rotation_euler = (1.0, 0, -1.0)
for i, e in enumerate(((0, -2.2, .85), (-2.0, .6, .85), (.5, 2.2, .85))): look.shot(OUT + '/s%d.png' % i, e, (0, 0, .78), 80)

# ---- game mesh: every second point, with a folded hem and waist (thickness), weights from the body, normal map from the full cloth
N = NO + NI; key = {}; low = []; lr = []; uvs = []; fc = []; info = []
fullid = {}
for i in range(len(P)): fullid[(int(i >= n) if not (i < n and seamv[i]) else 0, rows[i], cols[i])] = i
def gid(side, r, a): i = ID[(r, a % N if r >= RT else a)]; return mirror[i] if side else i
def lv(side, r, a, layer=0):
    i = gid(side, r, a); k = (i, layer)
    if k not in key:
        p = P[i].copy(); key[k] = len(low)
        if layer: q = P[i] - nrm[i] * (.0028 if layer == 1 else .0038); q[2] += (0.0 if layer == 1 else (.026 if r > RT else -.024)); p = q
        low.append(p); info.append((r, layer, i))
    return key[k]
nrm = S.normals(P, np.array(FF)); TOT = RT + RL
def uvof(side, r, a, layer): return ((.012 + .476 * a / N) + .5 * side, 1 - (.03 + .94 * r / TOT) + (.02 if layer == 2 and r > RT else -.02 if layer == 2 else 0))
def face(side, q, lay=(0, 0, 0, 0)):
    v = [lv(side, r, a, l) for (r, a), l in zip(q, lay)]; u = [uvof(side, r, a, l) for (r, a), l in zip(q, lay)]
    if side: v = v[::-1]; u = u[::-1]
    fc.append(v); uvs.append(u)
K = 1                                          # 1 = every point of the cloth, 2 = every second
for side in (0, 1):
    for r in range(0, TOT, K):
        for a in range(0, NO if r < RT else N, K): face(side, [(r, a), (r + K, a), (r + K, a + K), (r, a + K)])
    for a in range(0, N, K):
        for l in (0, 1): face(side, [(TOT, a), (TOT, a), (TOT, a + K), (TOT, a + K)], (l, l + 1, l + 1, l))
    for a in range(0, NO, K):
        for l in (0, 1): face(side, [(0, a), (0, a + K), (0, a + K), (0, a)], (l, l, l + 1, l + 1))
low = np.array(low); fc = np.array(fc); uvs = np.array(uvs); info = np.array(info); print('low', len(low), 'verts', len(fc) * 2, 'tris')
def bary(p):
    h = T.find_nearest(Vector(p)); t = tris[h[2]]; a, b, c = co[t]; v0, v1, v2 = b - a, c - a, np.array(h[0]) - a; d00, d01, d11, d20, d21 = v0 @ v0, v0 @ v1, v1 @ v1, v2 @ v0, v2 @ v1; dn = d00 * d11 - d01 * d01 + 1e-12; v = (d11 * d20 - d01 * d21) / dn; w = (d00 * d21 - d01 * d20) / dn; return WB[t[0]] * (1 - v - w) + WB[t[1]] * v + WB[t[2]] * w
LW = np.array([bary(p) for p in low]); e = S.adjacency(fc, len(low)); deg = np.bincount(e.ravel(), minlength=len(low))[:, None]
for _ in range(14): a = np.zeros_like(LW); np.add.at(a, e[:, 0], LW[e[:, 1]]); np.add.at(a, e[:, 1], LW[e[:, 0]]); LW = LW * .5 + a / deg * .5
LW = R.top4(LW); hl = obj('low', low, fc); hl.data.uv_layers.new(name='UVMap').data.foreach_set('uv', uvs.astype(np.float32).ravel()); bpy.context.view_layer.objects.active = hl; bpy.ops.object.select_all(action='DESELECT'); hl.select_set(True); hl.modifiers.new('t', 'TRIANGULATE'); bpy.ops.object.modifier_apply(modifier='t'); lm = hl.data
tf = np.empty(len(lm.loops), np.int32); lm.loops.foreach_get('vertex_index', tf); tuv = np.empty(len(lm.loops) * 2, np.float32); lm.uv_layers[0].data.foreach_get('uv', tuv)
np.savez_compressed(OUT + '/shorts.npz', co=low, f=tf.reshape(-1, 3), uv=tuv.reshape(-1, 3, 2), W=LW, sway=np.clip((info[:, 0] - 6) / (TOT - 6), 0, 1), inner=(info[:, 1] == 2).astype(float), waist=WZ, hem=P[:, 2].min())
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 2; b = sc.render.bake; b.use_selected_to_active = True; b.cage_extrusion = .008; b.max_ray_distance = .016; b.margin = 8; mt = bpy.data.materials.new('m'); mt.use_nodes = True; lm.materials.append(mt); nd = mt.node_tree.nodes.new('ShaderNodeTexImage'); mt.node_tree.nodes.active = nd
im = bpy.data.images.new('n', 2048, 2048, is_data=True); nd.image = im; bpy.ops.object.select_all(action='DESELECT'); cl.select_set(True); hl.select_set(True); bpy.context.view_layer.objects.active = hl; bpy.ops.object.bake(type='NORMAL'); im.filepath_raw = OUT + '/shorts_nrm.png'; im.file_format = 'PNG'; im.save(); print('baked')
