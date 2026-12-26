// The single drops of a jet (same records as jet.gdshader).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shaders/spray.gdshaderinc"
#include "res://fx/shaders/drop_common.gdshaderinc"
uniform sampler2D rec : filter_nearest, repeat_disable;
uniform int per_jet = 48;
void vertex(){ int R=INSTANCE_ID/per_jet, j=INSTANCE_ID-R*per_jet; vec4 r0=texelFetch(rec,ivec2(R,0),0), r2=texelFetch(rec,ivec2(R,2),0), r3=texelFetch(rec,ivec2(R,3),0), r4=texelFetch(rec,ivec2(R,4),0); float age=fx_time-r0.w; vec2 q=VERTEX.xy; VERTEX=vec3(0.0,-5000.0,0.0); v_d=vec4(0.0);
	if(age>=0.0&&age<r2.w*1.8+r3.z&&float(j)<r4.w*float(per_jet)){
		vec4 r1=texelFetch(rec,ivec2(R,1),0), r5=texelFetch(rec,ivec2(R,5),0); vec3 h=hash32(vec2(r3.w*89.0+float(j)*1.7,float(j)*3.3+r3.w*17.0)), h2=hash32(vec2(float(j)*5.1+r3.w*31.0,r3.w*71.0+float(j)));
		float a=age-h.x*r3.z, life=r2.w*(0.8+0.9*h.y); if(a>0.0&&a<life){
			vec3 dir=r1.xyz, sx=normalize(cross(dir,abs(dir.y)>0.9?vec3(1.0,0.0,0.0):vec3(0.0,1.0,0.0))), sy=cross(sx,dir); vec2 th=hash22(vec2(float(j/9)*7.7+r3.w*61.0,r3.w*19.0)); bool str_=(j/9)%4==1; float an=(str_?th.x:h2.x)*6.2832, e=r3.x*1.35*sqrt(-log(max(str_?th.y:h2.y,0.02)))*(0.85+0.12*h2.y); vec3 d=normalize(dir+(sx*cos(an)+sy*sin(an))*e);
			float f=0.15+1.05*sqrt(h.z), hz=h2.z,big_=pow(hz,4.0),k=mix(2.2,0.35,big_); vec3 v=r2.xyz+d*(r1.w*f), p=r0.xyz+r4.xyz*(h.x*r3.z)+(hash32(vec2(float(j)+r3.w*7.0,3.1))-0.5)*r5.w*2.0+fly(v,a,k,9.8,WIND*0.6); float s=dropSize(hz,length(p-CAMERA_POSITION_WORLD),VIEWPORT_SIZE.y,abs(PROJECTION_MATRIX[1][1]));
			vec2 oq; vec4 od; vec3 ow; vec4 px_; VERTEX=dropQuad(p,flyVel(v,a,k,9.8,WIND*0.6),CAMERA_POSITION_WORLD,VIEWPORT_SIZE.y,abs(PROJECTION_MATRIX[1][1]),s,fract(h.y*7.0+h2.x),smoothstep(0.0,0.03,a)*(1.0-smoothstep(0.7,1.0,a/life)),q,oq,od,ow,px_); v_px=px_; v_q=oq; v_d=od; v_w=ow; } } }
void fragment(){ vec3 c; float a; dropColor(CAMERA_POSITION_WORLD,c,a); ALBEDO=c; ALPHA=a; }
