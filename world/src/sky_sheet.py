import cv2,glob,os,sys,numpy as np
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'dl','hdr1k');T=[]
for f in sorted(glob.glob(D+'/*.hdr')):
    a=cv2.imread(f,-1)[...,::-1].astype(np.float32);h,w,_=a.shape;l=a@np.array([.2126,.7152,.0722],np.float32);i=np.unravel_index(cv2.GaussianBlur(l,(0,0),2).argmax(),l.shape)
    el=90-(i[0]+.5)/h*180;print(os.path.basename(f),'elev %.1f max %.0f'%(el,l.max()))
    u=a[:h//2+10];u=np.roll(u,w//2-i[1],1);m=np.median(u@np.array([.2126,.7152,.0722]));x=u/m*.35;x=x/(1+x)*1.25
    t=(np.clip(x,0,1)**(1/2.2)*255).astype(np.uint8)[...,::-1].copy();t=cv2.resize(t,(960,480*t.shape[0]//512));cv2.putText(t,os.path.basename(f)[:-4]+' %.0f'%el,(8,20),0,.6,(0,0,0),2);T.append(t)
while len(T)%2:T.append(T[0]*0)
R=[np.hstack(T[i:i+2]) for i in range(0,len(T),2)]
for k in range(0,len(R),5): cv2.imwrite(D+'/sheet%d.jpg'%(k//5),np.vstack(R[k:k+5]))
