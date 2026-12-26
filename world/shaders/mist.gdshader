shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords, depth_draw_never, blend_mix;
// custom.z = 1: still haze in a valley
// Salt mist over the surf: wide soft cards. INSTANCE_CUSTOM: seed, strength, -, -
#include "res://world/sky.gdshaderinc"
global uniform vec4 g_time;
global uniform vec4 g_sun_color;
uniform float amount = 1.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D clear_tex : filter_linear_mipmap, repeat_enable;
varying vec3 cu;
varying vec2 sz;
void vertex(){ cu = INSTANCE_CUSTOM.xyz; vec3 c = MODEL_MATRIX[3].xyz, v = CAMERA_POSITION_WORLD - c; vec3 f = normalize(vec3(v.x, 0.0, v.z)); sz = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)); VERTEX = c + vec3(f.z, 0.0, -f.x) * (UV.x - 0.5) * sz.x + vec3(0.0, (1.0 - UV.y) * sz.y, 0.0); }
void fragment(){
	vec2 p = vec2(UV.x, 1.0 - UV.y), q = p * sz; float t = g_time.x; float n = texture(noise_tex, q / vec2(110.0, 80.0) + vec2(cu.x * 7.1 - t * 0.010, cu.x * 3.3 - t * 0.012)).g, m = texture(noise_tex, q / vec2(420.0, 260.0) + vec2(cu.x * 2.3 - t * 0.0045, cu.x - t * 0.003)).g, s = texture(noise_tex, vec2(cu.x * 5.0, t * 0.012)).g;
	float side = smoothstep(0.0, 0.35, p.x) * smoothstep(1.0, 0.65, p.x), top = 1.0 - smoothstep(0.15, 0.55 + 0.45 * m, p.y + (0.5 - n) * 0.5); float al = side * top * smoothstep(0.0, 0.05, p.y) * smoothstep(0.38, 0.78, m * 0.65 + n * 0.45) * (0.25 + 1.1 * smoothstep(0.35, 0.65, s)) * cu.y;
	if(cu.z > 0.5) al = side * (1.0 - smoothstep(0.25, 1.0, p.y + (0.5 - m) * 0.5)) * (0.35 + 0.9 * smoothstep(0.35, 0.65, m)) * cu.y; float soft = cu.z > 0.5 ? 160.0 : 26.0;
	vec4 dp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0); al *= smoothstep(0.0, soft, VERTEX.z - dp.z / dp.w);      // no hard line where the card meets the ground
	vec3 v = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD; vec3 air = sky_soft(clear_tex, sky_uv(normalize(vec3(v.x, length(v) * 0.05, v.z))), 4.0);
	ALBEDO = mix(air * 0.50 + g_sun_color.rgb * g_sun_color.a * (0.12 + 0.14 * n), air * 0.75 + g_sun_color.rgb * g_sun_color.a * 0.05, cu.z); FOG = vec4(0.0); al *= smoothstep(25.0, 190.0, length(v)) * amount; ALPHA = clamp(al, 0.0, 0.75);      // thin when the camera is near
}
