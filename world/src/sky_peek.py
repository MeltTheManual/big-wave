import cv2,sys,os,numpy as np
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'dl');n=sys.argv[1]
a=cv2.imread(f'{D}/{n}_8k.hdr',-1);h,w,_=a.shape;b=cv2.resize(a,(1024,512),interpolation=cv2.INTER_AREA).sum(2);i=np.unravel_index(cv2.GaussianBlur(b,(0,0),2).argmax(),b.shape)
a=np.roll(a,w//2-i[1]*8,1)[h//2-45*h//180:h//2+20];m=np.median(a.sum(2)/3)
x=a/m*.35;x=x/(1+x)*1.25;x=(np.clip(x,0,1)**(1/2.2)*255).astype(np.uint8)
cv2.imwrite(f'{D}/peek_{n[:14]}_wide.jpg',cv2.resize(x,(4096,x.shape[0]//2),interpolation=cv2.INTER_AREA)[:,1024:3072]);cv2.imwrite(f'{D}/peek_{n[:5]}_crop.jpg',x[-1100:,w//2-900:w//2+900]);cv2.imwrite(f'{D}/peek_{n[:5]}_crop2.jpg',x[-1100:,200:2000])
