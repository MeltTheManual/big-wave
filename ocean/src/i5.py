import sys; sys.path.insert(0,'src'); from ed import E
E('water.gdshaderinc',[
 ('RR=cut*(2.1+0.3*under_s)*(0.45+0.9*big)','RR=cut*mix(0.95,2.4,under_s)*(0.45+0.9*big)          /* the outer sheet reaches farther than the inner one, so nobody looks between them */ '),
 ('lip*smoothstep(0.50,0.68,b)*(1.0-smoothstep(0.9,1.0,b))','lip*smoothstep(0.55,0.72,b)*(1.0-smoothstep(0.9,1.0,b))'),
 ('0.74*smoothstep(-0.05,0.22,V.y)*smoothstep(0.50,0.62,b)','0.92*smoothstep(-0.05,0.20,V.y)*smoothstep(0.44,0.54,b)*smoothstep(7.0,4.0,ld)'),
])
E('under.gdshader',[('smoothstep(0.30,0.85,l)); ALPHA=1.0;','0.72+0.28*smoothstep(0.35,0.75,l)); ALPHA=1.0;')])
