import sys; sys.path.insert(0,'src'); from ed import E
E('white.gdshader',[
 ('(1.0-smoothstep(0.60,0.92,v+(pat-0.5)*0.9+(gr-0.5)*0.55))','(1.0-smoothstep(0.80,0.99,v+(pat-0.5)*0.34+(gr-0.5)*0.20))'),
 ('(b<0.76||b>0.985)','(b<0.83||b>0.985)'),('smoothstep(0.76,0.87,b+0.08*(rg-0.5))','smoothstep(0.83,0.90,b+0.05*(rg-0.5))'),
])
E('water.gdshaderinc',[('(vPos.y-0.8*(vPos.z-r.y+q*WH0))*0.78','(vPos.y-1.6*(vPos.z-r.y+q*WH0))*0.55')])
