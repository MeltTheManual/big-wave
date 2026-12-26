// Jets, lumps and mist of the breaking waves (lip, landing of the lip, spit, white water).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shaders/spray.gdshaderinc"
#include "res://fx/shaders/spray_frag.gdshaderinc"
#include "res://fx/shaders/wave_common.gdshaderinc"
#include "res://fx/shaders/wave_flight.gdshaderinc"
uniform float near_size = 1.0;   // how large a sprite may get on the screen
uniform int per_wave = 2400;
uniform int n1 = 1100;
uniform int n2 = 850;
void vertex(){ vec2 q=VERTEX.xy; VERTEX=vec3(0.0,-5000.0,0.0); v_a=vec4(0.0); v_f=vec3(0.0); v_ao=1.0; v_wf=1.0; v_cs=1.0; v_er=0.0; v_d2=vec4(1.0); vec3 cam=CAMERA_POSITION_WORLD; Shot s=shotOf(INSTANCE_ID,per_wave,n1,n2,cam,false);
	if(s.on&&s.al>0.01){ float t=s.a/s.life; vec3 P,T; float W,len; float grow=1.0-exp(-s.a*2.2);
		if(s.kind<0.5){ float f=mix(s.f0,1.0,q.y); vec3 p0=fly(s.vb+s.v*s.f0,s.a,s.k,s.g,s.air),p1=fly(s.vb+s.v,s.a,s.k,s.g,s.air); P=s.p+fly(s.vb+s.v*f,s.a,s.k,s.g,s.air); T=fly(s.vb+s.v*(f+0.05),s.a,s.k,s.g,s.air)-fly(s.vb+s.v*f,s.a,s.k,s.g,s.air); len=length(p1-p0)+0.05; W=min(s.W*(0.35+1.3*grow)*(0.7+0.5*q.y),0.75*len+0.1); }
		else { P=s.p+fly(s.vb+s.v,s.a,s.k,s.g,s.air); T=s.asp>1.1&&s.asp<2.4?vec3(s.v.x*0.3,0.9,-5.0):flyVel(s.v+s.vb*0.15,s.a,s.k,s.g,s.air); W=s.W*(0.45+1.5*grow); len=2.0*W; }
		vec3 D=P-cam; float dist=length(D); D/=dist; T=normalize(T+vec3(0.0,1e-3,0.0)); if(s.kind>0.5) T=normalize(T-D*dot(T,D)+vec3(0.0,1e-3,0.0)); vec3 X=normalize(cross(D,T)+vec3(1e-5,0.0,0.0)),Y=cross(X,D); float flip=fract(s.seed*13.7)<0.5?1.0:-1.0;
		if(s.kind>0.5){ float an=(s.seed-0.5)*(s.asp>1.1?0.5:s.kind>1.5?6.0:2.0); vec3 x2=X*cos(an)+Y*sin(an); Y=Y*cos(an)-X*sin(an); X=x2; P+=Y*((q.y*2.0-1.0)*W*s.asp); }
		float crop=s.kind<0.5?0.74:0.9; VERTEX=P+X*(q.x*W*crop); v_uv=vec2(q.x*flip*0.5*crop+0.5,q.y); vec3 fl,fu; frameOf(X,Y,D,flip,fl,fu); v_l=fl; v_u=fu; v_w=VERTEX; { float dw=dist*0.0012,ds=max(1.0,dw); v_d2=vec4(max(2.0*W/(1.2*ds),0.6),max(len/(1.8*ds),0.6),s.kind>1.5?6.0:clamp(1.0+5.0*t,1.0,6.0),mix(0.25,s.kind>1.5?0.7:0.85,smoothstep(0.35,1.3,W))*(1.0-smoothstep(60.0,160.0,dist))); } v_wf=dist>140.0?1.0:s.kind<0.5?(seaGap(VERTEX)/0.35+1.2*(1.0-smoothstep(0.15,0.6,s.a))):(seaGap(VERTEX)/(0.35+0.6*W)+0.45+0.8*(1.0-smoothstep(0.15,0.7,s.a)));
		float thin=1.0/(1.0+1.6*grow), io=smoothstep(0.0,s.asp>2.4?0.40:0.05,s.a)*(1.0-smoothstep(0.5,1.0,t)); v_a=vec4(s.kind,floor(fract(s.seed*5.31)*16.0),s.gw*thin*1.5*io,s.gm*thin*(s.kind>1.5?1.2:0.45)*io); v_er=clamp(s.a*2.0,0.0,1.0); v_ao=s.kind<0.5?mix(0.60,1.05,q.y):0.80+0.2*q.y; v_stage=(s.kind>1.5?3.4:6.6)*pow(t*(s.kind<0.5?0.8+0.3*q.y:1.0),0.8);
		v_f=vec3(s.al*smoothstep(0.9,3.0+W,dist)*(1.0-smoothstep(0.45,0.95,W/dist/near_size)),waveSun(P),0.12+0.35*W); if(s.al*(v_a.z+v_a.w)<0.004) VERTEX=vec3(0.0,-5000.0,0.0); } }
void fragment(){ vec3 c; float a; sprite(CAMERA_POSITION_WORLD,SCREEN_UV,VERTEX.z,0.0,PROJECTION_MATRIX,c,a); ALBEDO=c; ALPHA=a*keyhole(v_w,CAMERA_POSITION_WORLD); }
