"""Wave form around a time: zoom.py <recording> <time> [half width ms]"""
import sys
from analyse import *
def zoom(x, t, ms, path):
    k = int(t * SR); h = int(ms * SR / 1000); y = x[max(0, k - h):k + h]; W, H = 1400, 300; im = Image.new('RGB', (W, H), (12, 14, 20)); d = ImageDraw.Draw(im); m = np.abs(y).max() + 1e-9
    for c, col in ((0, (120, 220, 255)), (1, (255, 170, 90))): d.line([(i / len(y) * W, H / 2 - y[i, c] / m * H * .48) for i in range(len(y))], fill=col)
    d.text((5, 5), f'{t:.3f} s +-{ms} ms, peak {m:.3f}', fill=(255, 255, 255)); im.save(path)
if __name__ == '__main__':
    x, _ = load(sys.argv[1]); zoom(x, float(sys.argv[2]), float(sys.argv[3]) if len(sys.argv) > 3 else 12, f'{WORK}/pic/zoom.png')
