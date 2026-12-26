"""Small kit for machines (Blender): lofts, turned parts, plates, tubes, with real bevels. Game axes: +Z front, +X left side, Y up, metres.
Each face keeps its material number in the face attribute 'mat'; bevel faces get material slot 1, so the painter knows the edges (wear)."""
import bpy, bmesh, math, os, sys, numpy as np
B = lambda v: np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1); G = lambda v: np.stack([v[:, 0], v[:, 2], -v[:, 1]], 1)
SHELL, GREY, METAL, RUBBER, ORANGE, LENS, LIGHT, BARE, GLASS, SEAT = range(10)
PARTS = {}      # name -> list of objects
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True); PARTS.clear(); [bpy.data.materials.new(n) for n in ('face', 'edge')]
def act(o): [x.select_set(False) for x in bpy.context.scene.objects]; o.select_set(True); bpy.context.view_layer.objects.active = o
def add(part, V, F, mat, bevel=0., seg=2, ang=32, weld=1e-5, mats=None, flip=False):
    V = np.asarray(V, float); me = bpy.data.meshes.new(part); me.from_pydata(B(V).tolist(), [], [list(map(int, f)) for f in F]); o = bpy.data.objects.new(part, me); bpy.context.scene.collection.objects.link(o)
    me.materials.append(bpy.data.materials['face']); me.materials.append(bpy.data.materials['edge']); a = me.attributes.new('mat', 'INT', 'FACE'); a.data.foreach_set('value', np.array(mats if mats is not None else [mat] * len(me.polygons), np.int32))
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=weld); bmesh.ops.dissolve_degenerate(bm, dist=1e-6, edges=bm.edges); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.reverse_faces(bm, faces=bm.faces) if flip else None; bm.to_mesh(me); bm.free()
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); act(o)
    if bevel > 0:
        m = o.modifiers.new('b', 'BEVEL'); m.width = bevel; m.segments = seg; m.limit_method = 'ANGLE'; m.angle_limit = math.radians(ang); m.material = 1; m.harden_normals = False; m.miter_outer = 'MITER_ARC'; m.use_clamp_overlap = True; bpy.ops.object.modifier_apply(modifier='b')
    me.set_sharp_from_angle(angle=math.radians(38)); PARTS.setdefault(part, []).append(o); return o
def mirror_x(V): V = np.asarray(V, float).copy(); V[..., 0] *= -1; return V
def loft(S, cap0=True, cap1=True, ring=True):   # S: list of loops with the same number of points
    S = [np.asarray(s, float) for s in S]; n = len(S[0]); V = np.concatenate(S); F = []
    for i in range(len(S) - 1):
        for j in range(n if ring else n - 1): k = (j + 1) % n; F.append((i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j))
    if cap0: F.append(tuple(range(n))[::-1])
    if cap1: F.append(tuple(range((len(S) - 1) * n, len(S) * n)))
    return V, F
def lathe(prof, c=(0, 0, 0), axis='y', n=24, closed=False, caps=True):   # prof: (radius, along)
    a = np.arange(n) / n * 2 * math.pi; S = []
    for r, h in prof:
        x, y = r * np.cos(a), r * np.sin(a); S.append(np.stack({'y': (x, 0 * x + h, -y), 'z': (x, y, 0 * x + h), 'x': (0 * x + h, x, y)}[axis], 1) + np.array(c))
    if closed: S.append(S[0])
    return loft(S, caps and not closed and prof[0][0] > 1e-4, caps and not closed and prof[-1][0] > 1e-4)
def box(c, s, r=None):   # centre, full size, optional 3x3 turn
    c, s = np.array(c, float), np.array(s, float) / 2; V = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * s; V = V @ np.array(r).T if r is not None else V; return V + c, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
def tube(P, r, n=8, up=(0, 1, .01)):
    P = np.asarray(P, float); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); S = []; u = np.array(up, float); r = np.broadcast_to(r, len(P)); a = np.arange(n) / n * 2 * math.pi
    for p, t, q in zip(P, T, r): s = np.cross(t, u); s /= np.linalg.norm(s); w = np.cross(s, t); u = w; S.append(p + q * (np.cos(a)[:, None] * s + np.sin(a)[:, None] * w))
    return loft(S)
def foil(chord, th, n=5, camber=0.):   # closed loop in (z, y): z from +c/2 (front) to -c/2
    t = (1 - np.cos(np.linspace(0, math.pi, n + 1))) / 2; h = th * 2.6 * (np.sqrt(t) * .60 - .25 * t - .35 * t ** 2) ; z = chord * (.5 - t); c = camber * 4 * t * (1 - t); up = np.stack([z, c + h], 1); lo = np.stack([z, c - h * .8], 1)[1:-1][::-1]; return np.concatenate([up, lo])
