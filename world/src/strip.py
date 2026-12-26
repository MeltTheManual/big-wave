import cv2,numpy as np;cv2.setNumThreads(2)
D='E:/Godot/Projects/BigWave/shots/world/'
F=[cv2.imread(D+f'seq/j_drive_6_{i:02d}.png') for i in range(0,8)]
print('mean abs step, sky / horizon / water:',[tuple(round(float(np.abs(b[s].astype(float)-a[s]).mean()),2) for s in (slice(0,380),slice(380,480),slice(480,1080))) for a,b in zip(F,F[1:])])
cv2.imwrite(D+'seq_strip_drive_6.png',np.vstack([np.hstack([f[180:420,300:780],f[180:420,1300:1780]]) for f in F[2:6]]))
for t in('auto_13','drive_2.5'):
    cv2.imwrite(D+f'close_cmp_{t}.png',np.vstack([np.hstack([cv2.resize(cv2.imread(D+f'close_{t}_{l}.png'),(960,540),interpolation=cv2.INTER_AREA) for l in r]) for r in (('oldshadow','mid'),('base','oldlight'))]))
a=[cv2.imread(D+f'chase_auto_13_{l}.png') for l in('oldshadow','mid','base')];g=np.abs(a[0].astype(int)-a[2]).sum(2);ys,xs=np.where(g>60);print('chase: changed box',xs.min(),ys.min(),xs.max(),ys.max(),len(xs)); 
