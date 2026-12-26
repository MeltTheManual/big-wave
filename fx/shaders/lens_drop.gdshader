// Water on the camera glass. The glass is very near the lens, so a drop is far out of focus: no round ball with a rim, but a flat, soft, uneven smear that bends the picture.
// All motion is worked out here from the time of the event: a drop holds, slips, runs down, leaves a wet trail that breaks up, and dries.
shader_type canvas_item;
render_mode unshaded;
#include "res://core/waves.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 res = vec2(1920.0,1080.0);
uniform vec4 ev[4];          // start time, amount, seed, speed of the air stream
uniform float now = 0.0;
varying flat vec4 v_c;       // seed, cover, half width / half height of the quad in units of the drop radius, wetness of the trail
varying flat vec4 v_t;       // trail: length in radii, 1 = runner | lens power, -
varying vec2 v_q;            // place in units of the drop radius, y down, origin in the head of the drop
void vertex(){ int e=INSTANCE_ID/64,i=INSTANCE_ID-e*64; vec4 V=ev[e]; vec2 q=VERTEX; VERTEX=vec2(-1000.0); v_c=vec4(0.0); v_t=vec4(0.0); v_q=q;
	float n=1.0+6.0*V.y*V.y; vec3 h=hash32(vec2(float(i)+0.5,V.z*37.0+float(e))),g=hash32(vec2(float(i)*3.1+7.0,V.z*11.0)); float t=now-V.x-h.z*0.10,life=(0.8+0.9*g.x)*(0.6+0.7*V.y);
	if(float(i)<n&&t>0.0&&t<life&&V.y>0.0){
		bool run=g.y<0.35*V.y; float r=(0.006+0.020*g.z*g.z*g.z+(run?0.007:0.0))*res.y; vec2 c=vec2(h.x,h.y*0.9); vec2 m=c-vec2(0.5,0.58); float ml=length(m*vec2(1.7,1.0)); if(ml<0.30) c+=normalize(m+vec2(1e-3))*(0.33-ml);   // keep the surfer clear
		float s=0.0; if(run) for(int j=0;j<4;j++){ float a=0.05+(float(j)+hash11(g.x*31.0+float(j)))*0.30; s+=smoothstep(a,a+0.26,t)*(0.35+hash11(g.y*17.0+float(j)*3.0)); }   // it holds, slips, holds
		float way=s*(0.10+0.10*g.x)*res.y, tl=way/r; vec2 p=c*res+vec2((c.x-0.5)*0.25*way,way);
		float dry=1.0-smoothstep(0.35,1.0,t/life),cov=smoothstep(0.0,0.07,t)*dry; r*=mix(0.85,1.0,dry);
		vec2 lo=vec2(-1.7,-1.7-tl),hi=vec2(1.7,1.8),o=mix(lo,hi,q*0.5+0.5); v_q=o; VERTEX=p+o*r; v_c=vec4(h.x*7.0+g.y*3.0,cov,0.0,0.0); v_t=vec4(tl,run?1.0:0.0,r/res.y,0.0); } }
/* height of the water film, 0 = dry glass */
float film(vec2 q,float sd,float tl){ float an=sd*6.0; mat2 R=mat2(vec2(cos(an),sin(an)),vec2(-sin(an),cos(an))); vec2 w=q+0.34*vec2(gnoise(q*0.85+sd*3.0),gnoise(q*0.85-sd*5.0+9.0)); vec2 a=R*w; float k=0.62+0.30*fract(sd*3.7);
	float d=length(a*vec2(1.0,1.0/k)); float h=1.0-smoothstep(0.25,1.12,d);   // an uneven patch
	vec2 b=q-vec2(cos(an*1.7),sin(an*1.7))*0.95; h=max(h,(1.0-smoothstep(0.05,0.50,length(b)*(1.0+0.25*gnoise(q*2.0+sd))))*0.7);      // a small one that touches it
	return h; }
void fragment(){ float tl=v_t.x,sd=v_c.x; const float e=0.09; float h=film(v_q,sd,tl); if(h*v_c.y<0.01) discard; vec2 g=vec2(film(v_q+vec2(e,0.0),sd,tl)-h,film(v_q+vec2(0.0,e),sd,tl)-h)/e; float gl=length(g); g/=1.0+0.7*gl;
	vec2 asp=vec2(res.y/res.x,1.0),off=g*v_t.z*1.5*asp; vec2 b=(0.007+0.62*v_t.z*h)*asp; vec3 s=vec3(0.0); for(int j=0;j<8;j++){ float a=float(j)*2.3999+sd,rr=sqrt((float(j)+0.5)/8.0); s+=textureLod(screen,clamp(SCREEN_UV+off+vec2(cos(a),sin(a))*rr*b,0.002,0.998),0.0).rgb; } s*=0.125;
	s*=1.0-0.10*clamp(g.y,-1.0,1.0);   // a very weak light side below and dark side above
	COLOR=vec4(s,smoothstep(0.0,0.75,h)*v_c.y*0.72); }
