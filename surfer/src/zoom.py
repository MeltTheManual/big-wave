# zoom.py <name>: hem and hand at full size, old r0 and new
import sys, glob; from PIL import Image
n = sys.argv[1]; w = Image.new('RGB', (2100, 1450))
def p(f, b, W2, at):
    try: a = Image.open(f).convert('RGB')
    except Exception as e: print(e); return
    W, H = a.size; c = a.crop((int(W * b[0]), int(H * b[1]), int(W * b[2]), int(H * b[3]))); w.paste(c.resize((W2, c.height * W2 // c.width), Image.LANCZOS), at)
A, B = (.40, .44, .60, .70), (.42, .34, .60, .60); g = lambda k: (sorted(glob.glob('shots/surfer/%s_%s_*.png' % (n, k))) or ['none'])[-1]
p('shots/gauntlet/r0/11_close_sit.png', (.41, .52, .58, .74), 1040, (0, 0)); p(g('11sit'), A, 1040, (1060, 0)); p('shots/gauntlet/r0/13_close_ride.png', B, 1040, (0, 730)); p(g('13ride'), B, 1040, (1060, 730)); w.save('surfer/src/build/sheet.png')
