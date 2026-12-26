# Board mesh: hull with rail and concave, three fins with a real profile, traction pad in three pieces with kick, leash plug. Writes surfer/model/board.glb
import bpy, bmesh, sys, os, numpy as np
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); import board_def as B; OUT = os.path.dirname(H) + '/model/'; os.makedirs(OUT, exist_ok=True)
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
V, F, U, M = [], [], [], []
def grid(P, UV, mat, flip=False):
    n0 = len(V); a, b = P.shape[:2]; V.extend(P.reshape(-1, 3).tolist())
    for i in range(a - 1):
        for j in range(b - 1):
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; q = q[::-1] if flip else q; F.append([n0 + i * b + j for i, j in q]); U.append([UV[i, j].tolist() for i, j in q]); M.append(mat)
vv = lambda z: (np.asarray(z) / B.VSPAN + 1) / 2
# hull
NS, NA = 116, 22; t = np.linspace(-1, 1, NS); S = np.sign(t) * (1 - (1 - np.abs(t)) ** 1.35)
for deck, u0 in ((True, 0.), (False, .30)):
    P, Q = np.zeros((NS, 2 * NA + 1, 3)), np.zeros((NS, 2 * NA + 1, 2)); k = np.linspace(0, 1, 2 * NA + 1); k = .5 - .5 * np.cos(np.pi * k) * (1 - .22 * np.sin(np.pi * k) ** 2)
    for i, s in enumerate(S):
        x, y, L = B.section(s, 400, deck); l = k * L[-1]; P[i, :, 0] = np.interp(l, L, x); P[i, :, 1] = np.interp(l, L, y); P[i, :, 2] = s * B.HALF; Q[i, :, 0] = u0 + .30 * B.u_of(l, L[-1]); Q[i, :, 1] = vv(s * B.HALF)
    grid(P, Q, 0, not deck)
# end caps are closed by welding (nose) and a flat tail block
def tail_cap():
    x, y, L = B.section(-1, 60, True); x2, y2, _ = B.section(-1, 60, False); P = np.stack([np.stack([x, y, 0 * x - B.HALF], 1), np.stack([x2, y2, 0 * x - B.HALF], 1)]); Q = np.zeros((2, 60, 2)); Q[..., 0] = .30 * B.u_of(L, L[-1]); Q[..., 1] = vv(-B.HALF) - .002; grid(P, Q, 0, True)
tail_cap()
# fins: toe-in, cant, rake, foil
def fin(x, z, h, base, toe, cant):
    s = z / B.HALF; y0 = float(B.bottom_y(s)) + .006; nu, nv = 14, 15; rows, uv = [], []
    for i in range(nu + 1):
        u = i / nu; le = base * .5 - .115 * u ** 1.5 - .012 * u; te = -base * .5 - .030 * np.sin(u * 2.6) - .038 * u ** 3; r, q = [], []
        for j in range(2 * nv):
            a = np.pi * 2 * j / (2 * nv); c = .5 + .5 * np.cos(a); zz = te + (le - te) * c; th = .0046 * np.sin(np.pi * c ** .62) * (1 - .55 * u) * (1 if a < np.pi else -1) * (1 if i < nu else .1); fil = .006 * np.exp(-u * h / .006) * np.sin(np.pi * c) * (1 if a < np.pi else -1); lx = th + fil + u * h * np.sin(cant); ly = -u * h * np.cos(cant)
            r.append([x + lx * np.cos(toe) + zz * np.sin(toe), y0 + ly, z - lx * np.sin(toe) + zz * np.cos(toe)]); q.append([.85 + .14 * c, .02 + .44 * (1 - u)])
        rows.append(r + r[:1]); uv.append(q + q[:1])
    P = np.array(rows); grid(P, np.array(uv), 0, True); tip = P[-1].mean(0); grid(np.stack([P[-1], np.repeat(tip[None], P.shape[1], 0)]), np.stack([np.array(uv[-1])] * 2), 0, True)
