import sys; sys.path.insert(0,'src'); from ed import E
s=open('water.gdshaderinc').read()
for a in ['fr=detail>1?10.0:5.0','detail>1?smoothstep(260.0,180.0,dist)','(detail>1?smoothstep(70.0,45.0,dist)','if(dist<(detail>1?95.0:28.0)){ float w=detail>1?1.0']:
    assert s.count(a)==1,(s.count(a),a); s=s.replace(a,a.replace('detail>1','detail>2'))
i=s.index('	{ float rl=clamp(1.0+face*'); j=s.index('\n',i)+1
s=s[:i]+'''	{ float rl=1.0+face*smoothstep(0.62,0.80,N0.y)*(1.0-smoothstep(0.30,0.36,b))*clamp(dot(s1,vec2(0.7,-1.8)),-0.13,0.15); body_s*=rl; body_d*=rl; body_a*=rl; }          // only on the flat part of a young wave: soft, long changes of the light
'''+s[j:]
open('water.gdshaderinc','w').write(s)
E('water.gdshaderinc',[
 ('inside=!open&&lip>0.3&&below,backS=false;','inside=!open&&lip>0.3&&below,backS=false,turned=false;'),
 ('{ backS=!open&&lip>0.3;','{ backS=!open&&lip>0.3; turned=b<0.68;'),
 ('float back=smoothstep(0.30,-0.30,ndl0+0.25*(ndl-ndl0)),','float back=turned?0.85:smoothstep(0.30,-0.30,ndl0+0.25*(ndl-ndl0)),'),
 ('	// ---- light from inside the water\n','	if(turned) path=min(path,0.6);                      // the back of the thin sheet, seen from the air: the same light runs through it\n	// ---- light from inside the water\n'),
])
