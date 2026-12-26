import sys; sys.path.insert(0,'src'); from ed import E
E('water.gdshaderinc',[
 # cut edge: a half clear pixel wrote depth and hid the sheet behind it: a dotted dark line. Now a pixel is water or not, and the end of the sheet is bright, round water
 ('alpha=clamp(hole/hw+0.5,0.0,1.0); if(alpha<0.06) discard;','if(hole<0.0) discard;'),
 ('gl=pow(sat(n.y*0.6+0.5),6.0);','gl=pow(sat(n.y*0.6+0.5),6.0),endW=smoothstep(0.045,0.0,hole)*0.75; wa=mix(wa,Au*vec3(0.17,0.36,0.34),endW); ws=mix(ws,K*vec3(0.020,0.060,0.054),endW); wd*=1.0-endW;'),
 # inner side of the lip seen from outside: torn foam, no smooth green sheet
 ('cU=0.05+0.90*exp(-ld*2.8)','cU=max(0.05+0.90*exp(-ld*2.8),0.74*smoothstep(-0.05,0.22,V.y)*smoothstep(0.50,0.62,b))'),
 # while the lip lands the rest coordinates are pressed together (parallel lines): use the sheet coordinate until the wave is a bore
 ('onS=open?0.0:lip*smoothstep(0.50,0.62,b)*(1.0-smoothstep(0.93,1.0,b));','onS=open?0.0:max(lip*smoothstep(0.50,0.62,b)*(1.0-smoothstep(0.93,1.0,b)),smoothstep(0.88,0.95,b)*(1.0-smoothstep(1.10,1.30,b))*smoothstep(-2.6,-2.0,q)*smoothstep(0.75,0.25,q));'),
 ('(0.86+0.28*flow)*farW','(0.92+0.16*flow)*farW'),
 # shaded lower face
 ('3.4*dot(n-N0','5.2*dot(n-N0'),('0.45,2.1):1.0)','0.40,2.6):1.0)'),
 ('0.45)*0.95,op*tb); F=mix(F,max(F,0.036),tb*op);','0.45)*1.10,op*tb); F=mix(F,max(F,0.042),tb*op);'),
 # the man at the surface after a fall
 ('uniform float bd_lean=0.0;','uniform vec4 man;                      // place of the man who swims after a fall, 1 = he is at the surface: less foam and no lumps around him\nuniform float bd_lean=0.0;'),
 ('float wv=wk.x,c_=max(cov,min(wv*1.18,1.0))','float wv=wk.x,c_=max(cov,min(wv*1.18,1.0))*(1.0-0.85*man.w*smoothstep(2.4,0.7,distance(vPos,man.xyz)+0.9*(l1.b-0.5)))'),
 ('o.pos.y+=lf*lumpAt(r); }','o.pos.y+=lf*lumpAt(r); }\n		if(man.w>0.0){ float md=distance(o.pos.xz,man.xz); if(md<2.5) o.pos.y-=man.w*max(o.pos.y-(man.y+0.02),0.0)*step(o.pos.y,man.y+1.6)*smoothstep(2.2,0.6,md); }'),
 # small hollow for the new, higher seat
 ('+ss*1.9,k=','+ss*0.75,k='),
])
E('white.gdshader',[
 ('uniform vec3 amb[6]; uniform int steps=16;','uniform vec3 amb[6]; uniform int steps=16; uniform vec4 man;'),
 ('if(lp?(b<0.50||b>0.985)','if(lp?(b<0.76||b>0.985)'),('born=smoothstep(0.50,0.60,b+0.12*(rg-0.5))','born=smoothstep(0.76,0.87,b+0.08*(rg-0.5))'),
 ('if(born<=0.0) discard; vec3 V=CAMERA_POSITION_WORLD-vPos; float dist=length(V); V/=dist;','if(born<=0.0) discard; vec3 V=CAMERA_POSITION_WORLD-vPos; float dist=length(V); V/=dist; if(man.w>0.0){ vec3 mc=man.xyz-CAMERA_POSITION_WORLD; float along=dot(mc,-V); if(along>dist-1.5) born*=1.0-man.w*smoothstep(1.9,0.8,length(mc+V*along)+1.1*(rg-0.5)); if(born<=0.01) discard; }          // a window in the foam so that he can be seen'),
])
s=open('white.gdshader').read(); print(s.count('steps=16; uniform vec4 man'))
E('ocean.gd',[('	var nz := (bt.basis.z','	var fall: Dictionary = r.fall if r.mode == &"wipeout" and "fall" in r else {}; var mv := Vector4(r.pos.x, r.pos.y, r.pos.z, smoothstep(0.55, 0.22, float(fall.get("depth", 9.0))) if fall and float(fall.get("hit", -1.0)) > 0.4 else 0.0); _all("man", mv); m_white.set_shader_parameter("man", mv)\n	var nz := (bt.basis.z')])
# deck test with a live ride
s=open('test_deck.gd').read()
a='	n += 1; if Sim._clock < last and n > 30: ended = true\n	last = Sim._clock\n'; assert s.count(a)==1
s=s.replace(a,'	var live := Sim.native != null; clock = Sim.time if live else Sim._clock\n	n += 1; if (n > int(Shot.arg("frames", "900"))) if live else (clock < last and n > 30): ended = true\n	last = clock\n').replace('var last := -1.0;','var last := -1.0; var clock := 0.0;').replace('% [Sim._clock, r.mode','% [clock, r.mode').replace('var t := Sim._clock;','var t := clock;'); open('test_deck.gd','w').write(s)
