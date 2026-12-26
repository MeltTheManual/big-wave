import sys; sys.path.insert(0,'src'); from ed import E
E('water.gdshaderinc',[
 ('x=sc_.x+0.35*gnoise(sc_*vec2(0.45,0.30)),v=','x=sc_.x+0.35*gnoise(sc_*vec2(0.45,0.30))+0.16*gnoise(sc_*vec2(1.7,0.9)),v='),
 (',RR=cut*(2.1+0.3*under_s)*(0.45+0.9*big); hole=v-',',RR=cut*(2.1+0.3*under_s)*(0.45+0.9*big); hole=max(v,0.17)-'),
 ('float cT=0.24+0.38*smoothstep(0.66,0.92,b)+0.50*exp(-ld*0.75)*smoothstep(0.52,0.66,b)','float cT=0.24+0.38*smoothstep(0.66,0.92,b)+0.85*exp(-ld*0.62)*smoothstep(0.47,0.60,b)'),
 ('*(0.34+0.30*bl.b):0.0;','*(0.50+0.42*bl.b):0.0;'),
 ('smoothstep(0.60,0.92,l2.r*mix','smoothstep(0.58,0.86,l2.r*mix'),
 ('+top*vec3(0.030,0.10,0.075));','+top*vec3(0.021,0.076,0.062));'),
 ('fln*=0.30+1.0*smoothstep(0.25,0.80,bl.b*0.55+bw.b*0.45);','fln*=(0.30+1.0*smoothstep(0.25,0.80,bl.b*0.55+bw.b*0.45))*mix(1.0,0.30,smoothstep(1.4,2.8,length(Tz)));'),
 ('*vec3(1.16,1.38,1.50),0.88); }','*vec3(1.30,1.56,1.70),0.88); }'),
])
E('white.gdshader',[
 ('EMISSION=am*(0.42+0.40*k); sA=vec3(0.30,0.32,0.32)*fw*exp(-tau*0.7)+vec3(0.05,0.075,0.075); sB=vec3(0.34)*k;','float core=1.0-exp(-tau*0.55); EMISSION=am*mix(vec3(0.62),vec3(0.20,0.33,0.36),core)*(0.55+0.65*k); sA=vec3(0.40,0.43,0.42)*fw*exp(-tau*0.9)+vec3(0.030,0.072,0.070)*(1.0-0.5*core); sB=vec3(0.36)*k*(1.0-0.45*core);'),
])
