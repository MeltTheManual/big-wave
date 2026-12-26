# sheet9.py <out> <columns> <size> <names or patterns in shots/surfer ...>: a contact sheet, 3:3 pictures
import glob, sys
from PIL import Image
o, c, z, *n = sys.argv[1:]; c = int(c); z = int(z); f = [p for k in n for p in (sorted(glob.glob('shots/surfer/%s.png' % k)))]; a = [Image.open(p).convert('RGB') for p in f]; h = int(z * a[0].size[1] / a[0].size[0]); w = Image.new('RGB', (c * z, -(-len(a) // c) * h))
for i, p in enumerate(a): w.paste(p.resize((z, h), 1), (i % c * z, i // c * h))
w.save('shots/surfer/' + o, quality=92); print(len(a))
