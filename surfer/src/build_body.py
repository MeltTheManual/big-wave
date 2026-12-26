# Step 4: game body: mesh, weights, textures baked from the fine sculpt (normal, occlusion). Arguments: bake size (default 4096), 'nobake' to keep the pictures.
import bpy, sys, os, numpy as np
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); OUT = H + '/build'; import sculpt as S, rigdef as R
A = sys.argv[sys.argv.index('--') + 1:]; SZ = int(A[0]) if A and A[0].isdigit() else 4096
D = np.load(OUT + '/body.npz'); co, faces, W, names, uv = D['co'], D['faces'], D['W'], list(D['names']), D['uv'].reshape(-1, 4, 2); J = dict(zip(D['jn'], D['jp'])); body = W[:, names.index('body')] > .5
keep = body[faces].all(1); idx = np.full(len(co), -1); used = np.unique(faces[keep]); idx[used] = np.arange(len(used)); c = co[used]; f = idx[faces[keep]]; fuv = uv[keep]; print('body', len(c), len(f))
e = S.adjacency(f, len(c)); mask = S.ss(1.56, 1.46, c[:, 2]) * S.ss(.03, .12, c[:, 2]); hand = np.linalg.norm(np.abs(c) * [1, 0, 0] + c * [0, 1, 1] - J['wrist.L'], axis=1); mask *= S.ss(.0, .12, hand) * (np.abs(c[:, 0]) < .53)
c1 = c + (c - S.smooth(c, e, 10)) * (mask * .55)[:, None]
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
def obj(name, co, f, uv=None):
    me = bpy.data.meshes.new(name); me.from_pydata(co.tolist(), [], f.tolist()); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    if uv is not None: me.uv_layers.new(name='UVMap').data.foreach_set('uv', np.asarray(uv, np.float32).ravel())
    return o
hi = obj('hi', c1, f, fuv); bpy.context.view_layer.objects.active = hi; hi.select_set(True); m = hi.modifiers.new('s', 'SUBSURF'); m.levels = 2; bpy.ops.object.modifier_apply(modifier='s'); me = hi.data
hc = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', hc); hc = hc.reshape(-1, 3); hf = np.empty(len(me.loops), np.int32); me.loops.foreach_get('vertex_index', hf); hf = hf.reshape(-1, 4); hn = S.normals(hc, hf)
hc = (hc + hn * (S.relief(hc, hn) * .82 + S.limb_relief(hc, hn, J) * .7)[:, None]) * S.SCALE; me.vertices.foreach_set('co', hc.ravel()); me.update()
WB = R.weights(W[used], names, H + '/x_mpfb/data/rigs/standard/rig.default.json', e, None); print('weights', WB.shape, 'empty', (WB.sum(1) < .5).sum())
lo = obj('body', c1, f, fuv); bpy.context.view_layer.objects.active = lo                    # no polygon edges in close views: one subdivision, Godot makes the lower levels
for i, b in enumerate(R.BONES):
    g = lo.vertex_groups.new(name=b)
    for v in np.nonzero(WB[:, i] > 1e-4)[0]: g.add([int(v)], float(WB[v, i]), 'REPLACE')
bpy.ops.object.select_all(action='DESELECT'); lo.select_set(True); m = lo.modifiers.new('s', 'SUBSURF'); m.levels = 1; bpy.ops.object.modifier_apply(modifier='s'); q = lo.data; low = np.empty(len(q.vertices) * 3); q.vertices.foreach_get('co', low); low = low.reshape(-1, 3); lf = np.empty(len(q.loops), np.int32); q.loops.foreach_get('vertex_index', lf); lf = lf.reshape(-1, 4); f = lf
WB = np.zeros((len(low), len(R.BONES)))
for v in q.vertices:
    for g in v.groups: WB[v.index, g.group] = g.weight
WB = R.top4(WB); ln = S.normals(low, lf); low = (low + ln * (S.relief(low, ln) * .82 + S.limb_relief(low, ln, J) * .7)[:, None]) * S.SCALE; q.vertices.foreach_set('co', low.ravel()); q.update()
bpy.context.view_layer.objects.active = lo; bpy.ops.object.select_all(action='DESELECT'); lo.select_set(True); t = lo.modifiers.new('t', 'TRIANGULATE'); bpy.ops.object.modifier_apply(modifier='t'); lm = lo.data; print('tris', len(lm.polygons))
tf = np.empty(len(lm.loops), np.int32); lm.loops.foreach_get('vertex_index', tf); tuv = np.empty(len(lm.loops) * 2, np.float32); lm.uv_layers[0].data.foreach_get('uv', tuv)
np.savez_compressed(OUT + '/low.npz', co=low, f=tf.reshape(-1, 3), uv=tuv.reshape(-1, 3, 2), W=WB, jn=np.array(list(R.joints(J))), jp=np.array(list(R.joints(J).values())), hi=hc.astype(np.float32), quads=f, nr=S.normals(low, f))
if 'nobake' not in A:
    s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'; s.render.bake.use_selected_to_active = True; s.render.bake.cage_extrusion = .012; s.render.bake.max_ray_distance = .03; s.render.bake.margin = 16
    mt = bpy.data.materials.new('m'); mt.use_nodes = True; lm.materials.append(mt); node = mt.node_tree.nodes.new('ShaderNodeTexImage'); mt.node_tree.nodes.active = node; hm = bpy.data.materials.new('h'); me.materials.append(hm)
    for kind, name, size, smp in (('NORMAL', 'bake_nrm', SZ, 2), ('AO', 'bake_ao', SZ // 4, 48)):
        im = bpy.data.images.new(name, size, size, float_buffer=False, is_data=True); node.image = im; s.cycles.samples = smp; bpy.ops.object.select_all(action='DESELECT'); hi.select_set(True); lo.select_set(True); bpy.context.view_layer.objects.active = lo; s.world = s.world or bpy.data.worlds.new('w'); s.world.light_settings.distance = .25
        bpy.ops.object.bake(type=kind); im.filepath_raw = OUT + '/' + name + '.png'; im.file_format = 'PNG'; im.save(); bpy.data.images.remove(im); print('baked', name)
