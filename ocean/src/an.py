import glob,numpy as np; from PIL import Image
F=sorted(glob.glob('E:/Godot/Projects/BigWave/shots/ocean/m_sit_*.png'),key=lambda f:float(f[:-4].split('_')[-1]))
a=np.stack([np.asarray(Image.open(f).convert('L'),'f4') for f in F]); print(a.shape,[round(float(np.abs(a[i+1]-a[i]).mean()),2) for i in range(19)])
def box(x,n): 
    h,w=x.shape[1]//n*n,x.shape[2]//n*n; return x[:,:h,:w].reshape(len(x),h//n,n,w//n,n).mean((2,4))
for nm,s in {'sky':np.s_[:,:250,:],'far water':np.s_[:,300:380,:300],'near water':np.s_[:,560:720,:300],'body':np.s_[:,250:400,540:640]}.items():
    for n in [1,4]:
        y=box(a[s],n); y=y-y.mean(0); p=np.abs(np.fft.rfft(y*np.hanning(20)[:,None,None],axis=0))**2; p=p.mean((1,2)); print(nm,n,'rms %.1f'%y.std(),'share of power by Hz 0-6 %.2f 6-12 %.2f 12-20 %.2f 20-30 %.2f'%tuple(p[i:j].sum()/p.sum() for i,j in [(0,3),(3,5),(5,8),(8,11)]))
c=a[8:12,540:720,60:380]; Image.fromarray(np.clip(np.hstack(list(c)),0,255).astype('u1')).resize((1920,270)).save('E:/Godot/Projects/BigWave/shots/ocean/an.png')
