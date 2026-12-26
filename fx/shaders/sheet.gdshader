// Water sheets. The surface is spanned by (moment at which the water left, speed with which it left), so every point of it follows its real flight:
// a closed sheet at the rail that opens to a web, strings and drops on its way. Used for the carve plume (history of the rail) and for crowns (bursts).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shaders/spray.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2DArray tex_sheet : filter_linear_mipmap_anisotropic, repeat_enable;   // 0..7 break-up, 8 9 strings, 10 11 veil
uniform sampler2D hist : filter_nearest, repeat_disable;   // plume 192 x 4: place, time | direction out, speed | carried velocity, power | up, metres along the rail.   crown 8 x 4: place, time | up, speed | carried velocity, power | forward, seed | size, length of life, half angle of a fan (0 = closed ring), 1 = blade of clear teal water
uniform int head = 0;
uniform bool crown = false;
uniform bool dash = false;       // the history is the middle of the board and the sheet stands at both sides (odd instances: the other side)
uniform float near_fade = 1.0;   // larger: crowns fade out farther from the camera (saves time on high and lower)
uniform int layers = 5;
varying vec3 v_w; varying vec2 v_uv; varying vec4 v_s;     // stage, thickness, sun, fade
varying float v_bl; varying float v_gap; varying float v_cs; varying float v_e; varying vec2 v_t;                                            // share of the speed, age
void vertex(){ vec2 g=VERTEX.xy; vec3 P=vec3(0.0,-5000.0,0.0); v_s=vec4(0.0); v_uv=vec2(0.0); v_t=vec2(0.0); v_e=0.0; v_cs=1.0; v_bl=0.0; float ln=1.0/max(float(layers-1),1.0);
	if(!crown){ int N=textureSize(hist,0).x; int c=int(g.x+0.5); int s=(head-c+N)%N; vec4 h0=texelFetch(hist,ivec2(s,0),0),h1=texelFetch(hist,ivec2(s,1),0),h2=texelFetch(hist,ivec2(s,2),0),h3=texelFetch(hist,ivec2(s,3),0);
		float a=fx_time-h0.w; float ly=float(INSTANCE_ID); if(dash){ float si=mod(ly,2.0)<0.5?1.0:-1.0; ly=floor(ly*0.5); h1.xyz*=si; h0.xyz+=h1.xyz*0.28; v_bl=0.38; } float f=pow(g.y,1.25), s0=h3.w; if(a>=0.0&&a<3.0&&h0.w>-1e3){
			// tongues: the speed at the edge changes along the rail, so the sheet grows long fingers
			float n=gnoise(vec2(s0*0.55+ly*13.7,ly*3.1))*0.55+gnoise(vec2(s0*1.7-ly*7.3,2.7+ly))*0.38+gnoise(vec2(s0*4.6+ly*5.1,8.7))*0.2; float up_=smoothstep(3.0,16.0,h1.w), tip=h1.w*clamp(0.80+0.62*n,0.25,1.45)*(1.0-0.12*ly*ln);
			float el=(dash?0.30:0.0)+0.34+0.46*up_+(0.20+0.24*up_)*g.y+0.14*gnoise(vec2(s0*0.33,4.0))+(ly*ln-0.35)*0.20*(0.35+g.y); vec3 d=normalize(h1.xyz*cos(el)+h3.xyz*sin(el)); float k=0.55; vec3 v=h2.xyz+d*(tip*f);
			P=h0.xyz+fly(v,a,k,9.2,WIND*0.5); v_uv=vec2(s0*0.42+ly*0.37,-f*(0.55+0.06*tip)+ly*0.61); float power=h2.w; v_t=vec2(f,a); v_cs=mix(0.42,1.0,smoothstep(0.02,0.55,f*(0.35+1.6*a)))*mix(0.72,1.0,ly*ln);   // thick and dark at the rail, thin and bright outside
			float ex=1.0+a*tip*0.22; v_s=vec4(7.0*pow(clamp(a*(0.75+0.75*f)/0.62,0.0,1.0),0.8),2.1/ex,waveSun(P),smoothstep(0.0,0.012,a+0.01)); v_e=min(smoothstep(0.0,0.75,power),1.0-smoothstep(0.45,1.0,g.y))*(1.0-smoothstep(0.35,1.15,a)); v_e=min(v_e,mix(1.0,smoothstep(0.0,0.45,g.y),smoothstep(0.03,0.22,a)));   // its foot tears off the water and thins out: no clean lower edge
		} else P=h0.xyz; }
	else { int s=INSTANCE_ID/layers,ly=INSTANCE_ID-s*layers; vec4 h0=texelFetch(hist,ivec2(s,0),0),h1=texelFetch(hist,ivec2(s,1),0),h2=texelFetch(hist,ivec2(s,2),0),h3=texelFetch(hist,ivec2(s,3),0),h4=texelFetch(hist,ivec2(s,4),0); float a=fx_time-h0.w-0.02*float(ly),L=max(h4.y,0.1),al_=a/L; if(a>=0.0&&al_<1.5&&h2.w>0.0){
		float sec=h4.z,an=sec>0.0?(g.x/36.0-1.0)*sec:g.x/72.0*6.28318, f=pow(g.y,1.1), l=float(ly)*ln*2.0; vec3 up=h1.xyz,fw=h3.xyz,rt=cross(up,fw); vec2 cs=vec2(cos(an),sin(an)); float n=gnoise(cs*1.6+h3.w*7.0+l*3.0)*0.6+gnoise(cs*4.3+h3.w*17.0-l)*0.45+gnoise(cs*10.0+l*11.0+h3.w)*0.2;
		float tip=h1.w*clamp(0.75+0.8*n,0.2,1.5)*(1.0-0.2*l), el=0.62+0.32*l+0.25*gnoise(cs*1.2+h3.w*3.0+9.0); if(sec>0.0){ tip=h1.w*(1.0-0.45*pow(abs(an)/sec,3.0))*(0.93+0.16*n)*(1.0-0.06*l); el=0.40+0.08*l+0.34*g.y*g.y+0.08*gnoise(cs*1.5+h3.w*3.0); v_bl=h4.w; } vec3 d=normalize((fw*cs.x+rt*cs.y)*cos(el)+up*sin(el)); vec3 v=h2.xyz*(1.0-0.25*f)+d*(tip*f); P=h0.xyz+(fw*cs.x*1.0+rt*cs.y*0.45)*0.55*h4.x+fly(v,a,0.6,9.4,WIND*0.5);
		v_uv=vec2(g.x/72.0*3.0+l*0.3,-f*(0.5+0.05*tip)+h3.w); float ex=1.0+a*tip*(sec>0.0?0.10:0.3)/sqrt(h4.x); v_t=vec2(f,a); v_s=vec4(7.0*pow(clamp(al_*(0.8+0.6*f)/(sec>0.0?1.5:0.7),0.0,1.0),0.8),2.2/ex,waveSun(P),smoothstep(0.015,0.10,a)); v_e=min(min(h2.w*1.3,1.0),1.0-smoothstep(0.45,1.0,g.y))*(1.0-smoothstep(sec>0.0?0.62:0.4,1.05,al_)); v_e=min(v_e,mix(1.0,smoothstep(0.0,0.5,g.y),smoothstep(0.05,0.35,al_))); if(sec>0.0) v_e*=1.0-smoothstep(0.72,1.0,abs(an)/sec); float ea=(1.0-exp(-0.6*a))/0.6; v_cs=mix(1.0,cloudSun(P-h0.xyz-h2.xyz*ea,0.35+0.42*h1.w*ea,2.2*min(h2.w,1.0)),smoothstep(0.0,0.12,a)); } }
	v_gap=v_s.w>0.0?(seaGap(P)-0.03)/0.45+1.5*(1.0-smoothstep(0.03,0.25,v_t.y)):1.0;   // it is eaten away where it falls back into the water, without a straight cut
	v_w=P; VERTEX=P; }
