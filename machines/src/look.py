"""Quick grey pictures of a mesh or a GLB in Blender (Eevee). run.py blender machines/src/look.py <npz or glb> <out name> [view,view..]"""
import bpy, sys, os, math, numpy as np
from mathutils import Vector
H = os.path.dirname(os.path.abspath(__file__)); a = sys.argv[sys.argv.index('--') + 1:]; bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene
VIEWS = {'top': ((0, 62, -.01), (0, 0, 0), 50), 'under': ((0, -62, -.01), (0, 0, 0), 50), 'front': ((0, 3, 60), (0, 0, 0), 50), 'side': ((60, 6, 0), (0, 0, -8), 50), 'three': ((26, 14, 34), (0, 0, 1), 50), 'low': ((14, -14, 30), (0, 0, 3), 50), 'face': ((7, 3, 24), (0, 0, 8), 50), 'eye': ((12.5, 1.6, 12), (5, .4, 8), 50), 'back': ((-18, 13, -32), (0, 0, -4), 50), 'belly': ((5, -17, 10), (0, 0, 2), 40)}
if a[0].endswith('.npz'):
    d = np.load(a[0]); V = d['V']; Q = d['Q']; me = bpy.data.meshes.new('m'); me.from_pydata(np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1).tolist(), [], Q.tolist()); o = bpy.data.objects.new('m', me); s.collection.objects.link(o); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
else: bpy.ops.import_scene.gltf(filepath=a[0])
m = bpy.data.materials.new('g'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (.28, .30, .33, 1); b.inputs['Roughness'].default_value = .42
for o in s.objects:
    if o.type == 'MESH': o.data.materials.clear(); o.data.materials.append(m)
s.render.engine = 'BLENDER_EEVEE'; s.render.resolution_x, s.render.resolution_y = 960, 600; w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; bg = w.node_tree.nodes.get('Background') or w.node_tree.nodes.new('ShaderNodeBackground'); bg.inputs[0].default_value = (.35, .5, .6, 1); bg.inputs[1].default_value = .6
for d, e in (((-.4, .5, -.7), 3.), ((.6, -.4, .5), 1.2)): l = bpy.data.lights.new('s', 'SUN'); l.energy = e; l.angle = .1; o = bpy.data.objects.new('s', l); s.collection.objects.link(o); o.rotation_euler = Vector(d).to_track_quat('-Z', 'Y').to_euler()
c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); s.collection.objects.link(c); s.camera = c; g = lambda p: Vector((p[0], -p[2], p[1])); c.data.clip_end = 500
for n in (a[2] if len(a) > 2 else 'top,under,front,side,three,low,face,eye').split(','):
    e, t, L = VIEWS[n] if n in VIEWS else [tuple(map(float, k.split(':'))) for k in n.split('_')[:2]] + [50]; c.location = g(e); c.rotation_euler = (g(t) - g(e)).to_track_quat('-Z', 'Y').to_euler(); c.data.lens = L; s.render.filepath = f'{H}/work/{a[1]}_{n if n in VIEWS else "x"}.png'; bpy.ops.render.render(write_still=True)
