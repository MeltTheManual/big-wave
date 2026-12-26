import sys; sys.path.insert(0,'src'); from ed import E
E('under.gdshader',[
 ('uniform vec3 amb[6];','uniform vec3 amb[6]; uniform sampler2D foam_a : filter_linear_mipmap, repeat_enable;'),
 ('void fragment(){ if(vOn<=0.0) discard; vec2 uv=SCREEN_UV; float z=textureLod(depth_tex,uv,0.0).r;','''void fragment(){ vec2 uv=SCREEN_UV; float z=textureLod(depth_tex,uv,0.0).r;
	if(vOn<=0.0){          // camera in the air: between the two sides of the torn lip one looks into the water. The inside is bright, churned water, never an empty hole
		if(z>1e-6) discard; vec4 w=INV_PROJECTION_MATRIX*vec4(uv*2.0-1.0,0.5,1.0); vec3 dir=normalize((INV_VIEW_MATRIX*vec4(w.xyz/w.w,0.0)).xyz); if(dir.y>-0.004) discard;
		vec2 q=vec2(atan(dir.x,-dir.z)*2.2,dir.y*4.0)+CAMERA_POSITION_WORLD.xz*0.05; float l=textureLod(foam_a,q,1.5).r*0.6+textureLod(foam_a,q*2.7,1.5).r*0.4; vec3 S=g_sun_color.rgb*g_sun_color.w; ALBEDO=mix(amb[2]*vec3(0.12,0.40,0.38)+S*vec3(0.010,0.075,0.066),amb[2]*vec3(0.80,0.95,0.98)+S*0.10,smoothstep(0.30,0.85,l)); ALPHA=1.0; }
	else {'''),
 ('ALPHA=vOn; }','ALPHA=vOn; } }'),
])
E('ocean.gd',[('	under.visible = r.mode == &"wipeout" or c.y < Sim.hull.water.y - 0.15 or _age < 30     #','	under.visible = true     # it also fills the inside of the torn lip (see the shader)\n	#'),
 ('RenderingServer.global_shader_parameter_set(&"g_ripple", buffers.ripple);','m_under.set_shader_parameter("foam_a", FOAM_A); RenderingServer.global_shader_parameter_set(&"g_ripple", buffers.ripple);')])
E('water.gdshaderinc',[
 # ---- lip
 ('k=smoothstep(0.44,0.66,b)*(1.0','k=smoothstep(0.40,0.58,b)*(1.0'),
 ('max(lip*smoothstep(0.50,0.62,b)*(1.0-smoothstep(0.93,1.0,b))','max(smoothstep(0.08,0.42,lip)*smoothstep(0.42,0.50,b)*(1.0-smoothstep(0.93,1.0,b))'),
 ('lip*smoothstep(0.60,0.74,b)*(1.0-smoothstep(0.9,1.0,b))','lip*smoothstep(0.50,0.68,b)*(1.0-smoothstep(0.9,1.0,b))'),
 ('rimY*smoothstep(0.62-0.34*rimY,1.02-0.34*rimY,tear+0.22*bw.b)*0.92','rimY*smoothstep(0.50-0.34*rimY,0.92-0.34*rimY,tear+0.22*bw.b)*0.95'),
 ('0.05+0.90*exp(-ld*2.8)','0.05+0.95*exp(-ld*mix(1.1,2.8,smoothstep(0.62,0.74,b)))'),
 ('		if(man.w>0.0){ float md=','		{ float rim=smoothstep(0.88,1.0,s.y01)*smoothstep(0.26,0.40,s.b)*(1.0-smoothstep(0.62,0.80,s.b))*smoothstep(3.0,7.0,s.H); if(rim>0.0&&distance(o.pos,cam)<160.0){ float h1=gnoise(vec2(r.x*0.38,B.y+g_time.x*0.22)),h2=gnoise(vec2(r.x*1.15+7.0,B.y+g_time.x*0.45)),h3=sp<0.6?gnoise(vec2(r.x*2.9+3.0,B.y+g_time.x*0.8)):0.0; o.pos+=vec3(0.0,1.0,0.7)*rim*(h1*0.20+h2*0.11+h3*0.06); } }          // the wind and small waves make the crest uneven: never a ruled line\n		if(man.w>0.0){ float md='),
 # ---- slow waves only for the mirror image, the shadow and things under water
 ('	{ float a=calm*gust*1.25,w=','	vec2 sS=s;\n	{ float a=calm*gust*1.25,w='),
 ('	vec4 rip=rippleAt(r0); s+=','	vec2 sF=s-sS;\n	vec4 rip=rippleAt(r0); s+='),
 ('	{ vec3 a=dFdx(n),c=dFdy(n); var+=','	vec3 nS=normalize(N0-X*(s.x-sF.x*0.88)-Z*(s.y-sF.y*0.88)); if(below) nS=-nS;          // without the fine ripples: big things in the mirror stay smooth and steady\n	{ vec3 a=dFdx(n),c=dFdy(n); var+='),
 ('(VIEW_MATRIX*vec4(n-mix(N0,vec3(0.0,1.0,0.0),0.3),0.0)).xyz','(VIEW_MATRIX*vec4(mix(n,nS,0.8)-mix(N0,vec3(0.0,1.0,0.0),0.3),0.0)).xyz'),
 ('vec2 off=(VIEW_MATRIX*vec4(n-N0,0.0)).xy','vec2 off=(VIEW_MATRIX*vec4(nS-N0,0.0)).xy'),
 ('vec4 mi=textureLod(mirror_tex,mu,0.0);','vec4 mi=vec4(0.0); { vec2 bs=vec2(0.0035,0.021)*min(1.0,5.0/dist); float sw=0.0; for(int i=-3;i<=3;i++) for(int j=-1;j<=1;j+=2){ float y=float(i)/3.0,w=1.0-0.55*y*y; mi+=w*textureLod(mirror_tex,mu+bs*vec2(float(j)*(0.5+0.3*abs(y)),y+0.12*float(j)),0.0); sw+=w; } mi/=sw; }          /* small waves draw a mirror image long and soft */ '),
 ('(VIEW_MATRIX*vec4((n-N0)*(0.85','(VIEW_MATRIX*vec4((nS-N0)*(0.85'),
])