void fragment(){ float edge=v_e*clamp(v_gap,0.0,1.0); if(v_s.y*v_s.w<0.01||edge<=0.0) discard; float z=PROJECTION_MATRIX[3][2]/(textureLod(depth_tex,SCREEN_UV,0.0).r+PROJECTION_MATRIX[2][2]), soft=clamp((z+VERTEX.z)/0.14,0.0,1.0); vec3 cam=CAMERA_POSITION_WORLD,D=v_w-cam; float dist=length(D); D/=dist; soft*=smoothstep(0.4,1.5,crown&&v_bl<=0.0?dist/near_fade:dist); if(soft<=0.0) discard;
	float st=clamp(v_s.x,0.0,6.99),s0=floor(st); vec4 T=mix(texture(tex_sheet,vec3(v_uv,s0)),texture(tex_sheet,vec3(v_uv,s0+1.0)),st-s0);
	vec2 ux=dFdx(v_uv),uy=dFdy(v_uv); vec3 px_=dFdx(v_w),py_=dFdy(v_w); if(T.a*T.a*v_s.y*v_s.w*edge<0.0004) discard;
	// young water is a closed sheet with a web of holes; older water is only a density, and the drop field draws the drops in it
	float old_=smoothstep(1.2,3.6,v_s.x)*smoothstep(0.03,0.14,v_t.y); float Ts=textureLod(tex_sheet,vec3(v_uv,min(s0,5.0)),3.2).a*1.12;
	vec3 N=normalize(cross(px_,py_)); if(dot(N,D)>0.0) N=-N; float nv=max(-dot(N,D),0.22);
	// the border is eaten away: only the thick strings and drops of the pattern reach over it, so no edge of the mesh shows
	float cut=1.0-edge; float tau=6.0*T.a*T.a*v_s.y*v_s.w*soft/nv*smoothstep(cut*0.62,cut*0.62+0.16,T.a)*smoothstep(0.0,0.35,edge); float al=1.0-exp(-tau); vec3 rf=vec3(0.0); if(old_>0.0){ float t2=6.0*Ts*Ts*v_s.y*v_s.w*soft/max(nv,0.6)*smoothstep(0.0,0.9,edge)*(1.0-0.45*v_t.x),wet=pow(1.0-exp(-t2*0.95),1.3),dr=dropField(tex_sheet,v_uv*2.4,ux*2.4,uy*2.4,5.0,wet,rf); float an=dr+(1.0-dr)*(1.0-exp(-t2*0.26)); al=mix(al,an,old_); tau=mix(tau,t2,old_); rf*=dr*old_; } if(al<0.004) discard;
	float lit=dot(N,g_sun_dir.xyz); float s=mix(0.45+0.65*T.b,0.62+0.45*max(lit,0.0),smoothstep(-0.25,0.35,lit)); vec2 sl=mix((T.rg-0.5)*2.0,rf.xy*0.4,old_); float rel=clamp(1.0+dot(sl,vec2(1.0,1.3)),0.35,1.9); s*=rel*v_cs;
	s=pow(max(s,0.0),1.25)*mix(0.80,1.12,smoothstep(0.1,0.8,v_t.x)); vec3 c=sprayColor(s,0.80*mix(0.60,1.0,v_cs)*mix(1.0,rel,0.55)*mix(0.72,1.05,smoothstep(0.05,0.6,v_t.x)),0.55+0.3*N.y+0.3*sl.y,tau*0.8,D,v_s.z);
	// young thick water is still glassy: a little of its green comes through
	float glass=(1.0-smoothstep(0.6,2.6,v_s.x))*smoothstep(0.5,2.5,tau); c=mix(c,c*vec3(0.62,0.92,0.95),0.45*glass);
	if(glow_n>0.0) c+=nightGlow(exp(-v_t.y*3.2))*0.9;
	if(v_bl>0.0){ // water that he uses as a weapon: clear teal body, white front line, a light of its own so that it also reads at night
		float front=smoothstep(0.50,0.72,v_t.x)*(1.0-smoothstep(0.80,0.98,v_t.x)),day=0.35+0.65*clamp(dot(sky_low,vec3(0.4)),0.0,1.0); vec3 teal=vec3(0.05,0.95,0.86)*(0.35+0.75*T.b)*day*1.25+vec3(0.0,0.16,0.15); float k=v_bl*(1.0-0.55*front); c=mix(c,teal+c*vec3(0.10,0.30,0.28),k); c+=vec3(1.3,2.2,2.1)*front*v_bl*day*(1.0-smoothstep(0.25,0.7,v_t.y)); if(v_bl>0.5) al=mix(al,max(al,0.42*smoothstep(0.02,0.45,edge)*soft*(0.55+0.9*T.b)*(1.0-smoothstep(0.20,0.42,v_t.y))),v_bl*(1.0-old_*0.6)); c*=mix(vec3(1.0),vec3(0.50,0.92,1.10),night); vec3 S=keep.xyz-cam; float sl_=dot(S,D),e_=length(S-D*sl_); if(v_bl>0.5) al*=1.0-0.9*smoothstep(2.3,0.9,e_)*smoothstep(sl_+0.5,sl_-0.8,dist); }   // the man stays clear behind his own water
	ALBEDO=c; ALPHA=al*keyhole(v_w,cam); }
