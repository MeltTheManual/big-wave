import cv2,numpy as np;cv2.setNumThreads(2)
D='E:/Godot/Projects/BigWave/shots/world/'
R=lambda n:cv2.imread(D+n+'.png').astype(np.float32)
for t in('close_auto_13','close_drive_2.5','sunside_drive_2.5','below_auto_50'):
    b=R(t+'_base')
    for l in('oldlight','oldshadow','mid'):
        try:o=R(t+'_'+l)
        except Exception:continue
        d=np.abs(b-o).sum(2);ys,xs=np.where(d>12);print(t,'base against',l,': mean %.3f max %.0f, pixels over 12: %d'%(d.mean(),d.max(),len(xs)),('box %d,%d-%d,%d'%(np.percentile(xs,2),np.percentile(ys,2),np.percentile(xs,98),np.percentile(ys,98)) if len(xs) else ''))
try: cv2.imwrite(D+'shadow_cmp.png',np.vstack([np.hstack([cv2.resize(R('sunside_drive_2.5_'+l)[330:870,720:1200],None,fx=2,fy=2) for l in('oldshadow','mid')]),np.hstack([cv2.resize(R('sunside_drive_2.5_'+l)[330:870,720:1200],None,fx=2,fy=2) for l in('base','oldlight')])]))
except Exception as e: print(e)
