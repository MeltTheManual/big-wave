import re
s=open('water.gdshaderinc').read()
def R(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:100]); s=s.replace(a,b)
def cut(a,b,new):
    global s
    i=s.index(a); j=s.index(b,i); s=s[:i]+new+s[j:]
# ---- vertex: lumps of foam on the broken wave, uneven tip of the lip
R('o.E=vec4(tr,s.y01,ch,dq); n=s.n;','''o.E=vec4(tr,s.y01,ch,dq); n=s.n;
		float ltip=s.lip*smoothstep(0.52,0.78,s.b)*(1.0-smoothstep(0.92,1.0,s.b))*exp(-dq*dq*18.0),lf=s.foam*smoothstep(0.9,1.02,s.b); if(ltip>0.01||lf>0.01){ float h1=textureLod(foam_a,vec2(r.x/9.0,g_time.x*0.05+B.y),5.0).r-0.5,h2=textureLod(foam_a,vec2(r.x/3.1+0.3,g_time.x*0.13+B.y),6.0).r-0.5; o.pos+=vec3(0.0,0.5,1.0)*ltip*(h1*1.5+h2*0.7); o.pos.y+=lf*lumpAt(r); }                     // the tip is never one straight line; foam on a broken wave has height''')
R('struct Sf {','/* height of the foam lumps on a broken wave, m */\nfloat lumpAt(vec2 r){ return 0.55*(textureLod(foam_a,r/vec2(17.0,13.0),6.0).b-0.4)+0.34*(textureLod(foam_a,r/6.1+0.3,6.0).r-0.5); }\nstruct Sf {')
# ---- one coordinate on the falling sheet instead of the per-triangle switch
cut('	// the raw edge of the sheet:','#ifndef NEAR\n	if(near_rect.z','')
R('vec2 rl=open||strip?r:vec2(r.x,r.y-vE.w*WH0+ld); vec2 lx=dFdx(rl),ly=dFdy(rl); float under_s','vec2 sh0=vec2(vPos.x,open?0.0:(vPos.y-0.8*(vPos.z-r.y+q*WH0))*0.78),sc_=sh0+vec2(0.0,mod(t*3.4,1060.0)),shx=dFdx(sh0),shy=dFdy(sh0);          // sc_ = metres on the falling sheet: along the crest, and down to the tip on both sides. Rest coordinates are stretched up to 16 times there. The pattern runs with the water\n	float under_s')
R('step(0.0,vE.w),thrown=smoothstep(0.45,0.6,b)*lip;','step(0.0,vE.w),thrown=smoothstep(0.45,0.6,b)*lip,onS=open?0.0:lip*smoothstep(0.50,0.62,b)*(1.0-smoothstep(0.93,1.0,b));')
cut('	vec2 wl=vec2(vPos.x','	{ float hw=max(fwidth(hole)','''	if(cut>0.0&&ld<4.5){ float big=tg(sc_,shx,shy,vec2(17.0,13.0),vec2(0.7)).b,x=sc_.x+0.35*gnoise(sc_*vec2(0.45,0.30)),v=0.26*big+0.34*(0.5+0.62*gnoise(vec2(x*0.95,sc_.y*0.13)))+0.22*(0.5+0.62*gnoise(vec2(x*2.7+4.0,sc_.y*0.26)))+0.18*tg(vec2(x,sc_.y),shx,shy,vec2(2.1,5.3),vec2(0.3)).r,RR=cut*(2.1+0.3*under_s)*(0.45+0.9*big); hole=v-0.93*pow(clamp(1.0-ld/max(RR,0.05),0.0,1.0),1.9); }             // long fingers, few holes
''')
R('*rimE*rimE:vec3(0.0);','*rimE*rimE:vec3(0.0); if(under_s>0.5&&cut>0.0) alpha*=1.0-0.50*cut*smoothstep(2.6,0.15,ld);                 // clear water: from inside we see the outer sheet and the land through the thin end')
R(' if(strip){ f.ka=1.0; f.kf=0.0; } }',' }')
# ---- flow lines on the face
R('	s-=vPS;\n','''	s-=vPS; float flow=0.5; float fln=detail>0&&!open?face*smoothstep(0.10,0.30,b)*smoothstep(95.0,45.0,dist)*(1.0-hull):0.0; if(fln>0.0){ const float e=0.05; vec2 rf=vec2(r.x+0.9*gnoise(r*vec2(0.10,0.045)),r.y); vec2 q1=vec2(4.3,41.0),q2=vec2(1.3,17.0); float a0=tg(rf,dx,dy,q1,vec2(0.0)).a,a1=tg(rf+vec2(e,0.0),dx,dy,q1,vec2(0.0)).a,b0=tg(rf,dx,dy,q2,vec2(0.4)).a,b1=tg(rf+vec2(e*0.5,0.0),dx,dy,q2,vec2(0.4)).a; s.x+=fln*((a1-a0)*0.040/e+(b1-b0)*0.014/(e*0.5)); flow=mix(0.5,a0*0.55+b0*0.45,fln); }          // the water is pulled up the face: fine lines along the flow
''')
R('body_d=vec3(0.0); const float K=3.6;','body_d=vec3(0.0); const float K=3.6; body_a*=0.62+0.76*flow;')
R('*max(aniso,0.5)*(1.0-0.25*top);','*max(aniso,0.5)*(1.0-0.25*top)*(0.86+0.28*flow); body_s+=K*vec3(0.010,0.052,0.048)*thrown*exp(-ld*1.6)*(1.0-smoothstep(0.9,1.0,b));')
# ---- foam as thickness
R('vec4 l1=vec4(0.5),l2=vec4(0.5); float lace=0.5,s_2=0.5,s_3=0.5,sm=0.0,cT=0.0,lipS=0.0,cov=','vec4 l1=vec4(0.5),l2=vec4(0.5); Fr fS; fS.gx=shx; fS.gy=shy; fS.ka=0.62; fS.kb=1.24; fS.kf=0.0; bool sheetF=onS+0.25*(bl.b-0.5)>0.5; float lace=0.5,cov=')
R('lace=l1.r*0.64+l2.r*0.36; float lacy','if(onS>0.0){ l1=mix(l1,smp(foam_a,fS,sc_,5.3,r1,vec2(0.0)),onS); l2=mix(l2,smp(foam_a,fS,sc_,1.87,r2,vec2(0.37)),onS); } lace=l1.r*0.60+l2.r*0.40; float lacy')
cut('		if(lip>0.003){ vec2 rw=','		if(vE.x>0.003){ trail=','''		if(lip>0.003){ float cT=0.20+0.40*smoothstep(0.66,0.92,b)+0.30*exp(-ld*0.7),cU=0.05+0.42*exp(-ld*2.2); cov=max(cov,lip*smoothstep(0.42,0.58,b)*mix(cT,cU,under_s));
			if(under_s>0.5) body_s*=1.0-0.50*lip*smoothstep(1.0-cT-0.10,1.0-cT+0.35,lace); }                                              // seen from inside the tube: the foam on top of the roof is a pattern of shadows
''')
cut('	const vec2 r3=vec2(0.60,0.80);','	// ---- mirror of the sky','''	const vec2 r3=vec2(0.60,0.80); vec4 bb=vec4(0.5,0.5,0.8,0.5); float nearB=foamy&&detail>0?smoothstep(detail>2?17.0:11.0,4.0,dist):0.0,netN=foamy&&detail>1?smoothstep(26.0,9.0,dist):0.0,l3=0.5; Fr fF=f; vec2 rF=r; if(sheetF){ fF=fS; rF=sc_; }
	if(nearB>0.0) bb=smp(foam_b,fF,rF,0.8,r3,vec2(0.0)); if(netN>0.0) l3=smp(foam_a,fF,rF,0.61,r3,vec2(0.11)).r;
	// foam has a thickness: thick white where it is pushed together, thin nets that tear open, single bubbles at the edge. th_ = 0 no foam, 1 = closed
	float wv=wk.x,c_=max(cov,wv*0.98),grain=(l3-0.5)*0.34*netN+(bb.a-0.5)*0.16*nearB;
	#define THICK(la) clamp(((la)+grain-1.0+c_*1.22)/0.42,0.0,1.4)*smoothstep(0.0,0.07,c_)
	float th_=mix(THICK(lace),c_*0.95,lodW),thS=th_; float sd=detail>2?70.0:34.0; if(foamy&&dist<sd&&detail>1&&c_<1.5){ float dl=mix(0.10,0.30,smoothstep(5.0,22.0,dist)); vec2 so=sheetF?vec2(L.x,L.y)*dl:L.xz*vec2(1.0,1.0/f.ka)*dl; float q1=smp(foam_a,fF,rF+so,5.3,r1,vec2(0.0)).r,q2=smp(foam_a,fF,rF+so,1.87,r2,vec2(0.37)).r; thS=mix(th_,mix(THICK(q1*0.60+q2*0.40),c_*0.95,lodW),smoothstep(sd,sd*0.6,dist)); }      // the foam between this place and the sun: higher foam throws a shadow on lower foam and into the water
	float fo=1.0-exp(-th_*th_*2.6-th_*0.55),foS=1.0-exp(-thS*2.0),wf=sat(wv*1.25);
	body_d*=1.0-0.55*foS*(1.0-fo); body_s*=1.0-0.22*foS*(1.0-fo); body_a*=1.0-0.18*foS*(1.0-fo);
	float aer=sat(max(max(fb.y*1.1,wk.y*0.8),max(vB.y,trail*0.8))*0.75+c_*0.45)*(0.45+0.85*mix(l1.b,lace,0.5)); aer*=aer<0.0?0.0:1.0; body_a+=shade(ambAt(vec3(0.0,1.0,0.0)))*vec3(0.050,0.130,0.115)*aer; body_d+=K*direct*max(ndl0+0.25,0.0)*vec3(0.022,0.066,0.058)*aer; body_s+=K*vec3(0.006,0.024,0.021)*aer*back;    // air bubbles under the surface: milky, half clear water between the patches
''')
# ---- the bright opening in the tube
R('	refl=mix(refl,Au*vec3(0.030,0.105,0.115)+g_sun_color','''	{ float tb=open?0.0:smoothstep(0.56,0.70,b)*(1.0-smoothstep(0.88,0.98,b))*(1.0-0.7*sky)*float(detail>0); if(tb>0.0){ float sg=sign(dFdx(vA.z)*dx.x+dFdy(vA.z)*dy.x); vec3 Ro=reflect(-V,n); float op=smoothstep(0.30,0.96,Ro.x*sg*0.90+Ro.z*0.42); refl=mix(refl,skyAt(vec3(sg*0.85,0.22,0.45),5.0)*1.25,op*tb); F=mix(F,max(F,0.055),tb*op); } }                   // in the tube every small wave mirrors the bright opening
	refl=mix(refl,Au*vec3(0.030,0.105,0.115)+g_sun_color''')
