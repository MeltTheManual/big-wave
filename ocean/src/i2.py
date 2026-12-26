import sys; sys.path.insert(0,'src'); from ed import E
E('white.gdshader',[
 ('*(1.0-smoothstep(0.62,0.97,v))*(1.0-0.75*smoothstep(1.2,1.95,b))*smoothstep(0.02,0.55,nv+0.5*(gr-0.5))','*(1.0-smoothstep(0.62,0.97,v))*(1.0-0.75*smoothstep(1.2,1.95,b)*bk)*smoothstep(-0.25,0.18,nv+0.5*(gr-0.5))'),
 ('/e*1.0+(vec3(fineFoam','/e*1.7+(vec3(fineFoam'),('/e2*0.085;','/e2*0.12;'),('mix(N,nf,0.80)','mix(N,nf,0.94)'),
 ('sh=0.34+0.66*exp(-h1*2.6-h2*2.4)','sh=0.20+0.80*exp(-h1*4.5-h2*3.6)'),
 ('sB=0.80*alb*max((ndl+0.45)/1.45,0.0)','sB=0.66*alb*max((ndl+0.18)/1.18,0.0)'),
 ('*mix(0.66,1.10,crest)*mix(0.80,1.0,','*mix(0.46,1.02,crest)*mix(0.66,1.0,'),
 ('vec3(0.070,0.086,0.090)*ao','vec3(0.040,0.054,0.058)*ao'),
 ('mix(vec3(0.74,0.86,0.87)','mix(vec3(0.62,0.80,0.82)'),
])
