// FOAM (compute, GLSL, with the wave model): foam that sticks to the water around the rider. x fresh foam, y old foam and air in the water. Broken waves, landings and the end of the wake feed it.
layout(local_size_x=8,local_size_y=8) in;
layout(set=0,binding=0,rgba16f) uniform restrict readonly image2D src;
layout(set=0,binding=1,rgba16f) uniform restrict writeonly image2D dst;
layout(set=0,binding=2,std430) restrict readonly buffer S{ vec4 stamp[]; };      // x, z (relative to the centre), radius, strength
layout(push_constant,std430) uniform P{ vec4 c; vec4 d; ivec4 sh; } p;            // centre x, z, texel, dt | fades | shift, count of stamps
vec4 at(ivec2 q){ return any(lessThan(q,ivec2(0)))||any(greaterThanEqual(q,imageSize(src)))?vec4(0.0):imageLoad(src,q); }
void main(){
	ivec2 g=ivec2(gl_GlobalInvocationID.xy),q=g+p.sh.xy; int n=imageSize(dst).x; float li=at(q).z*exp(-p.c.w/1.6); vec2 c=at(q).xy,b=0.25*(at(q+ivec2(1,0)).xy+at(q-ivec2(1,0)).xy+at(q+ivec2(0,1)).xy+at(q-ivec2(0,1)).xy);
	c=mix(c,b,p.d.z); c.x*=p.d.x; c.y=max(c.y*p.d.y,c.x*0.85); vec2 l=(vec2(g)+0.5-0.5*float(n))*p.c.z, r=l+p.c.xy; float zb=waveBend(r.x);
	for(int i=0;i<NWAVES;i++){ float u=(r.y-zb-waveA(i).x)/WH0; if(u>-1.8&&u<0.62){ vec3 ph=wavePhase(r.x,waveA(i),waveB(i)); float w=smoothstep(0.88,1.0,ph.x)*(1.0-0.75*smoothstep(1.35,1.95,ph.x))*smoothstep(-1.8,-1.0,u)*smoothstep(0.62,0.25,u);
		if(w>0.01){ w*=clamp(0.72+0.45*gnoise(r*0.23)+0.25*gnoise(r*0.9),0.0,1.0); c=max(c,vec2(w,w*0.95)); } } }
	for(int i=0;i<p.sh.z;i++){ vec4 s=stamp[i]; vec2 e=l-s.xy; if(s.z<0.0){ float a=length(e)/-s.z; li=max(li,s.w*exp(-a*a*1.4)); continue; } float a=length(e)/s.z; if(a<1.6){ float k=gnoise(r*1.3)*0.5+gnoise(r*3.1)*0.4; a=(1.0-smoothstep(0.35,1.15,a+k*0.55))*clamp(0.7+0.6*k,0.15,1.0)*s.w; c=max(c,vec2(a)); } }
	imageStore(dst,g,vec4(min(c,vec2(1.0)),li,1.0));
}