fin(0, -.810, .110, .108, 0, 0); fin(.128, -.635, .114, .114, -.055, .11); fin(-.128, -.635, .114, .114, .055, -.11)
# pad
def pad_h(x, z): kick = np.clip((z + .775) / (-.840 + .775), 0, 1); return .0045 + .020 * kick * kick * (3 - 2 * kick) + .0022 * np.exp(-(x / .018) ** 2) * np.clip((-.50 - z) / .05, 0, 1)
def pad(x0f, x1f):
    nz, nx = 44, 13; z = np.linspace(B.PAD_Z0, B.PAD_Z1, nz); P, Q = np.zeros((nz + 2, nx + 2, 3)), np.zeros((nz + 2, nx + 2, 2)); inn = .0016
    for i in range(nz + 2):
        zi = z[np.clip(i - 1, 0, nz - 1)]; rimz = i in (0, nz + 1); a, b = x0f(zi), x1f(zi)
        for j in range(nx + 2):
            rim = rimz or j in (0, nx + 1); xx = a + (b - a) * np.clip(j - 1, 0, nx - 1) / (nx - 1); d = min(xx - a, b - xx, zi - B.PAD_Z1, B.PAD_Z0 - zi) if not rim else 0; hh = 0 if rim else pad_h(xx, zi) - (.0014 if d < 1e-6 else 0)
            dx = (inn if j == 0 else -inn if j == nx + 1 else 0); P[i, j] = [xx - dx, float(B.deck_base(xx, zi)) + hh - (.005 if rim else 0), zi + (inn if i == 0 else -inn if i == nz + 1 else 0)]; Q[i, j] = [.62 + .20 * (xx + .17) / .34, vv(zi)]
    grid(P, Q, 0, True)
w = lambda z: np.minimum(.126, B.half_width(z / B.HALF) - .046) - .012 * np.clip((z + .47) / .025, 0, 1) ** 2
pad(lambda z: -w(z), lambda z: -.052); pad(lambda z: -.047, lambda z: .047); pad(lambda z: .052, lambda z: w(z))
# leash plug: ring, cup and pin
def lathe(prof, c, uv, n=20): a = np.linspace(0, 2 * np.pi, n + 1); P = np.array([[[c[0] + r * np.cos(t), c[1] + y, c[2] + r * np.sin(t)] for t in a] for r, y in prof]); grid(P, np.full(P.shape[:2] + (2,), uv), 0, False)
pc = [0, float(B.deck_base(0, -.880)), -.880]; lathe([(.0145, -.004), (.0145, .0012), (.0130, .0022), (.0110, .0018), (.0105, -.007), (.0001, -.008)], pc, (.9, .8))
pin = np.array([[[x, pc[1] - .0015 + .0016 * np.sin(t), pc[2] + .0016 * np.cos(t)] for t in np.linspace(0, 2 * np.pi, 9)] for x in (-.011, .011)]); grid(pin, np.full((2, 9, 2), .9), 0, True)
co = np.array(V); me = bpy.data.meshes.new('board'); me.from_pydata(np.stack([co[:, 0], -co[:, 2], co[:, 1]], 1).tolist(), [], F); me.uv_layers.new(name='UVMap').data.foreach_set('uv', np.array(U, np.float32).ravel()); o = bpy.data.objects.new('board', me); bpy.context.scene.collection.objects.link(o)
bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.dissolve_degenerate(bm, dist=1e-6, edges=bm.edges); bm.to_mesh(me); print('board tris', sum(len(p.verts) - 2 for p in bm.faces)); bm.free()
me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.object.mode_set(mode='OBJECT')
me.set_sharp_from_angle(angle=np.radians(50)); mt = bpy.data.materials.new('board'); me.materials.append(mt)
bpy.ops.export_scene.gltf(filepath=OUT + 'board.glb', export_format='GLB', use_selection=True, export_tangents=True, export_materials='PLACEHOLDER', export_yup=True)
if '--look' in sys.argv:
    import look; mt.use_nodes = True; nt = mt.node_tree; bs = nt.nodes['Principled BSDF']
    for n, sock, cs in (('albedo', 'Base Color', 'sRGB'), ('orm', None, 'Non-Color'), ('normal', None, 'Non-Color')):
        im = nt.nodes.new('ShaderNodeTexImage'); im.image = bpy.data.images.load(os.path.dirname(H) + '/tex/board_%s.png' % n); im.image.colorspace_settings.name = cs
        if n == 'albedo': nt.links.new(im.outputs[0], bs.inputs['Base Color'])
        elif n == 'orm': sp = nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(im.outputs[0], sp.inputs[0]); nt.links.new(sp.outputs[1], bs.inputs['Roughness'])
        else: nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(im.outputs[0], nm.inputs[1]); nt.links.new(nm.outputs[0], bs.inputs['Normal'])
    look.setup((620, 1300)); p = H + '/build/'; look.shot(p + 'b0.png', (0, .02, 3.6), (0, 0, 0), 62); look.shot(p + 'b1.png', (0, .02, -3.6), (0, 0, 0), 62); bpy.context.scene.render.resolution_x = 1100; look.shot(p + 'b2.png', (.55, 1.45, .55), (0, .5, .02), 45); look.shot(p + 'b3.png', (.6, .9, -.35), (0, .7, -.02), 45)
