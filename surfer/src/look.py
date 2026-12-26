# Helper for preview pictures: soft sun and sky, Cycles on the CPU or Eevee. Used by the build scripts only.
import bpy, math, os
from mathutils import Vector
def setup(res=(900, 900), samples=24, engine='BLENDER_EEVEE'):
    s = bpy.context.scene; s.render.engine = engine; s.render.resolution_x, s.render.resolution_y = res; s.render.film_transparent = False
    if engine == 'CYCLES': s.cycles.samples = samples; s.cycles.use_denoising = True; s.cycles.device = 'CPU'
    if not s.world: s.world = bpy.data.worlds.new('W')
    s.world.use_nodes = True; bg = s.world.node_tree.nodes.get('Background'); 
    if bg: bg.inputs[0].default_value = (0.5, 0.62, 0.8, 1); bg.inputs[1].default_value = 0.5
    s.view_settings.view_transform = 'AgX'
    for n, d, e, c in (('Key', (-0.5, -0.8, 0.6), 3.2, (1, .93, .84)), ('Rim', (0.6, 0.9, 0.5), 2.0, (1, .85, .7))):
        if n in bpy.data.objects: continue
        l = bpy.data.lights.new(n, 'SUN'); l.energy = e; l.color = c; l.angle = 0.05; o = bpy.data.objects.new(n, l); s.collection.objects.link(o); o.rotation_euler = Vector(d).to_track_quat('Z', 'Y').to_euler()
def shot(path, eye, target, lens=50):
    s = bpy.context.scene; c = bpy.data.objects.get('PCam') or bpy.data.objects.new('PCam', bpy.data.cameras.new('PCam'))
    if c.name not in s.collection.objects: s.collection.objects.link(c)
    c.data.lens = lens; c.data.clip_start = 0.01; c.location = eye; c.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat('-Z', 'Y').to_euler(); s.camera = c; s.render.filepath = path; bpy.ops.render.render(write_still=True)
