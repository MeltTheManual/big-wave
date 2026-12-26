"""Shows a baked sheet as it would look: python view.py name out.png [back|front|side] - composite over dark sea water"""
import sys, numpy as np, cv2, os
T = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'tex'); n, out, how = sys.argv[1], sys.argv[2], (sys.argv + ['back'])[3]
bg = np.array([.03, .11, .16], np.float32)
if n == 'sheet':
    a = cv2.imread(f'{T}/sheet.png', -1).astype(np.float32)[..., [2, 1, 0, 3]] / 255; A = 1 - np.exp(-6 * a[..., 3:] ** 2); c = bg * (1 - A) + A * (np.array([1, .95, .85]) * (.35 + .9 * a[..., 2:3]))
else:
    p, q = [cv2.imread(f'{T}/{n}_{k}.png', -1).astype(np.float32)[..., [2, 1, 0, 3]] / 255 for k in 'pn']; tau = 6 * (p[..., 3:] ** 2 + q[..., 3:] ** 2); A = 1 - np.exp(-tau); l = {'back': .75 * q[..., 2:3] + .4 * p[..., 1:2], 'front': .8 * p[..., 2:3] + .4 * p[..., 1:2], 'side': p[..., 0:1]}[how]
    c = bg * (1 - A) + A * (np.array([1.05, .97, .85]) * l * .95 + np.array([.14, .2, .28]))
s = np.clip(c, 0, 1) ** (1 / 2.2); s = s[..., ::-1] * 255; 
if len(sys.argv) > 4: x, y, w, h = map(int, sys.argv[4].split(',')); s = s[y:y + h, x:x + w]
cv2.imwrite(out, s.astype(np.uint8))
