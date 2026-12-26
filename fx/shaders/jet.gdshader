// Jets thrown by the board and by bursts. The CPU writes only one short record per jet; every sprite works out its own flight from it.
// Form (row 5, y): 0 = jet, 1 = heavy lump of the white core of a burst (2 sprites), 2 = mist that hangs and drifts (2 sprites).
// One jet = 3 fingers (strips that follow the real flight curve: bottom = slow water, top = fast water), 1 lump, 2 mist clouds.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shaders/spray.gdshaderinc"
#include "res://fx/shaders/spray_frag.gdshaderinc"
uniform sampler2D rec : filter_nearest, repeat_disable;   // 256 x 6: place, time | direction, speed | carried velocity, life | spread, mass, duration, seed | velocity of the source, share of drops | drag, gravity, share of mist, radius of the start
uniform float near_size = 1.0; // how large a sprite may get on the screen
uniform int parts = 6;       // sprites per jet that are drawn: 4 on high, 6 on ultra
void vertex(){
	int R=INSTANCE_ID/6, j=INSTANCE_ID-R*6; vec4 r0=texelFetch(rec,ivec2(R,0),0), r2=texelFetch(rec,ivec2(R,2),0), r3=texelFetch(rec,ivec2(R,3),0); float age=fx_time-r0.w; vec2 q=VERTEX.xy; VERTEX=vec3(0.0,-5000.0,0.0); v_ao=1.0; v_wf=1.0; v_cs=1.0; v_er=0.0; v_d2=vec4(1.0);
	bool ok=j<parts&&age>=0.0&&age<r2.w*1.8+r3.z&&r3.y>0.0;
	if(ok){
		vec4 r1=texelFetch(rec,ivec2(R,1),0), r4=texelFetch(rec,ivec2(R,4),0), r5=texelFetch(rec,ivec2(R,5),0); vec3 h=hash32(vec2(r3.w*97.0+float(j)*3.7,float(j)*11.3+r3.w*13.0)), h2=hash32(vec2(float(j)*7.1+r3.w*41.0,r3.w*77.0));
		vec3 cam=CAMERA_POSITION_WORLD, dir=r1.xyz, sx=normalize(cross(dir,abs(dir.y)>0.9?vec3(1.0,0.0,0.0):vec3(0.0,1.0,0.0))), sy=cross(sx,dir);
		float in_a=1.0,form=r5.y; bool huge=form>9.5; if(huge) form-=10.0; bool bil=form>2.5; float kind=bil?1.0:form>1.5?2.0:form>0.5?1.0:j<3?0.0:j<4?1.0:2.0; if((form>0.5&&j>1)||(bil&&j>0)) kind=9.0; float a=age-h.x*r3.z, life=r2.w*(kind>1.5?1.15+0.6*h.y:0.75+0.4*h.y), k=r5.x*(kind>1.5?2.6:kind>0.5?1.4:1.0), g=bil?3.2:form>1.5?0.5:kind>1.5?1.6:9.0, ns=huge?1.3:form>0.5?max(near_size*2.6,1.0):near_size;   /* form + 10 = part of a big splash: it may fill the picture */
		if(a>0.0&&a<life&&kind<5.0){
			vec3 p0=r0.xyz+r4.xyz*(h.x*r3.z)+(vec3(h2.x,h2.y,h.z)-0.5)*r5.w; float sp=r1.w, w=r3.x, t=a/life; vec3 d=normalize(dir+sx*((h.y-0.5)*w*2.2)+sy*((h.z-0.5)*w*1.6)), P,T; float W,len; vec3 air=form>0.5?WIND*0.35+vec3(r2.x,0.0,r2.z)*0.45:WIND*0.5;
			if(kind<0.5){
				float f0=0.05+0.1*h2.x, f1=(j==0?1.0:0.55+0.4*h2.y), f=mix(f0,f1,q.y), df=0.06; v_ao=mix(0.55,1.08,smoothstep(0.05,0.75,f)); vec3 v=r2.xyz+d*(sp*f); P=fly(v,a,k,g,air); T=fly(v+d*(sp*df),a,k,g,air)-P; float L0=length(fly(r2.xyz+d*(sp*f1),a,k,g,air)-fly(r2.xyz+d*(sp*f0),a,k,g,air));
				float ea=(1.0-exp(-k*a))/k; len=L0+0.1; W=0.10+w*sp*f1*ea*(0.50+0.45*q.y)*1.25; W=min(W,0.9*len+0.12); P+=p0; }
			else { float f=kind<1.5?0.30+0.35*h2.x:0.25+0.55*h2.x; v_ao=0.55+0.55*f+0.15*q.y; vec3 v=r2.xyz+d*(sp*f); P=p0+fly(v,a,k,g,air); T=flyVel(v,a,k,g,air); float ea=(1.0-exp(-k*a))/k; W=0.18+w*sp*ea*(kind<1.5?0.75:1.1)+(kind>1.5?0.5*a:0.0)+(form>1.5?0.35+0.7*a:0.0); if(bil) W=r5.w*(0.45+0.75*(1.0-exp(-3.2*a))); len=W*2.0; }
			vec3 D=P-cam; float dist=length(D); D/=dist; vec3 X,Y; T-=D*dot(T,D)*(kind<0.5?0.0:1.0); T=normalize(T+vec3(0.0,1e-4,0.0));
			X=normalize(cross(D,T)+vec3(1e-5,0.0,0.0)); Y=cross(X,D); float flip=h2.z<0.5?1.0:-1.0;
			if(kind>0.5){ float an=(h.x-0.5)*(kind>1.5&&r5.z<1.9?6.0:1.0); vec3 x2=X*cos(an)+Y*sin(an); Y=Y*cos(an)-X*sin(an); X=x2; P+=Y*((q.y*2.0-1.0)*W*(kind>1.5?1.0+1.2*smoothstep(1.4,2.4,r5.z):1.0)); }
			// the whole splash shades itself: parts on the side away from the sun lie in the shadow of the rest
			vec3 gd=P-p0-r2.xyz*((1.0-exp(-k*a))/k); float ea0=(1.0-exp(-k*a))/k,Rc=0.35+0.42*sp*ea0; v_cs=mix(1.0,cloudSun(gd,Rc,form>0.5?1.7:clamp(r3.y*0.95,0.0,2.6)),smoothstep(0.0,0.12,a)); v_er=clamp(a*3.2,0.0,1.0);
			if(kind<0.5) in_a*=smoothstep(0.12,0.45,length(cross(D,T)));   // a strip seen from its end would be a ball
			float crop=kind<0.5?0.74:0.9;   // the border of a tile is empty: do not draw it
			VERTEX=P+X*(q.x*W*crop); v_uv=vec2(q.x*flip*0.5*crop+0.5,q.y); vec3 fl,fu; frameOf(X,Y,D,flip,fl,fu); v_l=fl; v_u=fu; v_w=VERTEX; v_d2=vec4(max(2.0*W/1.1,0.6),max(len/1.6,0.6),kind>1.5?6.0:clamp(1.0+5.0*t,1.0,6.0),mix(0.25,kind>1.5?0.75:0.85,smoothstep(0.35,1.3,W))); v_wf=(seaGap(VERTEX)-0.04)/(kind<0.5?0.12+0.35*smoothstep(0.1,0.5,a):0.35+0.7*W)+(kind<0.5?1.2*(1.0-smoothstep(0.03,0.22,a)):0.0);
			// the same water on a bigger area is thinner
			float air_=smoothstep(1.4,2.4,r5.z);   // a blast of air from the tube: mist and fine drops, no strings or lumps
			float m=r3.y/max(W*len,0.02)*amount, in_=smoothstep(0.0,mix(0.035,0.22,air_),a), out_=1.0-smoothstep(mix(0.45,0.25,air_),1.0,t); v_a=vec4(kind,floor(hash11(r3.w*53.0+float(j))*16.0),0.0,0.0);
			if(kind<0.5) v_a.zw=vec2(min(m*1.15,3.0),min(m*0.14,0.3))*(1.0-0.75*air_)*mix(0.16,1.0,smoothstep(0.35,1.5,r3.y)); /* a small jet is only loose drops */ else if(kind<1.5) v_a.zw=vec2(min(m*1.0,2.6),min(m*(form>0.5?0.5:0.14),form>0.5?0.9:0.3))*0.8*(1.0-air_)*(form>0.5?1.0:smoothstep(1.8,3.4,r3.y)); else v_a.zw=vec2(0.45,0.7)*min(m*0.55,form>1.5?0.55:0.36)*r5.z;
			if(bil){ v_a.zw=vec2(2.5,2.4)*min(r3.y,1.5); v_ao=mix(0.52,1.10,q.y); v_cs=1.0; } v_a.zw*=in_*out_*in_a; v_stage=(bil?3.0:kind>1.5?3.6:7.0)*pow(clamp(t*(kind<0.5?0.75+0.45*q.y:1.0),0.0,1.0),0.75);
			v_f=vec3(smoothstep(0.4,1.3+W*0.8,dist)*(1.0-smoothstep(0.22+0.10*h.y,0.42+0.12*h.y,W/dist/ns))*(1.0-smoothstep(0.9,1.5,len/dist/ns)),waveSun(P),0.10+0.30*W); if(in_*out_<0.02) VERTEX=vec3(0.0,-5000.0,0.0); } } }
void fragment(){ vec3 c; float a; sprite(CAMERA_POSITION_WORLD,SCREEN_UV,VERTEX.z,0.0,PROJECTION_MATRIX,c,a); ALBEDO=c; ALPHA=a*keyhole(v_w,CAMERA_POSITION_WORLD); }
