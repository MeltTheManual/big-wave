// Outer hull of the rolling foam that ocean/white.gdshader draws, (z,y) in wave heights from the wave centre. v = 0 front toe, .55 top. Keep it like there.
vec2 foamHull(float v,float b){ float d=clamp(b-1.0,0.0,1.0),yt=mix(0.74,0.2,pow(d,0.75))+0.13-0.04*d,zf=0.78-0.12*d,zt=-0.42,a=v/0.55*1.5707963,c=cos(a),s=sin(a); return vec2(zt+(zf-zt)*pow(max(c,0.0)+1e-4,0.75)+0.10*yt*sin(2.0*a),yt*pow(max(s,0.0)+1e-4,0.85)); }
// Birth place and speed of the water that flies from a breaking wave. No CPU data: number of the instance + hash + wave model.
struct Shot { vec3 p,vb,v,air; float k,g,a,life,kind,W,gw,gm,al,seed,f0,asp; bool on; };
Shot shotOf(int id,int per_wave,int n1,int n2,vec3 cam,bool drops){
	Shot s; s.on=false; int sl=id/per_wave,i=id-sl*per_wave,k=waveSlot(sl); vec4 A=waveA(k),B=waveB(k); if(A.y<3.0) return s;
	float len,sc,near_,seed; if(i<n1*4/10){ len=34.0; sc=0.62; near_=0.0; seed=4.0; } /* close to the camera: many small pieces, so that near white water never has a clean outline */ else if(i<n1){ len=130.0; sc=1.0; near_=0.0; seed=1.0; } else if(i<n1+n2){ len=560.0; sc=1.9; near_=54.0; seed=2.0; } else { len=2400.0; sc=4.0; near_=240.0; seed=3.0; }
	float n=float(i)+seed*5003.0; vec3 h=hash32(vec2(n,B.y*3.7+0.5)); float T=mix(0.9,1.7,h.x),cy=fx_time/T+h.y*17.0,c=floor(cy),a=(cy-c)*T; vec3 r=hash32(vec2(n+0.31,mod(c,512.0)+B.y)),q=hash32(vec2(n*1.7+9.1,mod(c,512.0)*1.3+4.0)),g3=hash32(vec2(n*0.73+3.3,mod(c,512.0)*2.1+7.0));
	float x=len*(r.x+floor(cam.x/len-r.x+0.5)),dx=abs(x-cam.x),al=1.0-smoothstep(0.38,0.5,dx/len); if(near_>0.0) al*=smoothstep(near_*0.75,near_,dx); float dummy_=0.0;
	float tb=g_time.x-a; back(A,B,a); float e=r.y;
	if(e>=0.25&&e<0.60){ // lip, landing and spit live only near the break: put them there and not along the whole crest
		float at=e<0.34?mix(-60.0,3.0,h.y):e<0.56?mix(-66.0,-29.0,h.y):mix(-60.0,-26.0,h.y), pd=A.w+at; if(pd<0.5||pd>205.0) return s; float sg=h.z<0.5?-1.0:1.0,off=210.0+sg*sqrt((pd+12.0)*(pd+12.0)-144.0),kk=floor((cam.x-A.z-off)/420.0+0.5); if(seed==3.0) kk+=floor(r.x*5.0)-2.0;
		x=A.z+off+kk*420.0; dx=abs(x-cam.x); al=1.0-smoothstep(0.38,0.5,dx/len); if(near_>0.0) al*=smoothstep(near_*0.75,near_,dx); }
	if(al<=0.0) return s; vec3 ph=wavePhase(x,A,B); float b=ph.x,H=ph.y; if(b<0.23||H<2.5) return s;
	float side=sign(peakDist(x+2.0-A.z)-peakDist(x-2.0-A.z)+1e-5),pit=smoothstep(0.50,0.62,b)*(1.0-smoothstep(1.0,1.08,b)),hit=smoothstep(0.77,0.84,b)*(1.0-smoothstep(1.02,1.14,b)),white=smoothstep(0.97,1.06,b),age=clamp(b-1.0,0.0,1.0),po=pow(1.0-age,1.3);
	float gu=gnoise(vec2(x*0.075+B.y,tb*0.55))+0.5*gnoise(vec2(x*0.23-B.y,tb*1.1)),gust=smoothstep(-0.45,0.75,gu); vec4 cr=crestAt(b); float ut=0.5-1.2*11.0/WL,u=cr.x; vec3 o=vec3(0.0); al*=smoothstep(2.5,6.0,H); float hs=clamp(H/9.0,0.5,1.25); vec3 at_=vec3(-1e9);
	s.kind=0.0; s.vb=vec3(0.0,0.0,CEL); s.air=WIND; s.k=1.8; s.g=4.0; s.life=T; s.W=0.5; s.gw=1.0; s.gm=0.6; s.f0=0.12; s.asp=1.0; s.v=vec3(0.0);
	if(e<0.17){ // the crest feathers: thin fingers stand up from the edge and are blown over the back
		float p=smoothstep(0.24,0.36,b)*(1.0-smoothstep(0.98,1.04,b)); u=cr.x+(q.x-0.4)*0.003; o.y=-0.12; s.v=vec3((q.y-0.5)*4.0+gu*3.0,mix(2.5,9.0,q.z*q.z)*(0.5+0.7*gust)*mix(0.85,1.4,pit),-2.0*g3.x); s.vb.z=11.0; s.k=1.9; s.g=2.6; s.air=LIFT; s.W=mix(0.35,1.0,g3.y); s.life=T*0.62; s.gw=0.8; s.gm=0.7; al*=p*(0.15+0.85*gust)*mix(0.7,1.3,pit); }
	else if(e<0.25){ // mist that hangs behind the crest
		float p=smoothstep(0.33,0.52,b)*(1.0-smoothstep(1.0,1.2,b)); s.kind=2.0; s.asp=2.2; s.v=vec3(gu*3.0,1.5+3.5*g3.x+2.0*pit,-2.0); s.vb.z=9.0; s.k=2.4; s.g=0.7; s.air=LIFT; s.W=mix(0.6,1.4,g3.y); s.gw=0.15; s.gm=0.36; al*=p*(0.1+0.9*gust); }
	else if(e<0.34){ // pieces that fall with the thrown lip, torn back by the wind
		u=lipEdge(x,b,B)+(q.x-0.3)*0.008; s.kind=q.y<0.5?0.0:1.0; s.vb=vec3(side*1.5,0.0,14.5+3.0*g3.y); s.v=vec3((q.z-0.5)*3.0,-1.0-5.0*g3.x*smoothstep(0.62,0.8,b)+1.5*(1.0-smoothstep(0.55,0.7,b)),-3.0*q.y); s.k=0.55; s.g=8.5; s.W=mix(0.16,0.5,q.z); s.life=T*0.6; s.gw=1.3; s.gm=0.35; al*=pit*0.9; }
	else if(e<0.56){ // the lip lands: it throws the water of the flat up and forward
		u=ut; o=vec3(0.0,-0.93*H*cr.w*(1.0-smoothstep(0.96,1.04,b)),0.6+1.4*g3.y); s.vb=vec3(side*2.0,0.0,13.5); s.air=vec3(0.3,0.0,6.0); s.k=0.95; s.g=8.6; float up=q.z; s.v=vec3(side*4.0*q.x+(q.y-0.5)*8.0,mix(4.5,18.0,up*up)*hs*(0.8+0.35*gu),mix(7.0,1.0,up)+(g3.x-0.5)*5.0);
		s.kind=g3.z<0.5?0.0:g3.z<0.78?1.0:2.0; s.W=s.kind<0.5?mix(0.8,2.4,g3.y):mix(1.2,3.0,g3.y); s.life=T*(s.kind>1.5?1.0:0.85); s.gw=2.0; s.gm=0.8; if(s.kind>1.5){ s.k=1.8; s.g=1.6; s.gw=0.3; s.gm=0.75; } if(s.kind>0.5) s.v*=0.75; al*=hit; }
	else if(e<0.60){ // spit: air and mist blown out of the mouth of the tube, in puffs
		if(b<0.70||b>1.0) return s; float pul=smoothstep(0.35,0.95,sin(tb*1.05+B.y*9.0+side)); u=cr.x+0.055; s.v=vec3(side*mix(16.0,30.0,q.x),(q.y-0.35)*5.0,(q.z-0.5)*3.0); o=vec3(0.0,(q.z-0.3)*1.5-0.3*H,0.0); s.k=1.5; s.g=1.4; s.air=vec3(0.0,0.0,2.0); s.kind=g3.x<0.3?0.0:2.0; s.W=mix(0.9,2.0,g3.y); s.asp=2.6; s.gw=0.10; s.gm=0.24; al*=pul*smoothstep(0.70,0.80,b); }
	else { // rolling white water: lumps, jets and drops thrown from the front, mist over it
		if(white<0.05) return s; { float v=q.y<0.35?mix(0.02,0.14,q.y/0.35):mix(0.14,0.60,(q.y-0.35)/0.65),bm=max(b,1.0); vec2 h0=foamHull(v,bm),h1=foamHull(min(v+0.03,0.62),bm),tn=normalize(h1-h0+vec2(-1e-4,0.0)); h0+=vec2(tn.y,-tn.x)*0.09; at_=vec3(x,H*h0.y,A.x+waveBend(x)+H*h0.x); } u=cr.x+mix(-0.006,0.050,q.y); s.vb.z=13.5; s.air=vec3(0.3,0.0,5.0); s.k=0.8; s.g=8.8; s.kind=q.x<0.42?0.0:q.x<0.72?1.0:2.0; float up=g3.x*g3.x; s.v=vec3((q.z-0.5)*5.0,mix(2.8,12.5,up)*(0.35+0.65*po)*(0.75+0.45*gust)*hs,1.5+4.0*g3.y); s.W=mix(0.6,1.9,g3.y)*(0.6+0.4*po); s.life=T*0.7; s.gw=2.4; s.gm=0.8; o.y=-0.15;
		if(s.kind>1.5){ s.v=vec3((q.z-0.5)*3.0,mix(1.0,5.0,g3.x)*(0.4+0.6*po),-4.0); s.air=WIND*0.5; s.k=1.5; s.g=0.9; s.W=mix(0.9,2.0,g3.y); s.life=T; s.gw=0.2; s.gm=0.5; al*=0.5+0.5*gust; } if(seed>3.5) al*=1.6; al*=white*(0.18+0.82*po); }
	if(e<0.34) al*=1.0-tube_in;
	if(a>=s.life) return s; s.p=at_.x>-1e8?at_:onWave(x,u,ph,A,tb)+o; s.a=a; s.W*=sc; s.v*=1.0+0.12*(sc-1.0); s.al=al; s.seed=fract(h.z+r.z); s.on=true; return s; }
