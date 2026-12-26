import sys; from PIL import Image
o, *n = sys.argv[1:]; a = [Image.open(i).convert('RGB') for i in n]; h = min(i.height for i in a); a = [i.resize((i.width * h // i.height, h)) for i in a]; w = Image.new('RGB', (sum(i.width for i in a), h)); x = 0
for i in a: w.paste(i, (x, 0)); x += i.width
if w.width > 2400: w = w.resize((2400, w.height * 2400 // w.width), Image.LANCZOS)
w.save(o)
