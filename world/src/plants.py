"""PLANTS (Blender): own coconut palms and free trees (Poly Haven, CC0) as pictures: colour x occlusion + alpha, and normals seen from the camera.
Atlas 4 x 4 cells of 512: 0-4 palms, 5-12 trees, 13-15 bushes. Every plant stands on the lower edge of its cell; work/plants.json has the sizes in metres."""
import bpy, math, random, json, os, sys
from mathutils import Vector, Matrix
H = os.path.dirname(os.path.abspath(__file__)); W = H + '/work/plants'; os.makedirs(W, exist_ok=True); MOD = H + '/dl/mod'; args = sys.argv[sys.argv.index('--') + 1:]; only = [int(a) for a in args[0].split(',')] if args else range(16); RES = 512
def clean(): bpy.ops.wm.read_factory_settings(use_empty=True)
def setup():
    s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'; s.cycles.samples = 24; s.cycles.use_denoising = False; s.render.film_transparent = True; s.view_settings.view_transform = 'Raw'; s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'; s.render.image_settings.color_depth = '16'; s.render.resolution_x = s.render.resolution_y = RES; s.cycles.max_bounces = 0; s.cycles.transparent_max_bounces = 24; s.render.threads_mode = 'FIXED'; s.render.threads = 2; s.cycles.filter_width = 1.1
