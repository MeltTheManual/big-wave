import cv2,os,numpy as np;cv2.setNumThreads(2)
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'dl/');T=[]
for n in open(D+'dusk.txt').read().split():
    a=cv2.imread(D+'hdr1k/'+n+'.hdr',-1)
    if a is None: continue
    a=a.astype(np.float32);h,w,_=a.shape;l=a@np.array([.0722,.7152,.2126],np.float32);i=np.unravel_index(cv2.GaussianBlur(l,(0,0),2).argmax(),l.shape);el=90-(i[0]+.5)/h*180
    u=np.roll(a,w//2-i[1],1)[int(h*.24):h//2+6,w//2-250:w//2+250];x=u/np.median(u@np.array([.0722,.7152,.2126]))*.30;x=x/(1+x)*1.2
    t=(np.clip(x,0,1)**(1/2.2)*255).astype(np.uint8).copy();t=cv2.resize(t,(640,int(640*t.shape[0]/t.shape[1])));cv2.putText(t,n.replace('_puresky','')+' %.0f'%el,(8,20),0,.6,(255,255,255),2);T.append(t)
while len(T)%3:T.append(T[0]*0)
R=[np.hstack(T[i:i+3]) for i in range(0,len(T),3)]
for k in range(0,len(R),6): cv2.imwrite(D+'dusk%d.jpg'%(k//6),np.vstack(R[k:k+6]))
print(len(T))
