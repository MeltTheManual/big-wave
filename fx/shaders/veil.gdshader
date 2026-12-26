// Spindrift: the offshore wind tears a veil of fine water from the crest. Each strip stands on one place of the crest and follows the path of the water that left there
// during the last second; its texture sticks to the water, so it streams without any popping.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shaders/spray.gdshaderinc"
#include "res://fx/shaders/wave_common.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2DArray tex_sheet : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool one_layer = false;   // high and lower: one layer of the crest veil in place of two
uniform int per_wave = 760;   // 520 strips of the crest, 240 of the lip
varying vec3 v_w; varying vec4 v_uv; varying vec4 v_s;   // uv of two layers | thickness, across, age share, sun
varying float v_g; varying float v_lip;                                       // gust
/* width direction of a strip: along the crest (strips seen from the end get their own way, see gz) */
vec3 across(vec3 D,vec3 T){ return normalize(vec3(1.0,0.0,0.0)-D*D.x+vec3(1e-5,0.0,0.0)); }
void vertex(){ vec2 q=VERTEX.xy; VERTEX=vec3(0.0,-5000.0,0.0); v_s=vec4(0.0); v_uv=vec4(0.0); v_g=0.0; v_lip=0.0; int sl=INSTANCE_ID/per_wave,i=INSTANCE_ID-sl*per_wave,k=waveSlot(sl); vec4 A0=waveA(k),B0=waveB(k);
	// three rings around the camera: strips every 0.9, 2.8 and 9 m
	bool lip=i>=520; float dx,n,fade0,seed; if(lip){ i-=520; seed=1.0; if(i<150){ dx=0.9; n=150.0; fade0=0.0; } else { i-=150; dx=2.8; n=90.0; fade0=52.0; seed=2.0; } } else if(i<240){ dx=0.9; n=120.0; fade0=0.0; seed=1.0; } else if(i<400){ i-=240; dx=2.8; n=80.0; fade0=34.0; seed=2.0; } else { i-=400; dx=9.0; n=60.0; fade0=86.0; seed=3.0; }
	float ly=float(i%2),c=float(lip?i:i/2)-n*0.5+floor(CAMERA_POSITION_WORLD.x/dx); vec3 h=hash32(vec2(c+seed*517.0,ly*31.0+B0.y)); float x=(c+h.x*0.5)*dx, d=abs(x-CAMERA_POSITION_WORLD.x), al=(1.0-smoothstep(0.34,0.49,d/(n*dx)))*(1.0-tube_in); if(fade0>0.0) al*=smoothstep(fade0*0.8,fade0*1.1,d); if(one_layer&&!lip){ al*=ly>0.5?0.0:1.6; ly=0.5; }
	// seen along the crest a strip would be edge-on and vanish (the lip at the exit of the tube): there it turns to the camera and gets its own width. gz = 0..1
	vec3 q0=vec3(x,A0.y*0.9,A0.x+waveBend(x)+(lip?3.0:0.0))-CAMERA_POSITION_WORLD; float gv=abs(q0.x)/max(length(q0),0.1),gt=mix(0.52,0.82,h.y),gz=step(gt,gv); al*=smoothstep(0.0,0.05,abs(gv-gt));   // each strip changes its way at its own angle and is invisible at that moment
	
	if(lip&&al>0.0&&A0.y>3.0){ // the edge of the thrown lip: strings and drops hang from it and fall ahead of it
		x+=q.x*dx*1.6*(1.0-gz);   // both edges of a strip lie on the true line of the lip, so neighbours join to one curtain
		vec3 ph=wavePhase(x,A0,B0); float b=ph.x;
		if(b>0.44&&b<1.0&&ph.y>2.5){ float ut=lipEdge(x,b,B0),T=0.26+0.40*smoothstep(-0.5,0.7,gnoise(vec2(x*0.55+B0.y,g_time.x*0.4))),a=q.y*T; float backw=float(i%2); if(backw>0.5) { T=0.75; a=q.y*T; } float hang=smoothstep(mix(-0.15,-0.9,backw),mix(0.75,0.3,backw),gnoise(vec2(x*0.22+B0.y,g_time.x*0.5))+0.6*gnoise(vec2(x*0.8,g_time.x*0.9))); hang=max(hang,0.40); vec3 P,Pn;
			// all points of a strip start at the present edge: place - speed of the edge * age + flight. (Old places of the lip jump while it falls: that gave boxes and zigzag lines)
			float tn=g_time.x; vec3 tip=onWave(x,ut,ph,A0,tn); vec4 A2=A0; back(A2,B0,0.08); vec3 tv=(tip-onWave(x,ut,wavePhase(x,A2,B0),A2,tn-0.08))/0.08; tv=clamp(tv,vec3(-3.0,-14.0,8.0),vec3(3.0,3.0,19.0));
			float gb=gnoise(vec2(x*0.4,tn*0.8)),gc=gnoise(vec2(x*0.31,tn*0.7));
			for(int e=0;e<2;e++){ float ae=a+float(e)*0.03; vec3 p=tip-tv*ae+(backw>0.5?fly(vec3(gb*1.5,max(min(tv.y,0.5),-3.0)*0.6+3.4+1.8*gc,min(tv.z,14.0)-2.5),ae,1.9,2.2,vec3(0.6,1.8,-5.0)):fly(vec3(0.0,min(tv.y,0.5)-0.8,min(tv.z,17.0)-0.6),ae,0.30,10.5,WIND)); if(e==0) P=p; else Pn=p; }
			vec3 D=P-CAMERA_POSITION_WORLD; float dist=length(D); D/=dist; vec3 X=across(D,normalize(Pn-P)); { vec3 cz=normalize(cross(D,normalize(Pn-P))+vec3(1e-5,0.0,0.0)); if(gz>0.5) X=cz; } if(gz>0.5&&backw<0.5) al*=0.3; float W=mix(0.10+0.12*q.y,0.40+0.25*q.y,gz); { vec3 t3=normalize(Pn-P); t3=normalize(t3-D*dot(t3,D)); al*=gz>0.5?1.0:1.0-smoothstep(0.55,0.85,abs(dot(t3,X))); } al*=smoothstep(0.30,0.65,length(cross(D,normalize(Pn-P))))*(backw>0.5?1.0-smoothstep(0.58,0.68,b):1.0);   // later the tip is low and back would mean into the tube
			 al*=0.25+0.75*smoothstep(0.12,0.55,max(sqrt(max(1.0-D.x*D.x,0.0)),gz*0.6)); VERTEX=P+X*(q.x*W); v_w=VERTEX; float lx=x+q.x*W*gz; v_uv=vec4(lx*0.30,(fx_time-a)*0.9,lx*0.085+0.3,(fx_time-a)*0.35); v_lip=2.6+3.6*q.y; v_g=smoothstep(-0.6,0.5,gnoise(vec2(x*0.45,(g_time.x-a)*1.2)));
			v_s=vec4(al*smoothstep(mix(0.60,0.44,backw),mix(0.70,0.60,backw),b)*(1.0-smoothstep(0.90,1.0,b))*smoothstep(0.0,0.12,q.y+0.03)*pow(1.0-q.y,1.2)*smoothstep(1.5,5.0,dist)*0.9*hang*mix(1.0-smoothstep(-0.2,0.6,P.y-onWave(x,ut,ph,A0,g_time.x).y),1.0,backw),q.x,q.y,waveSun(P)); } }
	else if(A0.y>3.0&&al>0.0){ vec3 ph0=wavePhase(x,A0,B0); x+=q.x*dx*1.8*(1.0-gz);
		if(ph0.x>0.22&&ph0.x<1.03&&ph0.y>2.5){
			// layer 0 is low and dense, layer 1 is thrown higher. All directions come from smooth noise, so neighbours stream together
			float T=mix(0.70,1.15,ly)*(1.0+0.45*smoothstep(0.45,0.62,ph0.x)), a=q.y*q.y*T; vec3 P,Pn; float b=ph0.x,tn=g_time.x; float uc=crestAt(b).x; vec3 top=onWave(x,uc,ph0,A0,tn)+vec3(0.0,-0.12,0.0); vec4 A2=A0; back(A2,B0,0.1); vec3 cv=(top-onWave(x,uc,wavePhase(x,A2,B0),A2,tn-0.1)-vec3(0.0,-0.12,0.0))/0.1; cv=clamp(cv,vec3(-3.0,-4.0,8.0),vec3(3.0,4.0,17.0));
			float g0=gnoise(vec2(x*0.085+B0.y,tn*0.7))+0.6*gnoise(vec2(x*0.31-B0.y,tn*1.3)),pit=smoothstep(0.45,0.60,b); vec3 v=vec3(g0*2.6,(3.0+5.6*ly+2.0*pit)*(0.80+0.55*g0),10.5);
			for(int e=0;e<2;e++){ float ae=a+float(e)*0.05*T; vec3 p=top-cv*ae+fly(v,ae,2.2,1.0,LIFT*vec3(1.0,0.75+0.5*ly+0.35*g0,1.0)); if(e==0) P=p; else Pn=p; }
			float tb=g_time.x-a, gu=gnoise(vec2(x*0.06+B0.y*3.0,tb*0.5))+0.7*gnoise(vec2(x*0.21-B0.y,tb*1.1))+0.45*gnoise(vec2(x*0.7,tb*2.2+B0.y)); float gust=smoothstep(-0.5,0.9,gu);
			vec3 D=P-CAMERA_POSITION_WORLD; float dist=length(D); D/=dist; vec3 T3=normalize(Pn-P); al*=smoothstep(0.30,0.65,length(cross(D,T3))); vec3 X=across(D,T3); T3=normalize(T3-D*dot(T3,D)); { vec3 cz=normalize(cross(D,T3)+vec3(1e-5,0.0,0.0)); if(gz>0.5) X=cz; } al*=mix(1.0-smoothstep(0.55,0.85,abs(dot(T3,X))),1.25,gz);   // a strip that is folded to a line must not show
			float W=mix(0.12+0.40*a,1.3+1.3*a,gz); al*=mix(1.0,0.5,gz); VERTEX=P+X*(q.x*W); v_w=VERTEX;
			float p=smoothstep(0.23,0.30,b)*(0.55+0.45*smoothstep(0.36,0.58,b))*(1.0-smoothstep(0.84,0.95,b)); float lx=x+q.x*W*gz;
			v_uv=vec4(lx*0.24+ly*0.37,(fx_time-a)*1.25+ly*0.5,lx*0.085+ly*0.31,(fx_time-a)*0.50+ly*0.4);
			v_g=gust; v_s=vec4(al*p*smoothstep(3.0,6.5,ph0.y)*smoothstep(0.0,0.12+0.10*h.z,q.y)*exp(-1.2*q.y)*pow(1.0-q.y,1.15)*0.72*smoothstep(2.0,one_layer?13.0:6.0,dist),q.x,q.y,waveSun(P+vec3(0.0,0.3,0.0))); } } }
void fragment(){ if(v_s.x<0.002) discard; float z=PROJECTION_MATRIX[3][2]/(textureLod(depth_tex,SCREEN_UV,0.0).r+PROJECTION_MATRIX[2][2]), soft=clamp((z+VERTEX.z)/0.5,0.0,1.0); if(soft<=0.0) discard; float e=1.0-v_s.y*v_s.y; e*=e;
	// only soft mist. The drops are single particles (wave_drop.gdshader): painted on strips they looked like flakes in parallel lines
	vec3 V=normalize(v_w-CAMERA_POSITION_WORLD); vec2 a=vec2(v_w.x*0.8+v_w.z*0.35,v_w.y*0.9)-vec2(0.0,g_time.x*1.3); float n=0.5+0.5*gnoise(a)+0.3*gnoise(a*2.7+5.0); float tau=v_s.x*soft*e*smoothstep(0.05,1.0,n)*(0.25+v_g)*(v_lip>0.5?0.5:1.5)*(1.0-0.6*v_s.z);
	float al=1.0-exp(-tau); if(al<0.004) discard; ALBEDO=sprayColor(0.85,0.85,0.6,tau*0.7,V,v_s.w); ALPHA=al*keyhole(v_w,CAMERA_POSITION_WORLD); }
