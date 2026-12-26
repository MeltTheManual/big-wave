// THE WAVE GOES OVER THE CAMERA (a fall in the tube or under the lip): white water rushes over the whole picture. Four clouds of foam come toward the camera one after the other and fly along `way`;
// between them the dark blue-green water. Lit like all foam (light from above), so it follows every mood. It is a card before everything in the world and goes through the same tone mapping; ui, words and marks are above it.
shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, blend_mix;
#include "res://core/waves.gdshaderinc"
uniform sampler2D foam_a : filter_linear_mipmap, repeat_enable, hint_default_black;   // of ocean: lace, bubbles, patches, streaks
uniform sampler2D foam_n : filter_linear_mipmap, repeat_enable;                       // slope x, slope y, hollow light
uniform vec3 sun_light; uniform vec3 sky_up; uniform vec3 sky_low; uniform float night=0.0; uniform float glow_n=0.0;
uniform vec4 over=vec4(0.0);      // clock of the flow, 0..1 it comes in, 0..1 it opens, seed
uniform vec4 way=vec4(0.0,-1.0,0.0,0.0);   // xy = on the picture: where the water flows to, z = 1: reduced motion (a calm fade), w = 0..1 he is on the way up: thinner and lighter
varying vec2 v_up;
void vertex(){ POSITION=vec4(VERTEX.xy*2.0-1.0,1.0,1.0); vec2 u=(VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xy; v_up=u/max(length(u),0.2); }
void fragment(){ vec2 p=(SCREEN_UV-0.5)*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,-1.0); /* y up, height 1 */ float t=over.x,calm=way.z,rise=way.w; vec2 w=way.xy; float up=dot(p,v_up);
	// slow big swirl: the streams are bent, never straight lines
	vec2 b=vec2(gnoise(p*1.7+vec2(over.w,t*0.9)),gnoise(p*1.7+vec2(t*0.8,over.w+7.0))); vec2 q=p+b*0.16;
	float cov=0.0,li=0.0,front=0.0,dn=0.0; float big=gnoise(q*1.25-w*t*1.1+vec2(over.w*5.0,3.0)); vec2 side=vec2(-w.y,w.x);
	// ein = how far the front of the wave has passed this place, eout = how far it is from the hole that opens in the middle; both edges are white
	float ein=over.y*2.05-0.95-dot(p,w)*0.62-0.16*big-0.12*b.x,eout=length(p*vec2(0.72,1.0))+0.12*b.y+0.14*big-over.z*1.45+0.15;
	float more=calm>0.5?0.1:mix(0.34,0.12,smoothstep(0.35,1.0,t))+0.55*(1.0-smoothstep(0.0,0.45,ein))+0.55*smoothstep(0.0,0.15,over.z)*(1.0-smoothstep(0.0,0.30,eout));
	for(int i=0;i<4;i++){ float ph=t*1.25+float(i)*0.25+over.w,c=floor(ph),f=ph-c; float a=smoothstep(0.0,0.35,f)*(1.0-smoothstep(0.70,1.0,f)); if(a<0.01) continue;
		float s=mix(1.55,0.50,f*(0.5+0.5*f)),an=(hash11(float(i)+c*4.3)-0.5)*0.9; vec2 m0=q*s-w*t*mix(0.45,0.80,f); vec2 r=vec2(dot(m0,side),dot(m0,w)*0.62); /* long in the way of the flow */ mat2 R=mat2(vec2(cos(an),sin(an)),vec2(-sin(an),cos(an))); r=R*r+hash22(vec2(float(i)*3.1+c,over.w*9.0+c*1.7));
		vec2 L=R*normalize(vec2(dot(v_up,side),dot(v_up,w)*0.62)+1e-4); float lod=max(log2(s*2048.0/VIEWPORT_SIZE.y),0.0)+0.45; vec4 F=textureLod(foam_a,r,lod); vec3 G=textureLod(foam_n,r,lod).xyz; float h0=textureLod(foam_a,r*0.8,5.2).b,h1=textureLod(foam_a,(r+L*0.06)*0.8,5.2).b;
		float h=h0*0.85+F.r*0.62+big*0.55-0.80+more,m=smoothstep(-0.10,0.42,h)*a; float lit=0.44+(h0-h1)*3.4-dot(G.xy*2.0-1.0,L)*0.55+(G.z-0.5)*0.5+(F.r-0.55)*0.55; lit=(lit-0.47)*2.3; lit=(0.52+0.46*lit/(1.0+abs(lit)))*mix(0.55,1.0,smoothstep(0.05,0.75,f)); /* soft at both ends: no flat plates */   // far clouds lie deeper in the water: darker
		li=mix(li,lit,m); cov+=(1.0-cov)*m; front=mix(front,h0*0.75+F.r*0.55-0.55,a*0.5); }
	li=clamp(li/max(cov,0.05),0.0,1.0);
	// the water between the foam: dark, lighter toward the light from above, with small bubbles
	vec2 bq=q*1.5-w*t*1.5; vec4 B=textureLod(foam_a,bq,max(log2(3072.0/VIEWPORT_SIZE.y),0.0)+0.2); float top=smoothstep(-0.7,0.8,up+0.35*b.x+0.2*big); vec3 sun=sun_light; vec3 deep=(sky_up*vec3(0.020,0.092,0.120)+sun*vec3(0.002,0.022,0.027))*mix(0.38+0.35*rise,1.6+0.7*rise,top*top);
	deep+=(sky_low*0.10+sun*0.03)*smoothstep(0.40,0.95,B.g*0.65+B.r*0.35)*mix(0.4,1.0,top)*vec3(0.40,0.95,1.0);
	// foam under water is blue-green where it is thin or in the shadow, and never brighter than the foam of the sea
	vec3 foam=sun*mix(vec3(0.010,0.045,0.055),vec3(0.32,0.36,0.365),li*li*(1.4-0.4*li))+mix(sky_low,sky_up,0.5)*mix(vec3(0.06,0.17,0.21),vec3(0.46,0.56,0.58),li); foam*=mix(0.55,1.05,top)*mix(vec3(0.45,0.80,0.86),vec3(1.0),smoothstep(0.25,0.85,cov));
	foam+=glow_n*(0.25+0.75*li)*vec3(0.03,0.42,0.62)*0.35; vec3 col=mix(deep,foam,cov*mix(0.96,0.85,rise)); if(calm>0.5) col=mix(col,mix(deep,foam,0.55),0.45);
	// in: from the side of the wave with a front of lumps; out: from the middle, the lace stays last
	float al; if(calm>0.5) al=smoothstep(0.0,1.0,over.y)*(1.0-smoothstep(0.0,1.0,over.z)); else { float lace=(front+0.10)*0.42; al=smoothstep(0.0,0.13,ein+lace)*smoothstep(0.0,0.13,eout*step(0.0001,over.z)+(1.0-step(0.0001,over.z))+lace-0.06); }
	if(al<0.004) discard; ALBEDO=col; ALPHA=al; }
