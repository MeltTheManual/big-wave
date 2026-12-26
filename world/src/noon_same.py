"""Is noon still the same? Compares sky and land of capture rwm with rwo2 (same moments)."""
import cv2,numpy as np;cv2.setNumThreads(2)
D='E:/Godot/Projects/BigWave/shots/gauntlet/'
for n,b in (('01_rest',(0,0,1920,400)),('02_go',(0,0,1920,300)),('03_ride',(0,0,860,440)),('03_ride',(860,0,1920,380))):
    a,c=[cv2.imread(D+r+'/'+n+'.png').astype(int) for r in('rwo2','rwm')]; x0,y0,x1,y1=b; d=np.abs(a[y0:y1,x0:x1]-c[y0:y1,x0:x1]); print(n,b,'mean difference %.3f, largest %d, pixels over 3: %.3f %%'%(d.mean(),d.max(),100*(d.max(2)>3).mean()))