def mat(name, col, var=.25):
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree; b = n.nodes['Principled BSDF'] if 'Principled BSDF' in n.nodes else n.nodes.new('ShaderNodeBsdfPrincipled'); a = n.nodes.new('ShaderNodeAttribute'); a.attribute_name = 'col'; n.links.new(a.outputs['Color'], b.inputs['Base Color']); return m
def meshobj(name, V, F, C, m):
    me = bpy.data.meshes.new(name); me.from_pydata(V, [], F); a = me.color_attributes.new('col', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', [x for c in C for x in (*c, 1.)]); o = bpy.data.objects.new(name, me); me.materials.append(m); bpy.context.collection.objects.link(o); return o
def palm(seed):
    R = random.Random(seed); V, F, C = [], [], []; hgt = R.uniform(9, 14.5); lean = R.uniform(.5, 3.4) * R.choice((-1, 1)); sway = R.uniform(-1.2, 1.2); P = lambda t: Vector((lean * t ** 1.7 + .5 * sway * math.sin(t * 3.1), .3 * math.sin(t * 2.2), hgt * t)); N = 90; K = 9
    for i in range(N + 1):
        t = i / N; c = P(t); r = (.17 - .075 * t + .12 * math.exp(-t * 16)) * (1 + .10 * (i % 2)); g = R.uniform(.8, 1.15) * (1 - .15 * (i % 2)); 
        for k in range(K): a = k / K * 6.2832; V.append(c + Vector((math.cos(a) * r, math.sin(a) * r, 0))); C.append((.20 * g, .165 * g, .125 * g))
    for i in range(N):
        for k in range(K): a = i * K + k; b = i * K + (k + 1) % K; F.append((a, b, b + K, a + K))
    top = P(1.); nf = R.randint(24, 31)
    for f in range(nf):
        q = f / nf; az = f * 2.39996 + R.uniform(-.2, .2); el = math.radians(82 - 118 * q ** .85 + R.uniform(-8, 8)); L = R.uniform(3.7, 4.8) * (1 - .12 * q); dead = q > .9 and R.random() < .75; d = Vector((math.cos(az) * math.cos(el), math.sin(az) * math.cos(el), math.sin(el))); p = top.copy(); n = 46; droop = (.030 + .022 * R.random()) * (1.6 if dead else 1); tw = R.uniform(-.5, .5); base = Vector((.075, .125, .022)) if not dead else Vector((.23, .15, .07)); base = base * R.uniform(.8, 1.25) * (1.15 - .25 * q); young = max(0, 1 - q * 4); base = base.lerp(Vector((.13, .17, .03)), .5 * young); prev = None
        for i in range(n):
            t = i / (n - 1); d = (d + Vector((0, 0, -droop * (.35 + 1.5 * t)))).normalized(); p = p + d * (L / n); side = d.cross(Vector((0, 0, 1))); side = side.normalized() if side.length > 1e-3 else Vector((1, 0, 0)); up = side.cross(d).normalized(); side = (Matrix.Rotation(tw * t, 3, d) @ side); up = side.cross(d).normalized(); w = .035 * (1 - .8 * t); s = len(V); V += [p - side * w, p + side * w, p + up * w]; C += [(.17, .17, .06)] * 3
            if prev is not None: F.extend([(prev, s, s + 2, prev + 2), (prev + 1, prev + 2, s + 2, s + 1), (prev, prev + 1, s + 1, s)])
            prev = s
            if t < .13: continue
            ll = 1.02 * math.sin(math.pi * min(1, .16 + .80 * t)) ** .7 * (1 - .25 * t)
            for sg in (-1, 1):
                for h in (0, .5):
                    if R.random() < .05: continue
                    o = p + d * (L / n * h); ld = (side * sg * .86 + d * (.42 + .5 * t) + up * (.20 - .1 * q) + Vector((R.uniform(-.1, .1), R.uniform(-.1, .1), R.uniform(-.1, .1)))).normalized(); lw = .038 * R.uniform(.8, 1.2); c = base * R.uniform(.75, 1.3); pr = None; pt = o.copy()
                    for k in range(4):
                        u = k / 3; ww = lw * (1 - .92 * u ** 2); x = ld.cross(up).normalized(); s2 = len(V); V += [pt - x * ww, pt + x * ww]; cc = c * (.9 + .3 * u); C += [tuple(cc), tuple(cc)]
                        if pr is not None: F.append((pr, pr + 1, s2 + 1, s2))
                        pr = s2; ld = (ld + Vector((0, 0, -.34 - .3 * q))).normalized(); pt = pt + ld * (ll / 3)
    for k in range(R.randint(6, 11)):   # coconuts
        a = k * 2.1; c = top + Vector((math.cos(a) * .27, math.sin(a) * .27, -.3 - .12 * (k % 3))); s = len(V); r = .13
        for i in range(5):
            for j in range(7): th = i / 4 * math.pi; ph = j / 7 * 6.2832; V.append(c + Vector((math.sin(th) * math.cos(ph), math.sin(th) * math.sin(ph), 1.2 * math.cos(th))) * r); C.append((.13, .12, .035))
        for i in range(4):
            for j in range(7): F.append((s + i * 7 + j, s + i * 7 + (j + 1) % 7, s + i * 7 + 7 + (j + 1) % 7, s + i * 7 + 7 + j))
    return meshobj('palm', V, F, C, mat('p', None))
def dense(seed, w, h, nb, leaf, col, trunk):   # closed round crown: blobs of leaves on an ellipsoid
    R = random.Random(seed); V, F, C = [], [], []; hb = h * trunk; ch = h - hb; col = Vector(col); B = []
    for i in range(nb):
        a = i * 2.39996 + R.uniform(-.3, .3); u = (i + .5) / nb; z = .02 + .98 * u; r = math.sqrt(max(0, 1 - z * z)) if z > .25 else .97 - .3 * (.25 - z); k = R.uniform(.50, 1.12); B.append((Vector((math.cos(a) * r * w / 2 * .84 * k, math.sin(a) * r * w / 2 * .84 * k, hb + ch * (.10 + .74 * z * k))), R.choice((.07, .10, .13, .17)) * w * R.uniform(.85, 1.15) * (.8 if z > .8 else 1), R.uniform(.72, 1.28)))
    for c, r, tint in B:
        for j in range(int(1500 * (r / (.17 * w)) ** 2)):
            d = Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(.35, 1))).normalized(); q = c + Vector((d.x * r, d.y * r, d.z * r * .78)) * R.uniform(.72, 1.05); n = (d + Vector((R.uniform(-.6, .6), R.uniform(-.6, .6), R.uniform(0, .9)))).normalized(); t = n.cross(Vector((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-1, 1)))).normalized(); b = n.cross(t); s = leaf * R.uniform(.7, 1.3); e = len(V); V += [q - t * s, q - b * s * .42, q + t * s, q + b * s * .42]; F.append((e, e + 1, e + 2, e + 3)); g = tint * R.uniform(.7, 1.35) * (.55 + .5 * (d.z * .5 + .5)); y = R.random() < .04; cc = (col * g) if not y else Vector((.22, .19, .04)) * g; C += [tuple(cc)] * 4
    if trunk > .05:
        for k in range(5):
            a = k * 1.26 + R.random(); top = Vector((math.cos(a) * w * .22, math.sin(a) * w * .22, hb + ch * .45)); e = len(V); r = w * .018
            for j in range(9):
                t = j / 8; c = Vector((top.x * t ** 1.5, top.y * t ** 1.5, top.z * t))
                for m in range(6): an = m * 1.0472; V.append(c + Vector((math.cos(an), math.sin(an), 0)) * r * (1.3 - .7 * t)); C.append((.12, .10, .075))
            for j in range(8):
                for m in range(6): F.append((e + j * 6 + m, e + j * 6 + (m + 1) % 6, e + j * 6 + 6 + (m + 1) % 6, e + j * 6 + 6 + m))
    return meshobj('dense', V, F, C, mat('d', None))
