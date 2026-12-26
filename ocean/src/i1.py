import sys,re; sys.path.insert(0,'src'); from ed import E
# ---------------- water: back of the sheet
E('water.gdshaderinc',[
 ('if(inside&&b<0.90&&ld<5.0){ backS=true;','if(under<0.5&&below&&(!inside||(b<0.90&&ld<5.0))){ backS=!open&&lip>0.3;'),
 # man in the foam: nets instead of a clean hole
 ('(1.0-0.85*man.w*smoothstep(2.4,0.7,distance(vPos,man.xyz)+0.9*(l1.b-0.5)))','(1.0-0.42*man.w*smoothstep(3.4,0.5,distance(vPos,man.xyz)+1.4*(l1.b-0.5)))'),
])
E('ocean.gd',[('	if Shot.arg("noshell")','	if Shot.arg("odebug") != "": _all("debug", int(Shot.arg("odebug")))\n	if Shot.arg("noshell")'),
 ('m_white.set_shader_parameter("foam_b", FOAM_B);','m_white.set_shader_parameter("foam_b", FOAM_B); m_white.set_shader_parameter("foam_a", FOAM_A);')])
# ---------------- white water
s=open('white.gdshader').read()
def R(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
R('uniform sampler2D foam_b','uniform sampler2D foam_a : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D foam_b')
# the back of the roll lies on the water, so nobody looks through it at the sea behind; the roll grows out of the falling sheet
a='D=vec4(b,n,v,H); return vec3(x,H*h.y'
R(a,'''{ float w=smoothstep(0.42,0.66,v)*smoothstep(0.92,1.04,b),u0=h.x*H/WL+0.5; if(w>0.0){ u0-=waveReach(H)*waveTab(g_table0,u0,b).x/WL; u0=h.x*H/WL+0.5-waveReach(H)*waveTab(g_table0,u0,b).x/WL; float ys=waveTab(g_table0,u0,b).y,over=0.055*(1.0-0.6*d)*(0.4+1.2*n)*smoothstep(1.0,0.8,v); h.y=mix(h.y,min(h.y,ys+over),w); } h.y*=mix(0.88,1.0,smoothstep(0.84,1.0,b)); }
	'''+a)
i=s.index('/* p = place from the core of the roll.') if '/* p = place from the core of the roll.' in s else s.index('vec3 rol(vec3 p')
j=s.index('vec3 ambAt(vec3 n)',i)
s=s[:i]+'''/* p = place from the core of the roll. roll 1: angle, radius and x, so the foam turns with the wave. roll 0: foam that lies on the water behind */
vec3 rol(vec3 p,float roll){ return roll>0.5?vec3(p.x,(atan(p.y,p.z)-mod(g_time.x*1.35,6.2831853))*0.15915494,length(p.yz)):p; }
/* billows, tile T metres. The mipmap fits the size of a pixel, so there is no grain */
float bil(vec3 q,float T,float n,float o,float lb,float roll){ return textureLod(puff_tex,roll>0.5?vec3(q.x/T+o,q.y*n,q.z/T+o):vec3(q.x/T+o,q.y/T,q.z/T+o),max(lb-log2(T),0.0)).b; }
float foam(vec3 p,float lb,float r){ vec3 q=rol(p,r); q.z-=g_time.x*0.12; return bil(q,11.0,2.0,0.0,lb+0.8,r)*0.60+bil(q,4.7,5.0,0.3,lb+0.8,r)*0.29+0.075; }                 // big round heads: the march follows them
float fineFoam(vec3 p,float lb,float r){ vec3 q=rol(p,r); q.z-=g_time.x*(0.12+0.25*r); return bil(q,2.3,9.0,0.7,lb+0.5,r)*0.62+bil(q,0.95,22.0,0.2,lb+0.7,r)*0.38; }          // small heads on the big ones
'''+s[j:]
i=s.index('	/* foam is where noise + depth under the hull > limit */'); j=s.index('\nvoid light',i)
s=s[:i]+'''	/* foam is where billows + depth under the hull > limit */
	float side=smoothstep(0.0,0.08,v)*smoothstep(1.0,0.70,v),old=smoothstep(1.15,2.0,b),lb=log2(max(dist,1.0)*0.19),ball=1.0-smoothstep(0.85,0.91,b),ro=v+(rg-0.5)*0.22<0.58?1.0:0.0; vec3 q0=ro>0.5?vW:vPos,d=-V,ld=L;          // the front turns as one body around the core of the roll; the back is foam that stays behind on the water
	float dz=max(nv,0.36),lz=-dot(L,N),bk=smoothstep(0.50,0.75,v),thr=mix(1.30,0.98,side)+old*mix(0.10,0.30,bk);
	const float DK=1.0; float TH=THK,st=TH/dz/float(steps),z=st*0.5,best=-1.0,zh=-1.0,zp=0.0;
	#define FO(z,o) (foam(q0+d*(z)+ld*(o),lb,ro)+DK*((z)*dz+lz*(o))/TH-thr)
	for(int i=0;i<steps;i++){ float f=FO(z,0.0); best=max(best,f); if(f>0.0){ zh=z; break; } zp=z; z+=st*(0.40+1.2*float(i)/float(steps)); }
	float al=1.0; if(zh<0.0){ al=smoothstep(-0.20,0.0,best); zh=zp; } else { float lo=zp,hi=zh; for(int i=0;i<4;i++){ float m=0.5*(lo+hi); if(FO(m,0.0)>0.0) hi=m; else lo=m; } zh=hi; }
	float gr=fineFoam(q0+d*zh,lb,ro); zh=max(zh+(0.5-gr)*0.26/max(dz,0.45),0.0); vec3 p=q0+d*zh; gr=fineFoam(p,lb,ro);
	// where the roll begins and ends the closed foam opens into nets: the same lace that lies on the water
	float solid=smoothstep(0.78,0.93,b)*smoothstep(0.0,0.16,v)*(1.0-smoothstep(0.62,0.97,v))*(1.0-0.75*smoothstep(1.2,1.95,b))*smoothstep(0.02,0.55,nv+0.5*(gr-0.5))*(1.0-0.8*(1.0-born)); vec3 wp=vPos-V*zh; vec2 la=vec2(wp.x,wp.z+0.6*wp.y); float lace=texture(foam_a,la/5.3).r*0.55+texture(foam_a,vec2(la.x*0.93+la.y*0.36,la.y*0.93-la.x*0.36)/1.87+0.37).r*0.45,cl=1.0-solid*1.35;
	al*=smoothstep(cl-0.10,cl+0.22,lace*0.80+gr*0.20)*smoothstep(0.0,0.25,born); if(al<0.02) discard;
	// soft, round light: slope of the billows, large ones first
	float e=max(0.22,dist*0.004),e2=max(0.07,dist*0.003),c0=foam(p,lb,ro); vec3 g=(vec3(foam(p+vec3(e,0.0,0.0),lb,ro),foam(p+vec3(0.0,e,0.0),lb,ro),foam(p+vec3(0.0,0.0,e),lb,ro))-c0)/e*1.0+(vec3(fineFoam(p+vec3(e2,0.0,0.0),lb,ro),fineFoam(p+vec3(0.0,e2,0.0),lb,ro),fineFoam(p+vec3(0.0,0.0,e2),lb,ro))-gr)/e2*0.085; vec3 nf=normalize(N*(DK/TH)-g); nf=normalize(mix(N,nf,0.80));
	float nearF=smoothstep(14.0,4.0,dist),oc=0.5; if(nearF>0.0){ vec2 uv=la/0.8; vec4 c=textureLod(foam_b,uv,log2(max(dist,0.5))+0.6); oc=mix(0.5,c.b,nearF); vec3 ta=normalize(cross(N,vec3(1.0,0.0,0.0))+1e-4); nf=normalize(nf+(vec3(1.0,0.0,0.0)*(c.x*2.0-1.0)+ta*(c.y*2.0-1.0))*0.30*nearF); }                 // bubbles, only from near
	float dep=clamp(zh*dz/TH,0.0,1.0),crest=smoothstep(0.10,0.75,c0-0.10)*0.7+smoothstep(0.1,0.8,gr)*0.3,h1=max(FO(zh,0.35),0.0),h2=max(FO(zh,1.2),0.0),sh=0.34+0.66*exp(-h1*2.6-h2*2.4),ndl=dot(nf,L),form=smoothstep(-0.45,0.25,dot(N,L));
	float ao=(1.06-0.42*dep)*mix(0.66,1.10,crest)*mix(0.80,1.0,smoothstep(-0.6,0.6,nf.y))*mix(1.0,0.72+0.56*oc,nearF),y=clamp(vPos.y/max(vD.w*0.7,1.0),0.0,1.0),fw=pow(clamp(dot(-V,L)*0.5+0.5,0.0,1.0),3.0); vec3 alb=mix(vec3(0.74,0.86,0.87),vec3(0.96,0.965,0.96),clamp(crest*1.5+0.10-0.35*dep,0.0,1.0));       // the creases are wet: a little of the colour of the water
	vec3 am=mix(ambAt(nf),amb[2]*vec3(0.92,0.98,1.04),0.45); am=mix(am,vec3(dot(am,vec3(0.2126,0.7152,0.0722)))*vec3(1.10,1.24,1.33),0.80);
	EMISSION=alb*am*ao*mix(0.95,1.12,y)*mix(1.0,0.62,ball); sB=0.80*alb*max((ndl+0.45)/1.45,0.0)*sh*mix(form,1.0,0.30)*mix(0.78,1.0,crest)*mix(1.0,0.07,ball);        // no sun reaches the ball in the tube
	sA=alb*(vec3(0.34,0.36,0.36)*fw*smoothstep(0.15,1.0,y)*(0.30+0.70*exp(-h2*2.0))*(1.0-0.5*dep)*(1.0-ball)+vec3(0.070,0.086,0.090)*ao+vec3(0.030,0.105,0.098)*ao*(0.25+0.75*y)*ball);        // light that runs through the foam from behind, and light that bounces inside it
	ALBEDO=vec3(1.0); METALLIC=0.0; SPECULAR=0.0; ROUGHNESS=1.0; ALPHA=al; NORMAL=normalize((VIEW_MATRIX*vec4(N,0.0)).xyz); } }'''+s[j:]
open('white.gdshader','w').write(s)
