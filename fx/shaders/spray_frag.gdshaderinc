// Pixel part of all atlas sprites (jets, lumps, mist). Needs the varyings of spray_vary.
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D finger_p : filter_linear_mipmap, repeat_disable;
uniform sampler2D finger_n : filter_linear_mipmap, repeat_disable;
uniform sampler2D clump_p : filter_linear_mipmap, repeat_disable;
uniform sampler2D clump_n : filter_linear_mipmap, repeat_disable;
uniform sampler2D mist_p : filter_linear_mipmap, repeat_disable;
uniform sampler2D mist_n : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray tex_detail : filter_linear_mipmap, repeat_enable;   // the water sheet textures: strings and drops of constant sharpness
varying vec4 v_d2;     // detail: scale u, scale v, layer, strength
varying vec2 v_uv;          // inside the tile
varying vec4 v_a;      // kind (0 jet, 1 lump, 2 mist), variant, water gain, mist gain
varying float v_stage;      // stage of the break-up, 0..7
varying vec3 v_l;      // sun direction in the frame of the tile (x right, y up, z to the viewer)
varying vec3 v_u;      // up direction in the same frame
varying vec3 v_w;           // world place
varying float v_ao;         // darker in the middle of a big splash, brighter at its outer parts
varying float v_cs;         // sun that reaches this part of the splash
varying float v_er;         // 0..1: how far the lower end of a jet is torn away
varying float v_wf;         // distance to the sea / softness; faded per pixel
varying vec3 v_f;           // fade, sun, softness m
void sprite(vec3 cam,vec2 suv,float vz,float mz,mat4 proj,out vec3 col,out float al){
	float z=proj[3][2]/(textureLod(depth_tex,suv,0.0).r+proj[2][2]); float soft=clamp((z+vz)/v_f.z,0.0,1.0); al=0.0; col=vec3(0.0);
	if(soft<=0.0||v_f.x<0.004) discard;
	float vr=floor(v_a.y+0.5);   // these values change along a strip, so they are interpolated (flat values gave zigzag lines)
	float n=v_a.x>1.5?3.0:7.0, st=clamp(v_stage*n/7.0,0.0,n-0.001), s0=floor(st), w=st-s0; vec2 sz=v_a.x<0.5?vec2(256.0,512.0):vec2(256.0),e1=dFdx(v_uv)*sz,e2=dFdy(v_uv)*sz; float lg=0.5*log2(max(max(dot(e1,e1),dot(e2,e2)),1e-6)),kd=step(0.5,v_a.x),big=0.0,lod=max(lg+mix(0.6,2.0,smoothstep(0.4,2.5,v_stage)),2.4*smoothstep(-0.4,1.2,-lg));   // the tile gives the shape and the density of the water; the single drops come from the drop field
	vec4 P,N; vec2 uv=vec2(v_uv.x,1.0-v_uv.y); vec2 e=vec2(0.012); uv=clamp(uv,e,1.0-e);
	if(v_a.x<0.5){ float o=8.0*mod(vr,2.0),r=floor(vr*0.5); vec2 a=(uv+vec2(s0+o,r))/vec2(16.0,8.0),d=vec2(1.0/16.0,0.0); P=mix(textureLod(finger_p,a,lod),textureLod(finger_p,a+d,lod),w); N=mix(textureLod(finger_n,a,lod),textureLod(finger_n,a+d,lod),w); }
	else if(v_a.x<1.5){ vec2 a=(uv+vec2(s0,mod(vr,8.0)))/8.0,d=vec2(0.125,0.0); P=mix(textureLod(clump_p,a,lod),textureLod(clump_p,a+d,lod),w); N=mix(textureLod(clump_n,a,lod),textureLod(clump_n,a+d,lod),w); }
	else { float o=4.0*mod(vr,2.0),r=floor(vr*0.5); vec2 a=(uv+vec2(s0+o,r))/8.0,d=vec2(0.125,0.0); P=mix(textureLod(mist_p,a,lod),textureLod(mist_p,a+d,lod),w); N=mix(textureLod(mist_n,a,lod),textureLod(mist_n,a+d,lod),w); }
	/* nothing is left at the border of the quad */ float bx=abs(v_uv.x*2.0-1.0)/(v_a.x<0.5?0.74:0.9),by=abs(v_uv.y*2.0-1.0); float dens=(P.a*P.a*v_a.z+N.a*N.a*v_a.w)*(1.0-smoothstep(0.62,0.99,bx))*(1.0-smoothstep(v_a.x<0.5?0.90:0.75,0.99,by)); vec2 du=v_uv*v_d2.xy,dux=dFdx(du),duy=dFdy(du); float wf=clamp(v_wf,0.0,1.0); if(dens*v_f.x*wf*soft<0.0011) discard;   // empty: leave before the costly part
	float foot=smoothstep(0.0,0.55,v_uv.y)*(1.0+v_er)-v_er*0.62; if(v_a.x<0.5) dens*=smoothstep(-0.05,0.45,foot);   // a jet that has left the water thins out at its lower end
	float tau=6.0*dens*soft*v_f.x*wf,wet=1.0-exp(-tau*(v_a.x>1.5?0.22:0.75)),mist_=1.0-exp(-tau*(v_a.x>1.5?0.70:0.30)); wet*=mix(0.55,1.0,wet)*mix(1.0,0.72,smoothstep(0.8,4.0,v_stage)); vec3 rf; float dr=dropField(tex_detail,du*vec2(1.1,1.6)+vr*0.37,dux*vec2(1.1,1.6),duy*vec2(1.1,1.6),5.0,wet,rf);
	bool lump=v_a.x>0.5&&v_a.x<1.5; if(lump) dr=mix(dr,smoothstep(0.08,0.65,wet),0.55);   // foam has a soft edge, not flakes
	al=dr+(1.0-dr)*mist_; if(al<0.004) discard;
	vec3 L=v_l*v_l,U=v_u*v_u; float s=dot(L,vec3(v_l.x>0.0?P.r:N.r,v_l.y>0.0?P.g:N.g,v_l.z>0.0?P.b:N.b)), u=dot(U,vec3(v_u.x>0.0?P.r:N.r,v_u.y>0.0?P.g:N.g,v_u.z>0.0?P.b:N.b));
	// relief: the strings and lumps of the pattern turn to the sun or away from it
	vec2 sl=rf.xy*dr; float rel=clamp(1.0+dot(sl,v_l.xy*vec2(1.0,-1.0))*0.55+0.25*(rf.z-0.5)*dr,0.45,1.7); s=pow(s,1.45)*v_ao*rel*v_cs; u*=clamp(1.0-sl.y*0.35,0.6,1.35); col=sprayColor(s,(0.30+0.75*u)*mix(0.62,1.0,clamp(v_ao,0.0,1.0))*mix(0.58,1.0,v_cs),u,tau,normalize(v_w-cam),v_f.y); if(lump){ /* each lump is round: light above, shadow below, small clots on it */ vec2 b=(v_uv*2.0-1.0)*0.92; vec3 nb=vec3(b,sqrt(max(1.0-dot(b,b),0.04))); float cl=texture(tex_detail,vec3(v_uv*0.55+vr*0.37,11.0)).a,sh=clamp(0.52+0.48*dot(nb,normalize(v_u))+(cl-0.28)*2.4,0.0,1.0); col*=mix(vec3(0.44,0.52,0.57),vec3(1.14),sh); } if(glow_n>0.0) col+=nightGlow(1.0-smoothstep(0.0,3.2,v_stage))*(v_a.x>1.5?0.3:1.0)*0.9; }
void frameOf(vec3 X,vec3 Y,vec3 D,float flip,out vec3 l,out vec3 u){ l=vec3(dot(g_sun_dir.xyz,X)*flip,dot(g_sun_dir.xyz,Y),-dot(g_sun_dir.xyz,D)); u=vec3(X.y*flip,Y.y,-D.y); }