def wild(seed, w, h, trunk, nc, leaf, col, form, bare=0.):
    """tropical tree or thicket: many flat leaf clusters of very different size at the ends of real branches, with holes and a broken outline"""
    R = random.Random(seed); V, F, C = [], [], []; hb = h * trunk; col = Vector(col); ph = [R.uniform(0, 6.3) for _ in range(6)]; B = []
    top = lambda x, y: .62 + .20 * math.sin(x * 4.1 / w * 2 + ph[0]) + .15 * math.sin(x * 9.3 / w * 2 + ph[1] + y) + .10 * math.sin(x * 17 / w * 2 + ph[2])      # uneven roof of a thicket
    for i in range(nc):
        a = R.uniform(0, 6.283); q = math.sqrt(R.random()); x, y = math.cos(a) * q * w / 2, math.sin(a) * q * w / 2
        if form == 'thicket': t = max(.12, top(x, y) * (1 - .55 * (2 * abs(x) / w) ** 3)); z = h * t * R.uniform(.25, 1.) ** .55
        elif form == 'umbrella': z = hb + (h - hb) * (.35 + .5 * (1 - q * q) + R.uniform(-.28, .18)); x += .10 * w * math.sin(ph[3])
        elif form == 'column': u = R.random() ** 1.1; g = (1 - u) ** .6 * (.75 + .25 * math.sin(u * 13 + ph[4] + a)); x *= g; y *= g; z = hb + (h - hb) * u
        else: u = R.random(); g = math.sin(math.pi * (.18 + .74 * u)) * (.7 + .3 * math.sin(a * 2 + ph[4]) + .15 * math.sin(a * 3 + u * 5 + ph[5])); x *= g; y *= g; z = hb + (h - hb) * u
        B.append((Vector((x, y, z)), min(w, h) * R.choice((.05, .065, .08, .11, .15)) * R.uniform(.8, 1.25) * (.8 if form == 'column' else 1), R.uniform(.62, 1.35)))
    for c, r, tint in B:
        n = int(34 * (r / leaf) ** 1.45) + 22
        for j in range(n):
            d = Vector((R.gauss(0, .62), R.gauss(0, .62), R.gauss(.05, .52))); q = c + d * r; nn = Vector((R.uniform(-1, 1), R.uniform(-1, 1), .8)).normalized(); t = nn.cross(Vector((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-.3, .3)))).normalized(); b = nn.cross(t); s = leaf * R.uniform(.6, 1.35); e = len(V); V += [q - t * s, q - b * s * .5, q + t * s, q + b * s * .5]; F.append((e, e + 1, e + 2, e + 3)); g = tint * R.uniform(.7, 1.3) * (.75 + .35 * max(-1, min(1, d.z / .4))); C += [tuple(col * g)] * 4
    if form != 'thicket':
        limbs = [Vector((0, 0, hb))] + [b[0] for b in R.sample(B, min(len(B), 11))]; rad = max(w, h) * .0085
        for k, e_ in enumerate(limbs):
            st = Vector((0, 0, 0)) if k == 0 else Vector((0, 0, max(hb, h * .25) * R.uniform(.72, 1))); r0 = rad * (1.5 if k == 0 else .75); e = len(V); bend = Vector((R.uniform(-1, 1), R.uniform(-1, 1), 0)) * h * .03
            for j in range(8):
                t = j / 7; c = st.lerp(e_, t) + bend * math.sin(t * 3.14) + (Vector((0, 0, -.10 * h * math.sin(t * 3.14))) if k else Vector())
                for m in range(6): an = m * 1.0472; V.append(c + Vector((math.cos(an), math.sin(an), 0)) * r0 * (1.25 - .75 * t)); C.append((.085, .074, .060))
            for j in range(7):
                for m in range(6): F.append((e + j * 6 + m, e + j * 6 + (m + 1) % 6, e + j * 6 + 6 + (m + 1) % 6, e + j * 6 + 6 + m))
    return meshobj('wild', V, F, C, mat('w', None))
WILD = {16: (21, 15, 20, .58, 46, .24, (.046, .066, .026), 'umbrella'), 17: (22, 27, 12, 0, 260, .27, (.036, .058, .024), 'thicket'), 18: (23, 9, 14, .22, 90, .19, (.030, .052, .024), 'oval'), 19: (24, 14, 10, .06, 130, .20, (.040, .062, .024), 'oval'), 20: (25, 11, 4.2, 0, 150, .12, (.042, .060, .027), 'thicket'), 21: (26, 7, 1.7, 0, 110, .075, (.050, .074, .034), 'thicket'), 22: (27, 8.5, 17, .08, 190, .13, (.034, .050, .028), 'column')}
DENSE = {10: (5, 11, 8.6, 64, .13, (.050, .090, .020), .16), 13: (6, 9.5, 10.5, 62, .14, (.095, .125, .055), .18), 14: (7, 6.2, 4.4, 60, .08, (.060, .088, .024), 0), 15: (8, 3.6, 1.9, 50, .055, (.075, .125, .030), 0)}
def load(n, rot):
    bpy.ops.import_scene.gltf(filepath=f'{MOD}/{n}/{n}.gltf'); ob = [o for o in bpy.context.scene.objects if o.type == 'MESH']; e = bpy.data.objects.new('root', None); bpy.context.collection.objects.link(e)
    for o in ob:
        if o.parent is None: o.parent = e
    e.rotation_euler = (0, 0, rot); bpy.context.view_layer.update(); return ob
