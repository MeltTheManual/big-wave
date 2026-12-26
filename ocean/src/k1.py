import sys,re; sys.path.insert(0,'src'); from ed import E
s=open('water.gdshaderinc').read(); n=0
for a in ['smoothstep(detail>2?17.0:11.0,4.0,dist)','sd=detail>2?70.0:22.0','smoothstep(detail>2?48.0:30.0,12.0,dist)','fr=detail>2?10.0:5.0','detail>2?smoothstep(260.0,180.0,dist)','(detail>2?smoothstep(70.0,45.0,dist)','if(dist<(detail>2?95.0:28.0)){ float w=detail>2?1.0']:
    assert s.count(a)==1,(s.count(a),a); s=s.replace(a,a.replace('detail>2','detail>1')); n+=1
open('water.gdshaderinc','w').write(s); print(n)
E('water.gdshaderinc',[
 # small waves on the face change the light that runs through the wave: fine ripples also where neither sun nor sky is mirrored
 ('	// ---- how much foam\n','	{ float rl=clamp(1.0+face*(1.0-lip)*dot(sF,vec2(1.3,-3.4)),0.45,1.9); body_s*=rl; body_d*=rl; body_a*=mix(1.0,rl,0.8); }\n	// ---- how much foam\n'),
 # cells: more threads between the patches, holes inside them, thicker knots
 ('smoothstep(0.58,0.86,l2.r*mix','smoothstep(0.50,0.80,l2.r*mix'),('*(0.50+0.42*bl.b):0.0;','*(0.58+0.46*bl.b):0.0;'),
 ('grain=(l3-0.5)*0.34*netN','grain=(l3-0.5)*0.46*netN'),
 ('bub=mix(0.24+1.52*occ,1.0,lodW*0.5)','bub=mix(0.12+1.72*occ,1.0,lodW*0.5)'),
])
E('ocean.gd',[('[6, 8, 9, 30]','[6, 8, 14, 30]')])
E('white.gdshader',[
 ('return bil(q,2.3,9.0,0.7,lb+0.5,r)*0.62+bil(q,0.95,22.0,0.2,lb+0.7,r)*0.38; }','float f=bil(q,2.3,9.0,0.7,lb+0.5,r)*0.62+bil(q,0.95,22.0,0.2,lb+0.7,r)*0.38; if(steps>12&&lb<2.3) f+=(bil(q,0.41,50.0,0.6,lb+0.7,r)-0.5)*0.26*(1.0-smoothstep(1.4,2.3,lb)); return f; }'),
 ('nearF=smoothstep(14.0,4.0,dist)','nearF=smoothstep(24.0,6.0,dist)'),
])
