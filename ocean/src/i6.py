import sys; sys.path.insert(0,'src'); from ed import E
E('water.gdshaderinc',[
 ('(sp<0.6?0.22*gnoise(vec2(r.x*1.9,B.y+g_time.x*0.3)):0.0)','0.22*(1.0-smoothstep(18.0,45.0,distance(r,cam.xz)))*gnoise(vec2(r.x*1.9,B.y+g_time.x*0.3))'),
 ('h3=sp<0.6?gnoise(vec2(r.x*2.9+3.0,B.y+g_time.x*0.8)):0.0;','h3=(1.0-smoothstep(18.0,45.0,distance(r,cam.xz)))*gnoise(vec2(r.x*2.9+3.0,B.y+g_time.x*0.8));'),
 ('lip*smoothstep(0.55,0.72,b)*(1.0-smoothstep(0.9,1.0,b))','lip*smoothstep(0.57,0.74,b)*(1.0-smoothstep(0.9,1.0,b))*smoothstep(0.06,-0.06,V.y)'),
])