def swap(kind):    # every material gives its colour x occlusion, or its normal, as pure light
    for m in bpy.data.materials:
        if not m.node_tree: continue
        n = m.node_tree; b = next((x for x in n.nodes if x.type == 'BSDF_PRINCIPLED'), None); out = next((x for x in n.nodes if x.type == 'OUTPUT_MATERIAL'), None)
        if not b or not out: continue
        e = n.nodes.get('EM') or n.nodes.new('ShaderNodeEmission'); e.name = 'EM'; N = n.nodes.new
        if kind == 'c':
            ao = N('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value = 1.6; ao.samples = 6; mx = N('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'; mx.inputs[0].default_value = 1.; i = b.inputs['Base Color']
            if i.is_linked: n.links.new(i.links[0].from_socket, mx.inputs[6])
            else: mx.inputs[6].default_value = i.default_value
            pw = N('ShaderNodeMath'); pw.operation = 'MULTIPLY_ADD'; pw.inputs[1].default_value = .8; pw.inputs[2].default_value = .2; n.links.new(ao.outputs['AO'], pw.inputs[0]); n.links.new(pw.outputs[0], mx.inputs[7]); src = mx.outputs[2]
        else:
            g = N('ShaderNodeNewGeometry'); vt = N('ShaderNodeVectorTransform'); vt.vector_type = 'NORMAL'; vt.convert_from = 'WORLD'; vt.convert_to = 'CAMERA'; n.links.new(g.outputs['Normal'], vt.inputs[0]); ma = N('ShaderNodeVectorMath'); ma.operation = 'MULTIPLY_ADD'; ma.inputs[1].default_value = (.5, .5, -.5); ma.inputs[2].default_value = (.5, .5, .5); n.links.new(vt.outputs[0], ma.inputs[0]); src = ma.outputs[0]
        for l in list(e.inputs['Color'].links): n.links.remove(l)
        n.links.new(src, e.inputs['Color']); al = b.inputs['Alpha']
        if al.is_linked:
            t = n.nodes.get('TR') or N('ShaderNodeBsdfTransparent'); t.name = 'TR'; s = n.nodes.get('MS') or N('ShaderNodeMixShader'); s.name = 'MS'; n.links.new(al.links[0].from_socket, s.inputs[0]); n.links.new(t.outputs[0], s.inputs[1]); n.links.new(e.outputs[0], s.inputs[2]); n.links.new(s.outputs[0], out.inputs['Surface'])
        else: n.links.new(e.outputs[0], out.inputs['Surface'])
def shoot(i, ob):
    dg = bpy.context.evaluated_depsgraph_get(); lo = Vector((1e9,) * 3); hi = -lo
    for o in ob:
        for c in o.bound_box: w = o.matrix_world @ Vector(c); lo = Vector(map(min, lo, w)); hi = Vector(map(max, hi, w))
    size = max(hi.x - lo.x, hi.z - lo.z) * 1.03; cx = (lo.x + hi.x) / 2; cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = size; cam.clip_end = 500; o = bpy.data.objects.new('c', cam); bpy.context.collection.objects.link(o); s = bpy.context.scene; s.camera = o; o.location = (cx, lo.y - 60, lo.z + size * .5 * .985); o.rotation_euler = (math.radians(90), 0, 0)
    for k in 'cn': swap(k); s.render.filepath = f'{W}/{i}_{k}.png'; s.cycles.samples = 24 if k == 'c' else 12; bpy.ops.render.render(write_still=True)
    json.dump({'size': size, 'width': hi.x - lo.x, 'height': hi.z - lo.z}, open(f'{W}/{i}.json', 'w')); print('PLANT', i, 'size %.2f' % size, 'polys', sum(len(x.data.polygons) for x in ob if x.type == 'MESH'), flush=True)
TREES = {5: ('jacaranda_tree', 0), 6: ('jacaranda_tree', 2.1), 7: ('island_tree_02', 0), 8: ('island_tree_02', 1.7), 9: ('island_tree_01', .5), 11: ('searsia_burchellii', 0), 12: ('searsia_burchellii', 2.)}
for i in only:
    clean(); setup()
    try: shoot(i, [palm(11 + i * 7)] if i < 5 else [wild(*WILD[i])] if i in WILD else [dense(*DENSE[i])] if i in DENSE else load(*TREES[i]))
    except Exception as e: print('FAIL', i, repr(e), flush=True)
