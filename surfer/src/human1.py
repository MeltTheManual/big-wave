# Step 1: body shape with MPFB (CC0 character). Writes build/human1.blend and preview pictures. Run: run.py blender surfer/src/human1.py
import bpy, sys, os
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); OUT = os.path.join(H, 'build'); os.makedirs(OUT, exist_ok=True)
import look
from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.targetservice import TargetService
bpy.ops.wm.read_factory_settings(use_empty=True) if False else [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]
m = TargetService.get_default_macro_info_dict(); print(m)
m.update(gender=1.0, age=0.5, muscle=0.84, weight=0.36, proportions=0.85, height=0.56, cupsize=0.5, firmness=0.5); m['race'] = dict(asian=0.0, caucasian=1.0, african=0.0)
b = HumanService.create_human(macro_detail_dict=m); b.name = 'Body'
T = {'torso/torso-vshape-incr': .35, 'torso/torso-muscle-dorsi-incr': .35, 'torso/torso-muscle-pectoral-incr': .25, 'stomach/stomach-tone-incr': .8, 'head/head-oval': .25, 'chin/chin-width-incr': .25, 'chin/chin-bones-incr': .35, 'chin/chin-prominent-incr': .15, 'cheek/l-cheek-bones-incr': .3, 'cheek/r-cheek-bones-incr': .3, 'cheek/l-cheek-volume-decr': .25, 'cheek/r-cheek-volume-decr': .25,
     'neck/neck-scale-horiz-incr': .2, 'nose/nose-width2-decr': .15, 'eyes/l-eye-height2-decr': .12, 'eyes/r-eye-height2-decr': .12, 'legs/l-lowerleg-muscle-incr': .3, 'legs/r-lowerleg-muscle-incr': .3, 'arms/l-upperarm-shoulder-muscle-incr': .2, 'arms/r-upperarm-shoulder-muscle-incr': .2}
for k, v in T.items():
    p = os.path.join(H, 'x_mpfb', 'data', 'targets', k + '.target.gz')
    if not os.path.exists(p): print('MISSING', k); continue
    TargetService.load_target(b, p, weight=v, name=k.split('/')[1])
bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get(); e = b.evaluated_get(dg).to_mesh(); zs = [v.co.z for v in e.vertices]; print('verts', len(b.data.vertices), 'visible', len(e.vertices), 'height', min(zs), max(zs)); print([g.name for g in b.vertex_groups][:400]); print([u.name for u in b.data.uv_layers])
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'human1.blend'))
for p in b.data.polygons: p.use_smooth = True
s = b.modifiers.new('sub', 'SUBSURF'); s.levels = s.render_levels = 1
mt = bpy.data.materials.new('p'); mt.use_nodes = True; bs = mt.node_tree.nodes['Principled BSDF']; bs.inputs['Base Color'].default_value = (.55, .32, .2, 1); bs.inputs['Roughness'].default_value = .5; b.data.materials.clear(); b.data.materials.append(mt)
look.setup((700, 1000))
look.shot(OUT + '/h1_front.png', (0, -4.4, 1.0), (0, 0, .92), 70); look.shot(OUT + '/h1_back.png', (1.2, 4.2, 1.2), (0, 0, .92), 70); look.shot(OUT + '/h1_face.png', (-.35, -.95, 1.68), (0, 0, 1.64), 75)