cut('	{ float g=lip*under_s*thrown*smoothstep(4.6','	if(rimE>0.0){ wa+=','')
R('wa+=Au*vec3(0.05,0.09,0.08)*rimE; ws+=K*vec3(0.022,0.050,0.045)*rimE;','float gl=pow(sat(n.y*0.6+0.5),6.0); wa+=(Au*vec3(0.05,0.10,0.09)+skyAt(vec3(0.0,0.5,0.86),5.0)*0.30*gl)*rimE; ws+=K*vec3(0.016,0.052,0.047)*rimE;')
# ---- light of the foam
R('	float thick=mix(0.45,1.0,smoothstep(0.25,0.9,max(cov,wf)))*mix(mix(0.38,1.0,smoothstep(0.0,0.30,lace-th)),1.0,max(lodW,sat(wf)*0.6)),fw=sat(max(fo*thick,sat(lipS)*0.88));','	float fw=fo*0.97;')
R('vec4 n1=smp(foam_n,f,r,5.3,r1,vec2(0.0)),n2=smp(foam_n,f,r,1.87,r2,vec2(0.37));','vec4 n1=smp(foam_n,fF,rF,5.3,r1,vec2(0.0)),n2=smp(foam_n,fF,rF,1.87,r2,vec2(0.37));')
R('float occ=mix(n1.z*0.45+n2.z*0.55,0.5,lodW);','fs2*=0.65+0.75*sat(th_); float occ=mix(n1.z*0.45+n2.z*0.55,0.5,lodW*0.8),selfS=sat((thS-th_)*0.9)*(1.0-0.6*lodW);')
R('vec3 nf=normalize(N0-X*(s.x*1.0-fs2.x*0.5)-Z*(s.y*1.0-fs2.y*0.5));','vec3 nf=normalize(N0-X*(s.x*1.0-fs2.x*0.62)-Z*(s.y*1.0-fs2.y*0.62));')
R('(1.0-0.45*sat(foS-fo+0.15)),nearB); if(lip>0.0) bub=mix(bub,0.34+0.46*s_2+0.34*s_3+0.8*(occ-0.5)+0.30*(lace-0.5),lip);','1.0,nearB); bub*=mix(0.80,1.10,sat(th_*0.9)); float bubS=1.0-0.62*selfS;')
R('fd=alb*wrap*thruF*bub*mix(1.0,direct,0.3);','fd=alb*wrap*thruF*bub*bubS*mix(1.0,direct,0.3);')
R('mix(0.52,0.85,sky)+body_a*0.6)*bub;','mix(0.52,0.85,sky)+body_a*0.6)*bub*mix(1.0,bubS,0.45);')
R('fw*=1.0-nearB*0.55*smoothstep(0.62,0.40,bb.b); }','fw*=1.0-nearB*0.55*smoothstep(0.62,0.40,bb.b)*(1.0-0.6*sat(th_)); }')
R('fw*=1.0-film*mix(0.58,0.12,smoothstep(0.0,0.30,lace-th));','fw*=1.0-film*mix(0.50,0.12,sat(th_));')
R('vec3(strip?1.0:0.0,inside','vec3(onS,inside')
# lumps of the broken wave in the light
R('	if(vB.y>0.003){ float sheet','	if(vB.y>0.003){ float sheet') if False else None
R('	vec4 rip=rippleAt(r0);','	if(!open&&vB.y>0.05&&b>0.9){ const float e=0.35; float lf=vB.y*smoothstep(0.9,1.02,b)*(1.0-0.6*smoothstep(80.0,200.0,dist)); s+=lf*vec2(lumpAt(r+vec2(e,0.0))-lumpAt(r-vec2(e,0.0)),(lumpAt(r+vec2(0.0,e))-lumpAt(r-vec2(0.0,e)))/stretch)/(2.0*e); }\n	vec4 rip=rippleAt(r0);')
open('water.gdshaderinc','w').write(s)
# ================= white.gdshader: second use as a foam roll along the tip of the lip
s=open('white.gdshader').read()
R('varying vec4 vD;','varying vec4 vD; varying float vLip;')
i=s.index('void vertex(){'); j=s.index('{',i)+1
s=s[:j]+''' vLip=0.0; if(MODEL_MATRIX[0][1]<-5.0){          // foam roll on the tip of the falling lip: here the sheet turns into strings, drops and white water
	mat4 M=MODEL_MATRIX; float size=M[1][0]; int w=int(M[2][0]+0.5); vec4 A=waveA(w),B=waveB(w); A.y*=M[3][0]; float x=M[0][0]+VERTEX.x*size,v=VERTEX.y,t=g_time.x; vec3 ph=wavePhase(x,A,B); float b=ph.x,H=ph.y,ut=0.5-1.2*WH0/WL; vec4 a=waveTab(g_table0,ut,b); 
	float n1=textureLod(puff_tex,vec3(x/23.0,t*0.06,B.y),2.0).r,n2=textureLod(puff_tex,vec3(x/7.0,v*0.5+t*0.11,B.y+t*0.05),2.0).r,rr=H*(0.016+0.070*smoothstep(0.60,0.90,b))*smoothstep(0.50,0.64,b)*(0.55+0.9*n1); vec2 c=vec2(cos(v*6.2831853),sin(v*6.2831853)),q=vec2(c.x*1.15,c.y*0.95+0.15)*rr*(0.6+0.9*n2); vec3 o=vec3(x,H*a.y,A.x+waveBend(x)-1.2*WH0+waveReach(H)*a.x);
	vPos=o+vec3(0.0,q.y,q.x); vN=normalize(vec3(0.0,c.y,c.x)+1e-5); vD=vec4(b,rr,v,H); vW=vec3(x,q.y+t*4.0,q.x-t*1.5); vLip=1.0; VERTEX=(VIEW_MATRIX*vec4(vPos,1.0)).xyz; NORMAL=vec3(0.0,1.0,0.0); } else {'''+s[j:]
