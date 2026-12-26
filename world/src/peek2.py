"""python peek2.py name : wide view toward the sun and a full strip, in work/"""
import cv2,sys,os,numpy as np;cv2.setNumThreads(2)
H=os.path.dirname(os.path.abspath(__file__));n=sys.argv[1];a=cv2.imread(f'{H}/dl/{n}_8k.hdr',-1);h,w,_=a.shape;b=cv2.resize(a,(1024,512),interpolation=cv2.INTER_AREA).sum(2);i=np.unravel_index(cv2.GaussianBlur(b,(0,0),2).argmax(),b.shape);print(n,a.shape,'sun el %.1f'%(90-(i[0]+.5)/512*180))
a=np.roll(a,w//2-i[1]*8,1)[int(h*.2):h//2+16];m=np.median(a[::4,::4].sum(2)/3);t=lambda x:(np.clip((x/m*.35)/(1+x/m*.35)*1.2,0,1)**(1/2.2)*255).astype(np.uint8)
s=cv2.resize(a,(1920,int(1920*a.shape[0]/w)),interpolation=cv2.INTER_AREA);v=a[:,w//2-1100:w//2+1100];v=cv2.resize(v,(1920,int(1920*v.shape[0]/v.shape[1])),interpolation=cv2.INTER_AREA);cv2.imwrite(f'{H}/work/peek2.jpg',np.vstack([t(s),t(v)]))
