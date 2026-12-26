# cmp2.py <name>: r2 over new: 12 body and ankle, 11 head, 01 head
import sys, glob; from PIL import Image
n = sys.argv[1]; w = Image.new('RGB', (2400, 1500)); L = (('12_close_tube', '12tube', (.45, .28, .86, .72), 900, 0), ('12_close_tube', '12tube', (.62, .38, .72, .52), 600, 900), ('11_close_sit', '11sit', (.42, .06, .60, .46), 450, 1500), ('01_rest', '01rest', (.46, .55, .54, .68), 450, 1950))
for a, b, r, W2, x in L:
    for k, p in enumerate(('shots/gauntlet/r2/%s.png' % a, (sorted(glob.glob('shots/surfer/%s_%s_*.png' % (n, b))) or [''])[-1])):
        if not p: continue
        im = Image.open(p).convert('RGB'); W, H = im.size; c = im.crop((int(W * r[0]), int(H * r[1]), int(W * r[2]), int(H * r[3]))); w.paste(c.resize((W2, c.height * W2 // c.width), Image.LANCZOS), (x, k * 750))
w.save('surfer/src/build/sheet.png')
