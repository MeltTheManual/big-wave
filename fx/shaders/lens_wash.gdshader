// A short film of water at the EDGE of the camera glass after a heavy event. The middle of the picture stays sharp: the fall itself must be seen.
shader_type canvas_item;
render_mode unshaded;
#include "res://core/waves.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 wash = vec4(0.0,0.0,0.0,1.78);   // age 0..1, strength, seed, aspect
float hgt(vec2 p){ float t=wash.x; p.x+=0.22*gnoise(p*vec2(1.6,1.1)+wash.z); return gnoise(vec2(p.x*3.1+wash.z,p.y*0.8-t*1.5))+0.26*gnoise(vec2(p.x*6.5,p.y*1.5-t*2.8)+wash.z)+0.03*gnoise(vec2(p.x*15.0,p.y*3.4-t*5.0)); }
void fragment(){ vec2 p=(SCREEN_UV-0.5)*vec2(wash.w,1.0); const float e=0.035; float a=hgt(p); vec2 g=vec2(hgt(p+vec2(e,0.0))-a,hgt(p+vec2(0.0,e))-a)/e;
	float drain=wash.x*1.9-0.45,edge=(0.5+p.y)*0.75+0.36*a; float c=smoothstep(drain-0.05,drain+0.22,edge)*wash.y; c*=smoothstep(0.55,1.0,length((SCREEN_UV-0.5)*vec2(1.75,1.9))+0.16*a); if(c<0.004) discard;   // it leaves from the top, the last strings hang low
	vec2 o=-clamp(g*0.011,-0.03,0.03)*vec2(1.0/wash.w,1.0)*c; vec2 eg=min(SCREEN_UV,1.0-SCREEN_UV); o*=smoothstep(0.0,0.07,min(eg.x,eg.y)); float b=0.0045*c; vec3 s=(textureLod(screen,SCREEN_UV+o,0.0).rgb*2.0+textureLod(screen,SCREEN_UV+o+vec2(b,b),0.0).rgb+textureLod(screen,SCREEN_UV+o-vec2(b,b*0.4),0.0).rgb)*0.25;
	float hi=smoothstep(3.0,9.0,g.x*0.6-g.y); COLOR=vec4(s*(1.0+0.05*a)+vec3(0.9,0.95,1.0)*hi*0.10*c,smoothstep(0.0,0.10,c)); }
