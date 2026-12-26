"""python steps.py prefix x0,y0,x1,y1 ... : how much neighbouring frames differ in a fixed box (0..255). Small and even = no flicker. Last value: largest step / middle step (a pop is far over 1)"""
import cv2, sys, glob, numpy as np; cv2.setNumThreads(2)
for b in sys.argv[2:]:
    x0, y0, x1, y1 = map(int, b.split(',')); F = [cv2.imread(f)[y0:y1, x0:x1].astype(np.float32).mean(2) for f in sorted(glob.glob(sys.argv[1] + '_[0-9][0-9].png'))]; D = [abs(p - q) for p, q in zip(F, F[1:])][1:]; m = [d.mean() for d in D]
    print(sys.argv[1].split('/')[-1], b, 'mean step %.2f  over 25: %.2f %%  largest/middle %.2f' % (np.mean(m), 100 * np.mean([(d > 25).mean() for d in D]), max(m) / np.median(m)))
