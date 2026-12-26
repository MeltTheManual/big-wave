"""python machines/src/sheet.py out.jpg columns width pic pic ..."""
import sys; from PIL import Image
o, n, w = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); P = [Image.open(p).convert('RGB') for p in sys.argv[4:]]; h = max(int(w * p.height / p.width) for p in P); R = (len(P) + n - 1) // n; S = Image.new('RGB', (n * w, R * h))
for i, p in enumerate(P): S.paste(p.resize((w, int(w * p.height / p.width)), Image.LANCZOS), (i % n * w, i // n * h))
S.save(o, quality=92)
