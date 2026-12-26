"""Puts pictures side by side: python tools/run.py cmd python fx/src/sheet.py out.png width columns a.png b.png ...   a.png@x,y,w,h = only this part"""
import sys, cv2, numpy as np
cv2.setNumThreads(1); out, w, c = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); L = []
for f in sys.argv[4:]:
    f, _, r = f.partition('@'); i = cv2.imread(f)
    if r: x, y, a, b = map(int, r.split(',')); i = i[y:y + b, x:x + a]
    L.append(cv2.resize(i, (w, i.shape[0] * w // i.shape[1]), interpolation=cv2.INTER_AREA if i.shape[1] > w else cv2.INTER_CUBIC))
while len(L) % c: L.append(np.zeros_like(L[0]))
h = max(i.shape[0] for i in L); L = [cv2.copyMakeBorder(i, 0, h - i.shape[0], 0, 0, cv2.BORDER_CONSTANT) for i in L]; cv2.imwrite(out, np.vstack([np.hstack(L[i:i + c]) for i in range(0, len(L), c)]))
