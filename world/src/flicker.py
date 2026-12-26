"""python flicker.py prefix [x0,y0,x1,y1] : neighbouring frames prefix_00.png ... Finds how far the picture moved in each step, takes this movement away, and prints what is left:
residual = change of the picture that is NOT camera movement (flicker, pops). Look at a part that is far away (land, sky), where one shift fits all."""
import cv2, sys, glob, numpy as np; cv2.setNumThreads(2)
r = [int(v) for v in sys.argv[2].split(',')] if len(sys.argv) > 2 else [0, 0, 1920, 480]; F = [cv2.imread(f).astype(np.float32).mean(2)[r[1]:r[3], r[0]:r[2]] for f in sorted(glob.glob(sys.argv[1] + '_[0-9][0-9].png'))]; w = cv2.createHanningWindow(F[0].shape[::-1], cv2.CV_32F); S, R, B = [], [], []
for a, b in zip(F, F[1:]):
    M = np.eye(2, 3, dtype=np.float32); (dx, dy), _ = cv2.phaseCorrelate(a, b, w); M[:, 2] = dx, dy
    try: _, M = cv2.findTransformECC(a, b, M, cv2.MOTION_AFFINE, (3, 60, 1e-5), None, 5)
    except cv2.error: pass
    c = cv2.warpAffine(b, M, a.shape[::-1], flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP); q = abs(cv2.GaussianBlur(c, (0, 0), 1) - cv2.GaussianBlur(a, (0, 0), 1))[12:-12, 12:-12]; S.append((M[0, 2], M[1, 2])); R.append(q.mean()); B.append((q > 25).mean() * 100)
print(sys.argv[1].split('/')[-1], 'steps px', ' '.join('%.1f,%.1f' % s for s in S)); print('   residual mean %.2f max %.2f of 255 | pixels that jump over 25: mean %.3f %% max %.3f %%' % (np.mean(R), max(R), np.mean(B), max(B)))
