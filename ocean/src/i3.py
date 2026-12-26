import sys; sys.path.insert(0,'src'); from ed import E
E('water.gdshaderinc',[
 ('Sf surf(vec2 r,int w,int front,float hs,float skirt,float sp,vec3 cam){','Sf surf(vec2 r,int w,int front,float hs,float skirt,float sp,vec3 cam,float sg){          // sg = -1 outer, +1 inner side of the lip, 0 = find it here'),
 ('rr.y+=(dq>=0.0?1.0:-1.0)*WH0','rr.y+=(sg!=0.0?sg:(dq>=0.0?1.0:-1.0))*WH0'),
 ('max(UV.x,UV.y),cam);','max(UV.x,UV.y),cam,0.0);'),('max(sx,d*0.14+0.45),cam);','max(sx,d*0.14+0.45),cam,0.0);'),('max(sx,UV.x*(1.0+my)),cam);','max(sx,UV.x*(1.0+my)),cam,u>0.3730669?1.0:-1.0);'),
])
E('water_mesh.gd',[('	us.append(1.0); return us','	us.append(1.0)\n	# one row of every set (a multiple of 16) stands exactly on the tip of the lip: there the inner side begins, on all patches alike\n	var tip := 0.5 - 1.2 * H0 / L; var m := 0\n	for j in range(0, n + 1, 16): if absf(us[j] - tip) < absf(us[m] - tip): m = j\n	var um := us[m]\n	for j in n + 1: us[j] = us[j] * tip / um if j <= m else 1.0 - (1.0 - us[j]) * (1.0 - tip) / (1.0 - um)\n	return us')])
E('white.gdshader',[
 ('sh=0.20+0.80*exp(-h1*4.5-h2*3.6)','sh=0.46+0.54*exp(-h1*2.4-h2*2.2)'),
 ('/e*1.7+','/e*1.25+'),('mix(N,nf,0.94)','mix(N,nf,0.86)'),
 ('max((ndl+0.18)/1.18,0.0)','max((ndl+0.34)/1.34,0.0)'),('sB=0.66*alb','sB=0.70*alb'),
 ('*mix(0.46,1.02,crest)*mix(0.66,1.0,','*mix(0.66,1.02,crest)*mix(0.78,1.0,'),
 ('mix(vec3(0.62,0.80,0.82)','mix(vec3(0.70,0.85,0.87)'),
 ('*smoothstep(0.0,0.25,born); if(al<0.02) discard;','*smoothstep(0.0,0.25,born)*smoothstep(0.02,0.34,nv+(gr-0.5)*0.30+(lace-0.5)*0.16); if(al<0.02) discard;       // the outline is soft: foam and mist, not a cut'),
])
