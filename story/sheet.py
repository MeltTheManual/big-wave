"""python story/sheet.py <name> [width] [columns]: all pictures shots/story/<name>_<seconds>.png in one sheet"""
import sys, glob, re
from PIL import Image, ImageDraw
n = sys.argv[1]; W = int(sys.argv[2]) if len(sys.argv) > 2 else 640; C = int(sys.argv[3]) if len(sys.argv) > 3 else 3
f = [p for p in glob.glob('shots/story/%s_*.png' % n) if re.search(r'_%s$' % '[0-9.]+png', p)]; f.sort(key=lambda p: float(re.search(r'_([0-9.]+)\.png$', p).group(1)))
if not f: sys.exit('no pictures')
P = [Image.open(p).convert('RGB') for p in f]; h = W * P[0].height // P[0].width; S = Image.new('RGB', (W * C, h * ((len(P) + C - 1) // C)))
for i, p in enumerate(P): q = p.resize((W, h), Image.LANCZOS); ImageDraw.Draw(q).text((8, 6), re.search(r'_([0-9.]+)\.png$', f[i]).group(1), fill=(255, 255, 0)); S.paste(q, (W * (i % C), h * (i // C)))
S.save('shots/story/%s.jpg' % n, quality=88); print('shots/story/%s.jpg' % n, len(P))
