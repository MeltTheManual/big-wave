"""sheet.py out.jpg cols width file1 file2 ...   file may end with @x,y,w,h = crop"""
import sys; from PIL import Image
o, c, w = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); im = []
for f in sys.argv[4:]:
    f, _, k = f.partition('@'); i = Image.open(f).convert('RGB')
    if k: x, y, a, b = map(int, k.split(',')); i = i.crop((x, y, x + a, y + b))
    im.append(i.resize((w, round(w * i.height / i.width)), Image.LANCZOS))
h = max(i.height for i in im); s = Image.new('RGB', (c * w, (len(im) + c - 1) // c * h))
for n, i in enumerate(im): s.paste(i, (n % c * w, n // c * h))
s.save(o, quality=92)
