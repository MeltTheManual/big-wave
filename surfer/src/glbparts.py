# glbparts.py <glb>: loose parts of the first mesh: triangles, bounds, main bone, colour
import json,struct,sys,numpy as np
b=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); bin=b[28+n:]
def acc(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t={5126:np.float32,5121:np.uint8,5123:np.uint16,5125:np.uint32}[a['componentType']]; c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
    return np.frombuffer(bin,t,a['count']*c,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
pr=j['meshes'][0]['primitives'][0]; p=pr['attributes']; P=acc(p['POSITION']); C=acc(p['COLOR_0']); C=C/np.iinfo(C.dtype).max; Jn=acc(p['JOINTS_0']); W=acc(p['WEIGHTS_0']); F=acc(pr['indices']).reshape(-1,3).astype(int); names=[j['nodes'][k]['name'] for k in j['skins'][0]['joints']]
_,w=np.unique(np.round(P,5),axis=0,return_inverse=True); w=w.ravel(); par=np.arange(w.max()+1)
def r(i):
    while par[i]!=i: par[i]=par[par[i]]; i=par[i]
    return i
for a,c,d in w[F]: par[r(c)]=r(a); par[r(d)]=r(a)
lab=np.array([r(i) for i in w]); 
for l in np.unique(lab):
    k=lab==l; f=(lab[F[:,0]]==l).sum()
    if f<3: continue
    bone=np.bincount(Jn[k][np.arange(k.sum()),W[k].argmax(1)]).argmax(); print(f,P[k].min(0).round(3),P[k].max(0).round(3),names[bone],C[k].mean(0).round(2))
