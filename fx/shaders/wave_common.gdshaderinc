// Places on the waves for the spray of the crest. slots = indices of the big waves near the camera, nearest first.
uniform ivec4 slots = ivec4(0,1,2,3);
struct Crest { float x,b,H,side,t0; vec4 A,B; };
int waveSlot(int s){ return s<2?(s<1?slots.x:slots.y):(s<3?slots.z:slots.w); }
/* wave data a seconds ago */
void back(inout vec4 A,vec4 B,float a){ A.x-=CEL*a; A.w=max(-90.0,A.w-B.w*a); A.z-=B.z*a; }
/* the visible lower edge of the thrown lip, as u. The ocean pulls the tip back in fingers and eats holes into it (ocean/water.gdshaderinc: "ragged lip" and "cut"): same noise, same amounts */
float lipEdge(float x,float b,vec4 B){ float g=0.5+0.55*gnoise(vec2(x*0.21,B.y+g_time.x*0.10))+0.36*gnoise(vec2(x*0.67,B.y*2.0+g_time.x*0.2)); float cut=smoothstep(0.60,0.74,b)*(1.0-smoothstep(0.9,1.0,b));
	return 0.5+(-13.2+11.0*0.105*smoothstep(0.44,0.66,b)*clamp(g,0.0,1.3)+cut*(1.7+0.9*gnoise(vec2(x*0.9,3.0+B.y))))/WL; }
/* place on the surface: u along the wave profile */
vec3 onWave(float x,float u,vec3 ph,vec4 A,float t){ vec4 q=waveTab(g_table0,u,ph.x); vec2 r=vec2(x,(u-0.5)*WL+waveBend(x)+A.x); return vec3(x,ph.y*q.y+waveChop(r,t).x*chopFade(q.y,q.z),r.y+waveReach(ph.y)*q.x); }
