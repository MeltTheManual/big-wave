# Step 2: applies the shape, takes joints and weights of the MakeHuman rig, writes numbers to build/body.npz for the next steps.
import bpy, sys, os, numpy as np
H = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(H, 'build')
bpy.ops.wm.open_mainfile(filepath=OUT + '/human1.blend'); b = bpy.data.objects['Body']
from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.targetservice import TargetService
rig = HumanService.add_builtin_rig(b, 'default'); print(rig, len(rig.data.bones))
TargetService.bake_targets(b)
from bl_ext.user_default.mpfb.services.clothesservice import ClothesService
import bl_ext.user_default.mpfb.entities.clothes.mhclo as mc
def fit(path, key):                    # fits a MakeHuman part to this body, returns points, faces, uv
    M = mc.Mhclo(); M.load(path); o = M.load_mesh(bpy.context); ClothesService.fit_clothes_to_human(o, b, M); bpy.context.view_layer.update(); m = o.data
    c = np.array([o.matrix_world @ v.co for v in m.vertices]); lt = m.calc_loop_triangles(); f = np.array([t.vertices for t in m.loop_triangles], np.int32); li = np.array([t.loops for t in m.loop_triangles], np.int32); u = np.array([d.uv for d in m.uv_layers[0].data], np.float32) if m.uv_layers else np.zeros((len(m.loops), 2), np.float32)
    print(key, len(c), 'verts', len(f), 'tris', c.min(0), c.max(0)); extra[key + '_co'] = c; extra[key + '_f'] = f; extra[key + '_uv'] = u[li]
extra = {}; A = H + '/x_assets/'
fit(A + 'eyebrows/mindfront_eyebrows_03/mindfront_eyebrows_03.mhclo', 'brow'); fit(A + 'eyelashes/mindfront_eyelashes_01/mindfront_eyelashes_01.mhclo', 'lash')
if os.path.exists(A + 'eyes/high-poly/high-poly.mhclo'): fit(A + 'eyes/high-poly/high-poly.mhclo', 'eye')
if os.path.exists(A + 'teeth/teeth_base/teeth_base.mhclo'): fit(A + 'teeth/teeth_base/teeth_base.mhclo', 'teeth')
me = b.data; n = len(me.vertices); co = np.empty(n * 3); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
J = {x.name: list(rig.matrix_world @ x.head_local) for x in rig.data.bones}; J.update({x.name + ':t': list(rig.matrix_world @ x.tail_local) for x in rig.data.bones})
names = [g.name for g in b.vertex_groups]; W = np.zeros((n, len(names)), np.float32)
for v in me.vertices:
    for g in v.groups: W[v.index, g.group] = g.weight
faces = np.array([list(p.vertices) for p in me.polygons], np.int32); uv = np.empty(len(me.loops) * 2); me.uv_layers[0].data.foreach_get('uv', uv)
print('faces', faces.shape, 'mats', [m.name for m in me.materials])
np.savez_compressed(OUT + '/body.npz', co=co, faces=faces, uv=uv.reshape(-1, 2), W=W, names=np.array(names), jn=np.array(list(J)), jp=np.array(list(J.values())), **extra)
for k in ('pelvis.L', 'spine05', 'spine04', 'spine03', 'spine02', 'spine01', 'neck01', 'neck02', 'neck03', 'head', 'head:t', 'clavicle.L', 'shoulder01.L', 'upperarm01.L', 'upperarm02.L', 'lowerarm01.L', 'lowerarm02.L', 'wrist.L', 'metacarpal2.L', 'finger3-1.L', 'finger3-2.L', 'finger3-3.L', 'finger3-3.L:t', 'finger1-1.L', 'upperleg01.L', 'upperleg02.L', 'lowerleg01.L', 'foot.L', 'toe1-1.L', 'toe3-1.L', 'toe1-2.L:t', 'eye.L', 'eye.L:t', 'orbicularis03.L', 'orbicularis03.L:t', 'jaw'): print(k, np.round(J[k], 3))
