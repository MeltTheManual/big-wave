import sys; sys.path.insert(0,'src'); from ed import E
E('water.gdshaderinc',[
 # flow lines: patches of them, wavy, weaker on the roof
 ('*(1.0-hull):0.0; if(fln>0.0){','*(1.0-hull)*(1.0-0.75*lip):0.0; if(fln>0.0){ fln*=0.30+1.0*smoothstep(0.25,0.80,bl.b*0.55+bw.b*0.45);'),
 ('vec2 rf=vec2(r.x+0.9*gnoise(r*vec2(0.10,0.045)),r.y); vec2 q1=vec2(4.3,41.0),q2=vec2(1.3,17.0);','vec2 rf=vec2(r.x+1.5*gnoise(r*vec2(0.12,0.10))+0.30*gnoise(r*vec2(0.55,0.42)),r.y); vec2 q1=vec2(7.1,33.0),q2=vec2(2.9,11.0);'),
 ('(a1-a0)*0.040/e+(b1-b0)*0.014/(e*0.5)','(a1-a0)*0.034/e+(b1-b0)*0.012/(e*0.5)'),
 ('body_a*=0.62+0.76*flow;','body_a*=0.72+0.56*flow;'),
 # foam: softer, less even, darker where it is thin
 ('smoothstep(26.0,9.0,dist):0.0,l3','smoothstep(48.0,16.0,dist):0.0,l3'),
 ('fo=1.0-exp(-th_*th_*2.6-th_*0.55)','fo=1.0-exp(-th_*th_*1.9-th_*0.40)'),
 ('*(0.45+0.85*mix(l1.b,lace,0.5));','*(0.10+1.25*smoothstep(0.18,0.85,l1.b*0.45+lace*0.40+l2.b*0.15));'),
 ('const vec3 alb=vec3(0.90,0.905,0.90);','vec3 alb=vec3(0.80,0.82,0.815)*mix(vec3(0.66,0.80,0.80),vec3(1.0),sat(th_*1.05));'),
 ('float bubS=1.0-0.62*selfS;','float bubS=1.0-0.74*selfS;'),
])
E('white.gdshader',[
 ('ut=0.5-1.2*WH0/WL; vec4 a','ut=0.5-1.275*WH0/WL; vec4 a'),('A.x+waveBend(x)-1.2*WH0+waveReach','A.x+waveBend(x)-1.275*WH0+waveReach'),
 ('q0=vW*2.3; d*=2.3; ld*=2.3;','q0=vW*3.1; d*=3.1; ld*=3.1;'),('lp?1.16-0.10*smoothstep(0.65,0.9,b):','lp?1.40-0.16*smoothstep(0.62,0.9,b):'),
 ('float nr=smoothstep(16.0,5.0,dist),','float nr=lp?0.0:smoothstep(16.0,5.0,dist),'),
 ('ALPHA=al;','if(lp){ EMISSION*=0.72; sB*=0.62; sA*=0.62; al*=0.92*smoothstep(0.05,0.55,nv); } ALPHA=al;'),
])
