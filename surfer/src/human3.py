# Preview of the sculpt: smooth shaded clay from several sides. Arguments: none
import bpy, sys, os, numpy as np
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); OUT = H + '/build'; import look, sculpt as S
D = np.load(OUT + '/body.npz', allow_pickle=False); co, faces, W, names = D['co'], D['faces'], D['W'], list(D['names']); J = dict(zip(D['jn'], D['jp'])); body = W[:, names.index('body')] > .5
bf = faces[body[faces].all(1)]; idx = np.full(len(co), -1); used = np.unique(bf); idx[used] = np.arange(len(used)); c = co[used]; f = idx[bf]; print(len(used), len(f))
e = S.adjacency(f, len(c)); mask = S.ss(1.56, 1.46, c[:, 2]) * S.ss(.03, .12, c[:, 2]); hand = np.linalg.norm(np.abs(c) * [1, 0, 0] + c * [0, 1, 1] - J['wrist.L'], axis=1); mask *= S.ss(.0, .12, hand) * (np.abs(c[:, 0]) < .53)
c1 = c + (c - S.smooth(c, e, 10)) * (mask * .55)[:, None]
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
me = bpy.data.meshes.new('b'); me.from_pydata(c1.tolist(), [], f.tolist()); o = bpy.data.objects.new('b', me); bpy.context.scene.collection.objects.link(o)
for p in me.polygons: p.use_smooth = True
m = o.modifiers.new('s', 'SUBSURF'); m.levels = 2; bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier='s'); me = o.data
hc = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', hc); hc = hc.reshape(-1, 3); hf = np.array([list(p.vertices) for p in me.polygons]); hn = S.normals(hc, hf); hc = hc + hn * (S.relief(hc, hn) + S.limb_relief(hc, hn, J))[:, None]; me.vertices.foreach_set('co', hc.ravel()); me.update()
mt = bpy.data.materials.new('p'); mt.use_nodes = True; bs = mt.node_tree.nodes['Principled BSDF']; bs.inputs['Base Color'].default_value = (.5, .3, .19, 1); bs.inputs['Roughness'].default_value = .45; me.materials.append(mt)
look.setup((700, 1000)); bpy.data.objects['Key'].rotation_euler = (1.0, 0, -1.1); bpy.data.lights['Key'].energy = 4
look.shot(OUT + '/a0.png', (0, -3.6, 1.25), (0, 0, 1.22), 90); look.shot(OUT + '/a1.png', (0, 3.6, 1.25), (0, 0, 1.22), 90); look.shot(OUT + '/a2.png', (-2.6, -2.6, 1.0), (0, 0, .92), 72)
