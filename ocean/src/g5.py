import sys; sys.path.insert(0,'src'); from ed import E
E('water.gdshaderinc',[
 ('+tg(r,dx,dy,vec2(29.0),vec2(0.2)).b*0.55+lacy)','+tg(r,dx*30.0+vec2(0.6,0.0),dy*30.0+vec2(0.0,0.6),vec2(29.0),vec2(0.2)).b*0.55+lacy)'),
 ('+0.85*exp(-ld*0.62)*smoothstep(0.47,0.60,b),cU=0.05+0.42*exp(-ld*2.2)','+1.25*exp(-ld*0.55)*smoothstep(0.47,0.58,b),cU=0.05+0.90*exp(-ld*2.8)'),
])
