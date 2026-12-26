"""Small view of the textures for the water over the camera. python tools/run.py cmd python fx/src/peek.py"""
import cv2, numpy as np
o=[]
for f in ['ocean/tex/foam_a.png','ocean/tex/foam_b.png','ocean/tex/puff.png','ocean/tex/foam_n.png','fx/tex/sheet.png','fx/tex/clump_p.png']:
    im=cv2.imread(f,-1); print(f,im.shape,[ (round(float(im[...,c].mean()),1),round(float(im[...,c].std()),1)) for c in range(im.shape[2] if im.ndim==3 else 1)] if im.ndim==3 else im.mean())
    im=im if im.ndim==3 else im[...,None]
    a=[cv2.resize(im[...,c],(480,480),interpolation=cv2.INTER_AREA) for c in ([2,1,0,3][:im.shape[2]] if im.shape[2]>2 else [0])]
    while len(a)<4: a.append(a[0]*0)
    o.append(np.hstack(a[:4]))
cv2.imwrite('shots/fx/tmp/peek.jpg',np.vstack(o))
