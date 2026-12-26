"""flicker.py name count: how much each pixel jumps against the mean of its neighbours in time. Motion makes some of it; single-frame sparks (fireflies) are counted alone."""
import sys, numpy as np; from PIL import Image
a=[np.asarray(Image.open("%s_f%02d.png"%(sys.argv[1],i)).convert('L'),'f4') for i in range(int(sys.argv[2]))]
for i in range(1,len(a)-1):
    d=a[i]-0.5*(a[i-1]+a[i+1]); sp=np.minimum(a[i]-a[i-1],a[i]-a[i+1]); print('mean %.2f p99 %.1f  sparks>60: %.4f %%'%(np.abs(d).mean(),np.percentile(np.abs(d),99),100*(sp>60).mean()))
