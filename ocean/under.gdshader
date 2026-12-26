shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled, skip_vertex_transform;
// UNDER WATER: the space below the surface. Fills everything that is not water surface with water fog. The surface itself (water.gdshaderinc) has its own fog.
#include "res://core/waves.gdshaderinc"
#include "res://ocean/sea.gdshaderinc"
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable; uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable; uniform vec3 amb[6]; uniform vec3 water_sun=vec3(1.0); uniform vec3 water_sky=vec3(1.0); uniform vec3 foam_tint=vec3(1.0); uniform vec3 foam_sun=vec3(1.0); uniform sampler2D foam_a : filter_linear_mipmap, repeat_enable;
varying float vOn;
void vertex(){ POSITION=vec4(VERTEX.xy*2.0,1.0,1.0); vec3 c=CAMERA_POSITION_WORLD; vec2 r=c.xz; vec3 p=vec3(0.0); for(int i=0;i<6;i++){ p=surfacePos(r,g_time.x)+seaDisp(r,0.4,vec3(1.0,1.0,0.0)); r+=(c.xz-p.xz)*0.8; } vOn=smoothstep(-0.02,0.10,p.y-c.y)*step(distance(p.xz,c.xz),1.0); }
void fragment(){ vec2 uv=SCREEN_UV; float z=textureLod(depth_tex,uv,0.0).r;
	if(vOn<=0.0){          // camera in the air: between the two sides of the torn lip one looks into the water. The inside is bright, churned water, never an empty hole
		if(z>1e-6) discard; vec4 w=INV_PROJECTION_MATRIX*vec4(uv*2.0-1.0,0.5,1.0); vec3 dir=normalize((INV_VIEW_MATRIX*vec4(w.xyz/w.w,0.0)).xyz); if(dir.y>-0.004) discard;
		vec2 q=vec2(atan(dir.x,-dir.z)*2.2,dir.y*4.0)+CAMERA_POSITION_WORLD.xz*0.05; float l=textureLod(foam_a,q,1.5).r*0.6+textureLod(foam_a,q*2.7,1.5).r*0.4; vec3 S=g_sun_color.rgb*g_sun_color.w; ALBEDO=mix(amb[2]*water_sky*vec3(0.12,0.40,0.38)+S*water_sun*vec3(0.010,0.075,0.066),amb[2]*foam_tint*vec3(0.80,0.95,0.98)+S*foam_sun*0.10,0.72+0.28*smoothstep(0.35,0.75,l)); ALPHA=1.0; }
	else { vec4 v=INV_PROJECTION_MATRIX*vec4(uv*2.0-1.0,z,1.0); float d=z<=1e-6?200.0:min(length(v.xyz/v.w),200.0); vec4 w=INV_PROJECTION_MATRIX*vec4(uv*2.0-1.0,0.5,1.0); vec3 dir=normalize((INV_VIEW_MATRIX*vec4(w.xyz/w.w,0.0)).xyz);
	float up=dir.y*0.5+0.5,s=pow(max(dot(dir,normalize(g_sun_dir.xyz*vec3(0.75,1.3,0.75))),0.0),4.0); vec3 deep=amb[2]*water_sky*mix(vec3(0.008,0.040,0.062),vec3(0.05,0.19,0.21),up*up)+g_sun_color.rgb*g_sun_color.w*water_sun*vec3(0.004,0.030,0.032)*(0.3+s*1.6)*up;
	vec3 T=exp(-vec3(0.34,0.11,0.10)*d); ALBEDO=textureLod(screen_tex,uv,0.0).rgb*T+deep*(1.0-T); ALPHA=vOn; } }
