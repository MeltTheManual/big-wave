shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Waterfalls: UV.x across, UV.y = metres of the way down; COLOR.r = sun, COLOR.g = place 0..1
#include "res://world/sky.gdshaderinc"
global uniform vec4 g_time;
global uniform vec4 g_sun_color;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D clear_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 sky_light = vec3(0.34, 0.46, 0.62);
varying vec3 w;
void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){ float t = g_time.x, x = UV.x - 0.5; float a = texture(noise_tex, vec2(UV.x * 0.09 + COLOR.b, UV.y / 85.0 - t * 0.115)).r, b = texture(noise_tex, vec2(UV.x * 0.23 + COLOR.b, UV.y / 38.0 - t * 0.21)).g, m = texture(noise_tex, vec2(COLOR.b, UV.y / 60.0)).g - 0.5;
	float edge = smoothstep(0.5, 0.18, abs(x + m * 0.35)), al = edge * clamp(0.30 + 1.0 * a + 1.1 * (b - 0.45), 0.0, 1.0) * smoothstep(0.0, 0.06, COLOR.g) * mix(1.0, 0.45, smoothstep(0.75, 1.0, COLOR.g));
	vec3 c = vec3(0.86, 0.90, 0.92) * (g_sun_color.rgb * g_sun_color.a * 0.42 * COLOR.r + sky_light * 0.85); ALBEDO = world_haze(c, (w - CAMERA_POSITION_WORLD) * 1.05, clear_tex); FOG = vec4(0.0); ALPHA = clamp(al, 0.0, 1.0); }
