"""Makes the program icon: icon.png (512) and icon.ico (16 to 256, small sizes have fewer parts).   python make_icon.py"""
import skia, io, os
from PIL import Image
P = skia.Paint; pt = skia.Point; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
def path(d, close=True):
    p = skia.Path(); p.moveTo(*d[0])
    for s in d[1:]: (p.lineTo if len(s) == 2 else p.cubicTo)(*s)
    if close: p.close()
    return p
lin = lambda a, b, c, s: skia.GradientShader.MakeLinear([pt(*a), pt(*b)], c, s)
OUTER = [(-20, 176), (34, 170, 52, 58, 128, 38), (186, 23, 238, 58, 240, 116)]                       # back and lip of the wave
INNER = [(214, 92, 188, 86, 168, 98), (134, 119, 138, 168, 172, 190), (200, 208, 236, 208, 276, 196)]     # inside of the tube
def draw(px, small):
    s = skia.Surface(px, px); k = px / 256
    with s as c:
        c.clear(0); c.scale(k, k); tile = skia.RRect.MakeRectXY(skia.Rect(4, 4, 252, 252), 56, 56); c.clipRRect(tile, True)
        c.drawRect(skia.Rect(0, 0, 256, 256), P(Shader=lin((0, 0), (0, 256), [0xFF0E4B66, 0xFF3F93A0, 0xFFFFD9A0, 0xFFFFC27A], [0, .34, .66, 1])))
        c.drawCircle(196, 150, 31 if small else 27, P(Color=0xFFFFF6E6, AntiAlias=True))                                     # the sun in the tube
        if not small: c.drawCircle(196, 150, 78, P(Shader=skia.GradientShader.MakeRadial(pt(196, 150), 78, [0x88FFF0C8, 0x00FFE0A0], [.2, 1]), AntiAlias=True))
        body = path(OUTER + INNER + [(276, 276), (-20, 276)])
        c.drawPath(body, P(Shader=lin((150, 30), (96, 256), [0xFF7FF0DC, 0xFF17A39F, 0xFF0A5F78, 0xFF052C44], [0, .3, .62, 1]), AntiAlias=True))
        if not small:                                                                                                      # water that is drawn up the face
            c.save(); c.clipPath(body, True)
            for i, (a, w) in enumerate([(0x40, 5), (0x34, 4.5), (0x28, 4), (0x1C, 3.5)]):
                o = 17 + i * 19; c.drawPath(path([(188 - o * .2, 226 + o * .55), (120 - o * .8, 214 + o * .3, 104 - o, 126 + o * .1, 168 - o * .7, 50 + o * .1)], False), P(Color=(a << 24) | 0xEFFFF6, Style=P.kStroke_Style, StrokeWidth=w, StrokeCap=P.kRound_Cap, AntiAlias=True))
            c.restore()
        # foam: thin on the back, thick at the lip
        lip = path(OUTER + [(222, 84, 176, 60, 132, 70) if small else (224, 82, 178, 48, 131, 54), (78, 72, 52, 178, -20, 196)])
        c.drawPath(lip, P(Color=0xFFFFF6E6, AntiAlias=True))
        if not small:
            for x, y, r in [(241, 133, 6.5), (247, 149, 4)]: c.drawCircle(x, y, r, P(Color=0xFFFFF6E6, AntiAlias=True))
            c.drawPath(path([(150, 256), (178, 226, 226, 226, 262, 214), (262, 262)]), P(Color=0xE6FFF6E6, AntiAlias=True))
    return Image.open(io.BytesIO(bytes(s.makeImageSnapshot().encodeToData()))).convert('RGBA')
SIZES = [16, 20, 24, 32, 40, 48, 64, 128, 256]
pics = [draw(n * 4, n <= 32).resize((n, n), Image.LANCZOS) for n in SIZES]
draw(2048, False).resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, 'icon.png'))
pics[-1].save(os.path.join(OUT, 'icon.ico'), format='ICO', sizes=[(n, n) for n in SIZES], append_images=pics[:-1])
sheet = Image.new('RGB', (1100, 540), (32, 32, 32)); x = 530; sheet.paste(Image.open(os.path.join(OUT, 'icon.png')), (10, 10), Image.open(os.path.join(OUT, 'icon.png')))
for q in reversed(pics[:-1]): sheet.paste(q, (x, 20), q); x += q.width + 14
x = 530
for q in pics[:4]: z = q.resize((q.width * 5, q.height * 5), Image.NEAREST); sheet.paste(z, (x, 200), z); x += z.width + 10
sheet.save('icon_sheet.png')
