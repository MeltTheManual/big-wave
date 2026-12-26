// RIPPLE (compute, GLSL): a small height field around the rider in rest coordinates that follows the wave equation. The hull pushes water away where it comes and lets it back where it was: rings, bow wave, wake.
layout(local_size_x=8,local_size_y=8) in;
layout(set=0,binding=0,rgba16f) uniform restrict readonly image2D src;     // x height, y speed, z foam of steep ripples
layout(set=0,binding=1,rgba16f) uniform restrict writeonly image2D dst;
layout(push_constant,std430) uniform P{ vec4 h0,h1; vec4 d; vec4 drop; vec4 k; ivec4 sh; } p;   // hull before / now: x, z, depth, half length | directions | ring x, z, radius, depth | c^2 dt, damping, dt, texel | shift in texels, 0, publish
vec4 at(ivec2 q){ return any(lessThan(q,ivec2(0)))||any(greaterThanEqual(q,imageSize(src)))?vec4(0.0):imageLoad(src,q); }
float hull(vec2 r,vec4 h,vec2 d){ vec2 q=r-h.xy; q=vec2(dot(q,d),dot(q,vec2(-d.y,d.x)))/vec2(0.92,0.27); float l=dot(q,q); return h.z*exp(-l*l*0.9); }
void main(){
	ivec2 g=ivec2(gl_GlobalInvocationID.xy),q=g+p.sh.xy; int n=imageSize(dst).x; vec4 c=at(q),a=at(q+ivec2(1,0)),b=at(q-ivec2(1,0)),e=at(q+ivec2(0,1)),f=at(q-ivec2(0,1));
	if(p.sh.w==1){ vec2 s=vec2(a.x-b.x,e.x-f.x)/(2.0*p.k.w); imageStore(dst,g,vec4(c.x,s,c.z)); return; }
	float dg=at(q+ivec2(1,1)).x+at(q-ivec2(1,1)).x+at(q+ivec2(1,-1)).x+at(q+ivec2(-1,1)).x;
	float lap=(a.x+b.x+e.x+f.x)*0.6667+dg*0.1667-3.3333*c.x, v=(c.y+lap*p.k.x)*p.k.y, h=c.x+v*p.k.z; vec2 r=(vec2(g)+0.5-0.5*float(n))*p.k.w;   // r = relative to the centre of the field
	h+=hull(r,p.h0,p.d.xy)-hull(r,p.h1,p.d.zw);
	if(p.drop.w!=0.0){ vec2 u=(r-p.drop.xy)/p.drop.z; float l=dot(u,u); h+=p.drop.w*(1.0-l)*exp(-l); }
	vec2 w=smoothstep(vec2(0.5),vec2(0.44),abs((vec2(g)+0.5)/float(n)-0.5)); h=clamp(h,-0.45,0.45)*mix(0.9,1.0,w.x*w.y);
	float steep=length(vec2(a.x-b.x,e.x-f.x))/(2.0*p.k.w), fo=max(c.z*(1.0-p.k.z*0.9),smoothstep(0.42,0.95,steep)*w.x*w.y);
	imageStore(dst,g,vec4(h,v,fo,0.0));
}
