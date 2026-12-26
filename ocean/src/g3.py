import sys; sys.path.insert(0,'src'); from ed import E
s=open('water.gdshaderinc').read(); i=s.index(' if(under_s>0.5&&cut>0.0) alpha*='); j=s.index('\n',i); s=s[:i]+s[j:]; open('water.gdshaderinc','w').write(s)
E('water.gdshaderinc',[
 ('#define THICK(la) clamp(((la)+grain-1.0+c_*1.22)/0.42,0.0,1.4)*smoothstep(0.0,0.07,c_)','float net=foamy?smoothstep(0.60,0.92,l2.r*mix(1.0,0.50,netN)+l3*0.50*netN)*smoothstep(0.05,0.40,c_)*(0.34+0.30*bl.b):0.0;                 // thin threads between the patches\n	#define THICK(la) max(clamp(((la)+grain-1.0+c_*1.30)/0.72,0.0,1.4),net)*smoothstep(0.0,0.07,c_)'),
 ('c_=max(cov,wv*0.98)','c_=max(cov,min(wv*1.18,1.0))'),
 ('fd=alb*wrap*thruF','fd=0.76*alb*wrap*thruF'),
 ('float cT=0.20+0.40*smoothstep(0.66,0.92,b)+0.30*exp(-ld*0.7)','float cT=0.24+0.38*smoothstep(0.66,0.92,b)+0.50*exp(-ld*0.75)*smoothstep(0.52,0.66,b)'),
])
E('white.gdshader',[
 ('varying float vLip;','varying float vLip; varying vec3 vL0;'),
 ('rr=H*(0.016+0.070*smoothstep(0.60,0.90,b))*smoothstep(0.50,0.64,b)*(0.55+0.9*n1);','rr=H*(0.030+0.085*smoothstep(0.58,0.90,b))*smoothstep(0.48,0.60,b)*(0.60+0.8*n1);'),
 ('q=vec2(c.x*1.15,c.y*0.95+0.15)*rr*(0.6+0.9*n2);','q=vec2(c.x,c.y*1.25)*rr;'),
 ('vW=vec3(x,q.y+t*4.0,q.x-t*1.5);','vL0=vec3(x,q.y,q.x);'),
])
s=open('white.gdshader').read(); a='	/* foam is where noise + depth under the hull > limit */'; assert s.count(a)==1
s=s.replace(a,'''	if(lp){          // the end of the lip: no surface, but a cloud of strings and drops. Density is added up along the ray through the roll
		float rr=vD.y,bb=dot(vec2(V.y/1.5625,V.z),vL0.yz),aa=dot(V.yz,vec2(V.y/1.5625,V.z)),len=min(2.0*bb/max(aa,0.02),rr*5.0),lodl=clamp(log2(dist/14.0),0.0,5.0),tau=0.0,li=0.0,t=g_time.x; float ds=len/7.0; if(len<=0.0) discard;
		for(int i=0;i<7;i++){ vec3 p=vL0-V*ds*(float(i)+0.5); float rad=length(vec2(p.y*0.8,p.z))/rr; vec3 q=vec3(p.x,p.y*0.42+t*2.6,p.z*0.9-t*0.7); float n=textureLod(puff_tex,q/4.3,lodl).r*0.50+textureLod(puff_tex,q/1.37+0.3,lodl).g*0.34+textureLod(puff_tex,q/0.47+0.6,lodl+0.5).g*0.16,de=max(n-0.40-0.42*rad*rad,0.0); float ab=de*ds*(9.0/max(rr,0.25)); li+=exp(-tau)*ab*(0.55+0.45*(1.0-rad)); tau+=ab; }
		float al=(1.0-exp(-tau))*born; if(al<0.02) discard; float k=li/max(tau,1e-3),fw=pow(clamp(dot(-V,L)*0.5+0.5,0.0,1.0),3.0); vec3 am=amb[2]*vec3(0.92,0.98,1.04); am=mix(am,vec3(dot(am,vec3(0.2126,0.7152,0.0722)))*vec3(1.05,1.18,1.22),0.85);
		EMISSION=am*(0.42+0.40*k); sA=vec3(0.30,0.32,0.32)*fw*exp(-tau*0.7)+vec3(0.05,0.075,0.075); sB=vec3(0.34)*k; ALBEDO=vec3(1.0); METALLIC=0.0; SPECULAR=0.0; ROUGHNESS=1.0; ALPHA=al; NORMAL=normalize((VIEW_MATRIX*vec4(N,0.0)).xyz); }
	else {
'''+a)
k='ALPHA=al; NORMAL=normalize((VIEW_MATRIX*vec4(N,0.0)).xyz); }\nvoid light'; assert s.count(k)==1; s=s.replace(k,'ALPHA=al; NORMAL=normalize((VIEW_MATRIX*vec4(N,0.0)).xyz); } }\nvoid light'); open('white.gdshader','w').write(s)
