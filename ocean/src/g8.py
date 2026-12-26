import sys; sys.path.insert(0,'src'); from ed import E
E('water.gdshaderinc',[
 # flow lines: short, fine, weak on the unbroken face
 ('fln*=(0.30+1.0*','fln*=mix(0.36,1.0,smoothstep(0.44,0.60,b))*(0.30+1.0*'),
 ('vec2(r.x+1.5*gnoise(r*vec2(0.12,0.10))+0.30*gnoise(r*vec2(0.55,0.42)),r.y); vec2 q1=vec2(7.1,33.0),q2=vec2(2.9,11.0);','vec2(r.x+0.7*gnoise(r*vec2(0.10,0.07))+0.12*gnoise(r*vec2(0.9,0.6)),r.y); vec2 q1=vec2(5.3,9.7),q2=vec2(2.3,4.1);'),
 # shaded water: small waves turn to and from the bright opening
 ('body_a*=0.72+0.56*flow;','{ float sgx=sign(dFdx(vA.z)*dx.x+dFdy(vA.z)*dy.x); body_a*=(0.72+0.56*flow)*(detail>0&&!open?clamp(1.0+(1.0-sky)*3.4*dot(n-N0,vec3(sgx*0.80,0.45,0.35)),0.45,2.1):1.0); }'),
 # a far wave has the colour of the sea around it
 ('body_d=vec3(0.0); const float K=3.6;','body_d=vec3(0.0); float farW=1.0-0.68*smoothstep(90.0,420.0,dist); const float K=3.6;'),
 ('*max(aniso,0.5)*(1.0-0.25*top)*(0.86+0.28*flow);','*max(aniso,0.5)*(1.0-0.25*top)*(0.86+0.28*flow)*farW;'),
 # foam directly behind the tail
 ('caps=max(sat(c0*0.8+c1*0.35)*ch*(1.0-hull)*(0.35+0.6*bw.b)*0.75,rip.w*0.55);','caps=max(sat(c0*0.8+c1*0.35)*ch*(1.0-hull)*(0.35+0.6*bw.b)*0.75,rip.w*0.80);'),
 # inner side of the torn end: clear water, the foam on it is seen from behind
 ('inside=!open&&lip>0.3&&below; if(inside&&b<0.90&&ld<5.0){','inside=!open&&lip>0.3&&below,backS=false; if(inside&&b<0.90&&ld<5.0){ backS=true;'),
 ('	wa=mix(wa,fa,fw); ws=mix(ws,fs,fw); wd=mix(wd,fd,fw);','	if(backS){ fw*=0.62; fa*=vec3(0.42,0.60,0.60); fs*=vec3(0.45,0.80,0.76); fd*=0.35; }\n	wa=mix(wa,fa,fw); ws=mix(ws,fs,fw); wd=mix(wd,fd,fw);'),
 ('fd=0.76*alb','fd=0.68*alb'),
 # rough back of the falling lip
 ('lf=s.foam*smoothstep(0.9,1.02,s.b);','lf=max(s.foam*smoothstep(0.9,1.02,s.b),dq<-0.03?0.55*s.lip*smoothstep(0.56,0.80,s.b)*smoothstep(0.03,0.12,-dq):0.0);'),
])
E('comp/wake.gdshaderinc',[('edge=1.0-smoothstep(0.45+0.60*e,1.05+0.60*e,q)','e2=max(e,-0.9)*(1.0-0.8*exp(-max(bk,0.0)*0.30))+0.30*exp(-max(bk,0.0)*0.30),edge=1.0-smoothstep(0.45+0.60*e2,1.05+0.60*e2,q)'),
 ('float bump=(0.035*','float bump=smoothstep(0.0,5.0,bk)*(0.035*')])
E('water.gdshaderinc',[('wv=wk.x,c_=max','wv=wk.x,c_=max')])
