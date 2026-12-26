# cmp.py <name> <out.png>: old (r0) over new, same places
import sys, glob; from PIL import Image
n, o = sys.argv[1:3]; w = Image.new('RGB', (2400, 1500)); L = (('11_close_sit', '11sit', (.38, .33, .86, 1.0)), ('13_close_ride', '13ride', (.36, .22, .76, .78)), ('08_trick', '08trick', (.44, .30, .64, .58)), ('01_rest', '01rest', (.38, .48, .66, 1.0)))
for i, (a, b, r) in enumerate(L):
    for k, p in enumerate(('shots/gauntlet/r0/%s.png' % a, (glob.glob('shots/surfer/%s_%s_*.png' % (n, b)) or [''])[-1])):
        if not p: continue
        im = Image.open(p).convert('RGB'); W, H = im.size; c = im.crop((int(W * r[0]), int(H * r[1]), int(W * r[2]), int(H * r[3]))); s = min(598 / c.width, 748 / c.height); w.paste(c.resize((int(c.width * s), int(c.height * s)), Image.LANCZOS), (i * 600, k * 750))
w.save(o)
