"""Preview of the giant in the wave without the engine: python tools/run.py cmd python ocean/src/giant_pose.py out.png "t,ahead,y,behind,size,bank,yaw,pitch;..."
y = height of the middle in m, behind = m from the face into the wave at that height, bank = degrees, upper wing leans to the face. Grey = wave face, colour = giant inside the water (dark = near), red = outside."""
import sys, json, struct, numpy as np; from PIL import Image
R='E:/Godot/Projects/BigWave/'; T0=np.fromfile(R+'core/mock/table0.bin','f4').reshape(192,512,4); F=json.load(open(R+'core/mock/auto.json'))['frames']
def glb(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); d=b[28+n:]
    for nd in j['nodes']:
        if nd.get('name','').startswith('far'):
            a=j['accessors'][j['meshes'][nd['mesh']]['primitives'][0]['attributes']['POSITION']]; v=j['bufferViews'][a['bufferView']]; return np.frombuffer(d,'f4',a['count']*3,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,3)
G=glb(R+'machines/model/giant.glb'); rng=np.random.default_rng(1); 
bend=lambda x:5*np.sin(x*.0113)+3*np.sin(x*.0271+1.3)
def pd(x): q=((x/420)%1-.5)*420; e=210-(np.sqrt(q*q+144)-12); return 210-(np.sqrt(e*e+144)-12)
def raw(a,base): return np.interp(a,[-175,-60,-46,-21,-6,8,28,75],[2,1,.88,.72,.565,.455,.37,base])
def prof(f,w,x):
    A=f['A'][w*4:w*4+4]; B=f['B'][w*4:w*4+4]; a=pd(x-A[2])-A[3]; b=sum(k*raw(a+o,B[0]) for o,k in[(-7,1),(-3.5,2),(0,2),(3.5,2),(7,1)])/8; t=T0[int(np.clip(b/2*191,0,191))]; H=A[1]; reach=11*min(H/7,1)**1.5; return (np.arange(512)/511-.5)*104+A[0]+bend(x)+reach*t[:,0], H*t[:,1], H
def scene(sp,W=640,Hh=360):
    t,ahead,y,behind,size,bank,yaw,pitch=map(float,sp.split(',')); f=F[int(t*60)]; r=np.array(f['pos']); d=np.sign(f['vel'][0]); w=min(range(8),key=lambda i:abs(r[2]-f['A'][i*4]-bend(r[0]))+(100 if f['A'][i*4+1]<3 else 0))
    c=f['cam']; p=np.array(c['pos']); z=-np.array(c['fwd']); z/=np.linalg.norm(z); X=np.cross(c['up'],z); X/=np.linalg.norm(X); Y=np.cross(z,X); k=Hh/2/np.tan(c['fov']/2)
    im=np.zeros((Hh,W,3)); zb=np.full((Hh,W),1e9)
    def put(P,C,s=0,test=True):
        q=P-p; dz=-(q@z); ok=dz>.5; u=(W/2+k*(q@X)[ok]/dz[ok]).astype(int); v=(Hh/2-k*(q@Y)[ok]/dz[ok]).astype(int); C=C[ok]; D=dz[ok]
        for a in range(-s,s+1):
            for b in range(-s,s+1):
                uu,vv=u+a,v+b; g=(uu>=0)&(uu<W)&(vv>=0)&(vv<Hh); o=np.argsort(-D[g]); ui,vi=uu[g][o],vv[g][o]; im[vi,ui]=C[g][o] if test else im[vi,ui]*.0+C[g][o]
    S=[]; 
    for x in r[0]+d*np.arange(-14,130,.35):
        zz,yy,H=prof(f,w,x); m=np.linspace(0,511,900); S.append(np.stack([np.full(900,x),np.interp(m,np.arange(512),yy),np.interp(m,np.arange(512),zz)],1))
    S=np.concatenate(S); h=np.clip(S[:,1]/9,0,1)[:,None]; put(S,(40+120*h)*np.array([.5,1,1]),1)
    x=r[0]+d*ahead; zz,yy,H=prof(f,w,x); tip=int((.5-1.2*11/104)*511); i=tip+int(np.argmax(yy[tip:][::-1]>=min(y,H*.8))) if 0 else next(i for i in range(330,200,-1) if yy[i]>=np.clip(y,.1*H,.7*H))
    P0=np.array([x,y,zz[i]-behind]); bk,yw,pt=np.radians([bank,yaw,pitch]); fw=np.array([d*np.cos(yw),0,np.sin(yw)]); fw=fw*np.cos(pt)+np.array([0,np.sin(pt),0]); up=np.array([0,1.,0]); si=np.cross(up,fw); si/=np.linalg.norm(si); up=np.cross(fw,si); toward=np.sign(si[2]); up2=up*np.cos(bk)+si*np.sin(bk)*toward; si2=np.cross(up2,fw)
    M=np.stack([si2,up2,fw]); tri=G; V=(tri*size)@M+P0; V=np.concatenate([V,V[:-1]*.5+V[1:]*.5])
    ins=np.zeros(len(V),bool); xs=np.round(V[:,0]*2)/2
    for xv in np.unique(xs):
        zz,yy,H=prof(f,w,xv); g=xs==xv; pz,py=V[g,2],V[g,1]; cr=np.zeros(g.sum(),int)
        a0=yy[:-1][None];a1=yy[1:][None];z0=zz[:-1][None];z1=zz[1:][None]; cond=(z0>pz[:,None])!=(z1>pz[:,None]); yc=a0+(pz[:,None]-z0)/np.where(z1==z0,1e-6,z1-z0)*(a1-a0); cr=(cond&(yc>py[:,None])).sum(1); ins[g]=cr%2==1
    q=np.linalg.norm(V-p,axis=1); s=np.clip((q-8)/50,0,1)[:,None]; C=np.where(ins[:,None],np.array([10,30,60])+s*np.array([10,80,90]),np.array([230,40,20])); hd=np.concatenate([G,G[:-1]*.5+G[1:]*.5]); en=np.stack([np.sign(hd[:,0])*.976,np.full(len(hd),.098),np.full(len(hd),.195)],1)@M; look=(en*(p-V)).sum(1)/q>.35; C=np.where(((np.hypot(np.abs(hd[:,0])-5,hd[:,2]-7.75)<1.0)&look)[:,None],[255,230,0],C); put(V,C.astype(float),1)
    put(np.array([r+[0,.5*k,0] for k in range(4)]),np.tile([255.,255,255],(4,1)),2); print(sp,'outside %.0f %%'%(100*(1-ins.mean())),'H %.1f'%H); return im
L=[scene(s) for s in sys.argv[2].split(';')]; n=3; Hh,W=L[0].shape[:2]; o=np.zeros((-(-len(L)//n)*Hh,n*W,3),'u1')
for i,a in enumerate(L): o[i//n*Hh:(i//n+1)*Hh,i%n*W:(i%n+1)*W]=np.clip(a,0,255)
Image.fromarray(o).save(sys.argv[1])
