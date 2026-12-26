import sys, glob, os
from PIL import Image, ImageDraw
out, w, cols = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); F = sys.argv[4:]; h = w * Image.open(F[0]).size[1] // Image.open(F[0]).size[0]
S = Image.new("RGB", (w * cols, (h + 16) * -(-len(F) // cols)))
for i, f in enumerate(F):
    m = Image.open(f).convert("RGB"); m.thumbnail((w, h)); x, y = i % cols * w, i // cols * (h + 16); S.paste(m, (x, y + 16)); ImageDraw.Draw(S).text((x + 4, y + 2), os.path.basename(f), fill="white")
S.save(out, quality=88)
