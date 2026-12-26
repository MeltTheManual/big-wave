"""python story/strip.py <name>: change from picture to picture. A jump = much more than its neighbours. Sheet: 12 pictures round the biggest change, 12 over the whole time"""
import sys, glob, numpy as np
from PIL import Image, ImageDraw
n = sys.argv[1]; f = sorted(glob.glob('shots/story/strips/%s_[0-9][0-9][0-9].jpg' % n)); I = [Image.open(p).convert('RGB') for p in f]
if len(I) < 5: sys.exit('no pictures')
S = [np.asarray(i.resize((160, 90), Image.BOX)).astype(float) for i in I]; d = np.array([np.abs(a - b).mean() for a, b in zip(S, S[1:])])
r = np.array([d[i] / (np.median(np.r_[d[max(0, i - 4):i], d[i + 1:i + 5]]) + 0.15) for i in range(len(d))]); k = int(r.argmax())
print('%s: %d pictures, change %.2f mean, %.2f most; biggest step against its neighbours %.2f x at picture %d; next' % (n, len(I), d.mean(), d.max(), r.max(), k + 1), [(int(i) + 1, round(float(r[i]), 2)) for i in r.argsort()[::-1][1:4]])
a = max(0, min(len(I) - 12, k - 5)); L = list(range(a, a + 12)) + [int(x) for x in np.linspace(0, len(I) - 1, 12)]; W, H = 480, 270; O = Image.new('RGB', (W * 4, H * 6))
for i, j in enumerate(L): q = I[j].resize((W, H)); ImageDraw.Draw(q).text((6, 4), str(j), fill=(255, 255, 0)); O.paste(q, (W * (i % 4), H * (i // 4)))
O.save('shots/story/strips/%s_sheet.jpg' % n, quality=88)
