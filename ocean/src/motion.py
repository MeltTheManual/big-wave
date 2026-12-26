"""motion.py name...: 20 neighbouring frames shots/ocean/<name>_*.png. step = mean change from frame to frame; pop = largest step / median step (1 = even); flick = part of a pixel's change that goes back in the next frame (0 = steady motion, 1 = pure flicker), over the whole picture and in the middle (board and wake)"""
import sys,glob,numpy as np; from PIL import Image
for n in sys.argv[1:]:
    F=sorted(glob.glob('E:/Godot/Projects/BigWave/shots/ocean/%s_*.png'%n),key=lambda f:float(f[:-4].split('_')[-1])); a=[np.asarray(Image.open(f).convert('L'),'f4') for f in F]; H,W=a[0].shape; c=(slice(H//3,H),slice(W//5,W*4//5))
    st=np.array([[np.abs(a[i+1]-a[i])[s].mean() for i in range(len(a)-1)] for s in [np.s_[:,:],c]])
    fl=[]
    for s in [np.s_[:,:],c]:
        b=0.;t=0.
        for i in range(1,len(a)-1): d1=(a[i]-a[i-1])[s]; d2=(a[i+1]-a[i])[s]; b+=np.where(d1*d2<0,np.minimum(abs(d1),abs(d2)),0).sum(); t+=(abs(d1)+abs(d2)).sum()/2
        fl.append(b/t)
    print('%-14s %2d frames  step %.2f pop %.2f flick %.2f | middle step %.2f pop %.2f flick %.2f'%(n,len(a),np.median(st[0]),st[0].max()/np.median(st[0]),fl[0],np.median(st[1]),st[1].max()/np.median(st[1]),fl[1]))
