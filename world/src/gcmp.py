"""python gcmp.py out.png name...: crops of the same three moments side by side (rro2 first, then shots/world/g/<name>_auto_*.png)"""
import cv2, sys, numpy as np; cv2.setNumThreads(2)
D = 'E:/Godot/Projects/BigWave/shots/'; M = [('04_jump', '13.3', (1080, 270, 1920, 510)), ('05_landing', '14.8', (1040, 215, 1920, 480))]
import os
F = [lambda s, t: f'{D}gauntlet/rro2/{s}.png'] + [(lambda n: (lambda s, t: f'{D}world/g/{n}_auto_{t}_base.png' if os.path.exists(f'{D}world/g/{n}_auto_{t}_base.png') else f'{D}gauntlet/{n}/{s}.png'))(n) for n in sys.argv[2:]]
R = []
for s, t, (a, b, c, d) in M:
    for f in F: R.append(cv2.resize(cv2.imread(f(s, t))[b:d, a:c], (1680, int(1680 * (d - b) / (c - a))), interpolation=cv2.INTER_CUBIC))
cv2.imwrite(D + 'world/g/' + sys.argv[1], np.vstack(R))
