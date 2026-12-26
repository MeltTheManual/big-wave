"""Makes the pictures of the interface: lettering.png (distance field of the title letters and digits) + lettering.json, board.png, board_empty.png.   python make_art.py"""
import json, re, numpy as np, skia
from scipy.ndimage import distance_transform_edt as edt
D = json.load(open('glyphs.json')); G = D['glyphs']
# ---- lettering: 1 texel = 2 font units. Red = near distance (+-48 units), green = far distance (+-300 units). The bend is made in the shader.
T, PAD, SS, Y0, Y1 = 2.0, 60, 4, -190, 780; cells = {}; rows = [[], []]; xs = [0, 0]
for ch, g in G.items():
    row = int(ch > 'M'); x = xs[row]; w = int(np.ceil((g['adv'] + 2 * PAD) / T)); h = int((Y1 - Y0) / T); s = skia.Surface(w * SS, h * SS); path = skia.Path(); k = SS / T
    for c in g['polys']:
        path.addPoly([skia.Point((px + g['lsb'] + PAD) * k, (Y1 - py) * k) for px, py in c], True)
    path.setFillType(skia.PathFillType.kWinding)
    with s as c: c.clear(0xFF000000); c.drawPath(path, skia.Paint(Color=0xFFFFFFFF, AntiAlias=False))
    m = s.toarray()[:, :, 0] > 127; d = (edt(m) - edt(~m)) / k; d = d.reshape(h, SS, w, SS).mean((1, 3))
    rows[row].append(np.dstack([np.clip(d / 96 + .5, 0, 1), np.clip(d / 600 + .5, 0, 1), np.zeros_like(d)])); cells[ch] = {'u': x, 'row': row, 'w': w, 'adv': g['adv'], 'lsb': g['lsb'], 'lin': g['lin']}; xs[row] += w
rows = [np.concatenate(r, 1) for r in rows]; W = max(r.shape[1] for r in rows); A = np.concatenate([np.pad(r, ((0, 0), (0, W - r.shape[1]), (0, 0))) for r in rows], 0); print(A.shape)
def save(a, name): skia.Image.fromarray(a.astype(np.uint8).copy(order='C'), colorType=skia.kRGBA_8888_ColorType, alphaType=skia.kUnpremul_AlphaType).save(name, skia.kPNG)
save(np.dstack([np.round(A * 255), np.full(A.shape[:2], 255)]), '../art/lettering.png')
json.dump({'texel': T, 'pad': PAD, 'y0': Y0, 'y1': Y1, 'space': D['space'], 'kern': D['kern'], 'cells': cells}, open('../art/lettering.json', 'w'))
# ---- the board seen from above, nose to the right
SHAPE = 'M4 14C3 17 3 23 4 26C36 35 78 38.5 112 37.6C150 36 180 29.4 199 20C180 10.600 150 4 112 2.400C78 1.500 36 5 4 14Z'
def shape():
    p = skia.Path(); n = list(map(float, re.findall(r'-?[\d.]+', SHAPE))); p.moveTo(*n[:2])
    for i in range(2, len(n), 6): p.cubicTo(*n[i:i + 6])
    p.close(); return p
def board(empty):
    K = 5; s = skia.Surface(202 * K, 40 * K); p = shape(); P = skia.Paint
    with s as c:
        c.scale(K, K); c.clear(0)
        if empty:
            c.drawPath(p, P(Color=0x8A041B2B, AntiAlias=True)); c.clipPath(p, True); c.drawPath(p, P(Color=0xE6FFF6E6, AntiAlias=True, Style=P.kStroke_Style, StrokeWidth=5)); return s
        lin = lambda pts, cs, st: skia.GradientShader.MakeLinear([skia.Point(*q) for q in pts], cs, st)
        c.drawPath(p, P(Shader=lin([(0, 0), (202, 0)], [0xFFFFF6E6, 0xFFFFF6E6, 0xFFFF8A5E, 0xFFFF4F33], [0, .6, .8, .9]), AntiAlias=True)); c.save(); c.clipPath(p, True)
        c.drawRect(skia.Rect(0, 0, 40, 40), P(Color=0xFF1B4A5C))                                                       # tail pad
        for i in range(3): c.drawRect(skia.Rect(9 + i * 10, 0, 10.6 + i * 10, 40), P(Color=0xFF3F7282))
        c.drawRect(skia.Rect(44, 19.2, 196, 20.8), P(Color=0x55402820, AntiAlias=True))                                # stringer
        c.drawRect(skia.Rect(0, 0, 202, 40), P(Shader=lin([(0, 2), (0, 38)], [0x66FFFFFF, 0x00FFFFFF, 0x00041B2B, 0x5A041B2B], [0, .3, .6, 1]), AntiAlias=True))   # round deck: light from above
        c.restore()
        c.drawPath(p, P(Color=0xD9FFF6E6, AntiAlias=True, Style=P.kStroke_Style, StrokeWidth=2.2))                      # light rim, so the dark tail stays visible on dark water
    return s
for n, e in (('board', 0), ('board_empty', 1)): board(e).makeImageSnapshot().save(f'../art/{n}.png', skia.kPNG)

# ---- the lighthouse of Nalu (48 x 64 units, 6 texels for one) and its light
def tower():
    K = 6; s = skia.Surface(48 * K, 64 * K); P = skia.Paint; C = 0xFFFFE9C4
    def poly(c, pts, col, grow=0.0):
        p = skia.Path(); p.addPoly([skia.Point(*q) for q in pts], True); c.drawPath(p, P(Color=col, AntiAlias=True))
        if grow: c.drawPath(p, P(Color=col, AntiAlias=True, Style=P.kStroke_Style, StrokeWidth=grow, StrokeJoin=P.kRound_Join))
    with s as c:
        c.scale(K, K); c.clear(0); body = [(13, 60), (18, 25), (30, 25), (35, 60)]
        for g, a in ((9, 0x22), (6, 0x40), (3.5, 0x80)):
            for q in (body, [(15, 26), (15, 22), (33, 22), (33, 26)], [(18, 22), (18, 13), (30, 13), (30, 22)], [(15.5, 13.5), (24, 5), (32.5, 13.5)]): poly(c, q, (a << 24) | 0x041B2B, g)
        poly(c, body, C); poly(c, [(15.2, 45), (16.6, 35), (31.4, 35), (32.8, 45)], 0xFFE0574A); poly(c, [(15, 26), (15, 22.5), (33, 22.5), (33, 26)], C); poly(c, [(19, 22.5), (19, 13.5), (29, 13.5), (29, 22.5)], 0xFF0E3A4E); c.drawCircle(24, 18, 3.6, P(Color=0xFFFFD06B, AntiAlias=True)); poly(c, [(16, 13.5), (24, 5.5), (32, 13.5)], 0xFFE0574A)
    s.makeImageSnapshot().save('../art/lighthouse.png', skia.kPNG)
    y, x = np.mgrid[0:96, 0:512]; u = x / 511.0; v = np.abs(y - 47.5) / 47.5; w = 0.10 + 0.80 * u; a = np.clip(1 - v / w, 0, 1) ** 1.3 * (1 - u) ** 1.4 * np.clip(u * 30, 0, 1)
    save(np.dstack([np.full_like(a, 255), np.full_like(a, 226), np.full_like(a, 150), a * 255]), '../art/beam.png')
tower()
