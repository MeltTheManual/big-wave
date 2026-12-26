"""python sheet.py out.png a.png b.png ...   a contact sheet, two in a row"""
import sys; from PIL import Image
I = [Image.open(p).convert('RGB') for p in sys.argv[2:]]; W = 1000; I = [i.resize((W, i.height * W // i.width), Image.LANCZOS) for i in I]; H = max(i.height for i in I); S = Image.new('RGB', (W * 2 + 8, (H + 8) * ((len(I) + 1) // 2)))
for k, i in enumerate(I): S.paste(i, ((k % 2) * (W + 8), (k // 2) * (H + 8)))
S.save(sys.argv[1])
