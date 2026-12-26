// OCEAN: functions that read the living sea, the ripples and the hull. Needs core/waves.gdshaderinc first. r = rest coordinate (x, zr). Other modules may include it.
#ifndef ANISO
#define ANISO filter_linear_mipmap_anisotropic
#endif
global uniform sampler2DArray g_sea_disp : filter_linear_mipmap, repeat_enable;                 // movement x, y, z in m, fold
global uniform sampler2DArray g_sea_slope : ANISO, repeat_enable;    // slope x, slope z, slope^2, foam of whitecaps
global uniform sampler2D g_ripple : filter_linear, repeat_disable;                              // height, slope x, slope z, foam
global uniform vec4 g_ripple_rect;
const vec4 SL=vec4(173.0,41.7,10.3,2.63); const float SH=0.5/256.0;
/* sp = distance of the vertices in m: waves that the mesh cannot show are left out, so nothing swims */
vec3 seaDisp(vec2 r,float sp,vec3 k){
	vec4 l=clamp(log2(max(sp,0.001)*256.0/SL)+0.6,0.0,8.0); vec3 d=textureLod(g_sea_disp,vec3(r/SL.x+SH,0.0),l.x).xyz*k.x;
	if(k.y>0.0&&l.y<6.5) d+=textureLod(g_sea_disp,vec3(r/SL.y+SH,1.0),l.y).xyz*k.y;
	if(k.z>0.0&&l.z<6.5) d+=textureLod(g_sea_disp,vec3(r/SL.z+SH,2.0),l.z).xyz*k.z; return d; }
vec4 rippleAt(vec2 r){ vec2 q=(r-g_ripple_rect.xy)*g_ripple_rect.z+0.5,e=smoothstep(vec2(0.5),vec2(0.42),abs(q-0.5)); return e.x*e.y>0.0?textureLod(g_ripple,q,0.0)*e.x*e.y:vec4(0.0); }
/* near the board the free surface turns into the plane in which the board floats. Same rule for shape and light */
float hullAt(vec2 r){ vec2 q=r-g_hull.xy; if(g_hull2.w<=0.0||dot(q,q)>9.0) return 0.0; q=vec2(dot(q,g_hull.zw)/1.35,dot(q,vec2(-g_hull.w,g_hull.z))/0.72); float l=dot(q,q); return g_hull2.w*exp(-l*l); }