def plate(P, th):   # P: grid (a, b, 3) -> thick plate, th along the grid normal
    P = np.asarray(P, float); a, b = P.shape[:2]; N = np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)); N /= np.linalg.norm(N, axis=-1, keepdims=True); V = np.concatenate([P.reshape(-1, 3), (P - N * th).reshape(-1, 3)]); n = a * b; F = []; f = lambda i, j: i * b + j
    for i in range(a - 1):
        for j in range(b - 1): q = (f(i, j), f(i + 1, j), f(i + 1, j + 1), f(i, j + 1)); F += [q, tuple(k + n for k in q[::-1])]
    rim = [f(i, 0) for i in range(a)] + [f(a - 1, j) for j in range(1, b)] + [f(i, b - 1) for i in range(a - 2, -1, -1)] + [f(0, j) for j in range(b - 2, 0, -1)]
    for i in range(len(rim)): p, q = rim[i], rim[(i + 1) % len(rim)]; F.append((p, q, q + n, p + n))
    return V, F
def finish(name, out, pivots, far=800, noao=(), ao_size=1024, samples=20, island=.004, scale=None):
    """joins parts, unwraps all together, bakes the shade of hollows, writes work/<name>.npz and model/<name>.glb (one object per part, plus 'far')"""
    H = os.path.dirname(os.path.abspath(__file__)); W = H + '/work/'; sc = bpy.context.scene; J = {}
    for k, L in PARTS.items():
        act(L[0]); [o.select_set(True) for o in L]; bpy.ops.object.join() if len(L) > 1 else None; o = bpy.context.view_layer.objects.active; o.name = k; J[k] = o; bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); o.data.uv_layers.new(name='UVMap')
    [o.select_set(True) for o in J.values()]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(58), island_margin=island, area_weight=.2, scale_to_bounds=False); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin=island * .6, shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT')
    im = bpy.data.images.new('ao', ao_size, ao_size, float_buffer=True); sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = samples; sc.world = bpy.data.worlds.new('w'); sc.world.light_settings.distance = scale or .25; sc.render.bake.margin = 6
    for m in bpy.data.materials: m.use_nodes = True; t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = im; m.node_tree.nodes.active = t
    for k in noao: J[k].hide_render = True
    [o.select_set(k not in noao) for k, o in J.items()]; bpy.context.view_layer.objects.active = next(o for k, o in J.items() if k not in noao); bpy.ops.object.bake(type='AO', use_clear=True)
    ao = np.array(im.pixels[:], np.float32).reshape(ao_size, ao_size, 4)[::-1, :, 0]; Z = dict(V=[], T=[], uv=[], N=[], mat=[], edge=[], part=[]); n = 0; tri = {}
    for i, (k, o) in enumerate(J.items()):
        me = o.data; v = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('co', v); v = G(v.reshape(-1, 3)); f = np.empty(len(me.polygons) * 3, np.int32); me.polygons.foreach_get('vertices', f); u = np.empty(len(f) * 2, np.float32); me.uv_layers[0].data.foreach_get('uv', u); q = np.empty(len(f) * 3, np.float32); me.corner_normals.foreach_get('vector', q); m = np.empty(len(me.polygons), np.int32); me.attributes['mat'].data.foreach_get('value', m); e = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get('material_index', e)
        Z['V'].append(v); Z['T'].append(f.reshape(-1, 3) + n); Z['uv'].append(u.reshape(-1, 3, 2)); Z['N'].append(G(q.reshape(-1, 3)).reshape(-1, 3, 3)); Z['mat'].append(m); Z['edge'].append(e); Z['part'].append(np.full(len(m), i)); n += len(v); tri[k] = len(m)
    np.savez(W + name + '.npz', ao=ao, names=np.array(list(J)), **{k: np.concatenate(v) for k, v in Z.items()})
    # far version: all parts in one, thinned
    [o.select_set(False) for o in sc.objects]; C = []
    for o in J.values(): c = o.copy(); c.data = o.data.copy(); sc.collection.objects.link(c); C.append(c)
    [c.select_set(True) for c in C]; bpy.context.view_layer.objects.active = C[0]; bpy.ops.object.join(); fo = C[0]; fo.name = 'far'; m = fo.modifiers.new('d', 'DECIMATE'); m.ratio = far / sum(tri.values()); bpy.ops.object.modifier_apply(modifier='d'); J['far'] = fo; tri['far'] = sum(len(p.vertices) - 2 for p in fo.data.polygons)
    for k, o in J.items():
        p = pivots.get(k); 
        if p is not None: p = B(np.array([p], float))[0]; o.data.transform(__import__('mathutils').Matrix.Translation(-__import__('mathutils').Vector(p.tolist()))); o.location = p.tolist()
        o.data.materials.clear(); o.data.materials.append(bpy.data.materials['face']); o.data.polygons.foreach_set('material_index', [0] * len(o.data.polygons)); o.hide_render = False; o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', use_selection=True, export_tangents=True, export_materials='PLACEHOLDER', export_yup=True); print('TRIANGLES', name, tri, 'near sum', sum(tri.values()) - tri['far'])