k=s.index('NORMAL=vec3(0.0,1.0,0.0); }',s.index('NORMAL=vec3(0.0,1.0,0.0); } else {')+30); s=s[:k]+'NORMAL=vec3(0.0,1.0,0.0); } }'+s[k+len('NORMAL=vec3(0.0,1.0,0.0); }'):]
R('if(b<0.80||b>1.99) discard;','bool lp=vLip>0.5; if(lp?(b<0.50||b>0.985):(b<0.80||b>1.99)) discard;')
R('if(born<=0.0) discard; vec3 V','if(lp) born=smoothstep(0.50,0.60,b+0.12*(rg-0.5))*(1.0-smoothstep(0.90,0.98,b)); if(born<=0.0) discard; vec3 V')
R('	float thr=mix(1.35,0.98,side)','	if(lp){ side=1.0; old=0.0; ball=0.0; bk=0.0; ro=0.0; q0=vW*2.3; d*=2.3; ld*=2.3; }\n	float TH=lp?max(vD.y*1.5,0.10):THK,thr=lp?1.16-0.10*smoothstep(0.65,0.9,b):mix(1.35,0.98,side)')
R('const float TH=','const float THK=')
R('al*=born*smoothstep(0.0,0.06,v);','al*=born*(lp?1.0:smoothstep(0.0,0.06,v));')
open('white.gdshader','w').write(s)
# ================= mesh
s=open('water_mesh.gd').read()
R('		if a < -22.0 and a > -190.0: hot = true; break\n','		if a < -22.0 and a > -190.0: hot = true\n		if a < 9.0 and a > -62.0: tip = true\n')
R('var hot := false;','var hot := false; var tip := false;')
R('	if hot: _add(5, x0, s, 0.0); hot_waves += 1','	if hot: _add(5, x0, s, 0.0); hot_waves += 1\n	if tip and s <= 64.0: var fr := _front; _front = -9.0; _add(5, x0, s, 0.0); _front = fr          # foam roll on the tip of the falling lip')
open('water_mesh.gd','w').write(s)
# ================= wake: no holes just behind the board
s=open('comp/wake.gdshaderinc').read(); 
open('comp/wake.gdshaderinc','w').write(s)
