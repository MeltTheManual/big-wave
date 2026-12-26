shader_type sky;
render_mode disable_fog;
#include "res://world/sky.gdshaderinc"
global uniform vec4 g_time;
global uniform vec4 g_sun_dir;
global uniform vec4 g_sun_color;
uniform sampler2D clear_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D cloud_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D cloud_b : filter_linear_mipmap, repeat_enable;     // clouds of the next mood
uniform vec3 disc = vec3(26.0, 1.6, 0.16);  // light of the disc, near glow, wide glow
uniform float disc_size = 0.62;             // degrees
uniform float gap_a = 1.0;                  // 1 = clouds stay away from the sun (noon), 0 = the photograph has its own light there
uniform float gap_b = 1.0;
uniform float gain_a = 1.0;                 // range of the cloud picture: small at night, so dark colours have no steps
uniform float gain_b = 1.0;
uniform float moon = 0.0;                   // 0 sun, 1 moon with dark seas
uniform float stars = 0.0;
uniform vec3 sea_light = vec3(0.085, 0.165, 0.185);   // light that comes up from the sea, seen by skin and board
uniform float sea_glow = 0.42;
float h31(vec3 p){ p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
vec3 star_field(vec3 d, float t){ vec3 c = vec3(0.0); for(int i = 0; i < 2; i++){ float s = i == 0 ? 150.0 : 260.0; vec3 q = d * s, f = floor(q); float r = h31(f); if(r > (i == 0 ? 0.985 : 0.978)){ vec3 o = vec3(h31(f + 7.0), h31(f + 17.0), h31(f + 27.0)) * 0.6 + 0.2; float e = length(q - f - o); float m = pow(h31(f + 3.0), 5.0); c += mix(vec3(0.75, 0.86, 1.25), vec3(1.25, 0.98, 0.72), h31(f + 41.0)) * (0.10 + 2.2 * m) * smoothstep(0.24, 0.0, e) * (0.8 + 0.2 * sin(t * (1.5 + 3.0 * r) + r * 90.0)); } } return c; }
void sky(){
	if(AT_CUBEMAP_PASS){
		vec4 ca = world_clouds(cloud_tex, EYEDIR, 3.0, g_time.x); vec3 c = world_sky_clear(clear_tex, EYEDIR, 0.0) * (1.0 - ca.a) + ca.rgb * gain_a; if(sky_k > 0.0){ ca = world_clouds(cloud_b, EYEDIR, 3.0, g_time.x); c = mix(c, world_sky_clear(clear_b, EYEDIR, 0.0) * (1.0 - ca.a) + ca.rgb * gain_b, sky_k); } COLOR = min(c, vec3(6.0));
		// light that comes up from the bright sea: turquoise from the water, warm from the glitter on the side of the sun. Only for the light on things, nobody sees it
		float dn = smoothstep(0.0, 0.25, -EYEDIR.y); vec2 q = normalize(EYEDIR.xz + 1e-4); float to_sun = max(dot(q, normalize(g_sun_dir.xz)), 0.0); COLOR += 1.4 * dn * (sea_light + g_sun_color.rgb * sea_glow * pow(to_sun, 6.0) * smoothstep(0.95, 0.35, -EYEDIR.y)); }
	else {
		float a = acos(clamp(dot(EYEDIR, g_sun_dir.xyz), -1.0, 1.0)) * 57.29578;
		vec4 c = world_clouds(cloud_tex, EYEDIR, 0.0, g_time.x); c.rgb *= gain_a; c *= mix(1.0, smoothstep(1.2, 6.5, a), gap_a);   // the sun stays free: its glitter on the sea is always there
		vec3 s = world_sky_clear(clear_tex, EYEDIR, 0.0) * (1.0 - c.a) + c.rgb; float open = 1.0 - c.a;
		if(sky_k > 0.0){ vec4 b = world_clouds(cloud_b, EYEDIR, 0.0, g_time.x); b.rgb *= gain_b; b *= mix(1.0, smoothstep(1.2, 6.5, a), gap_b); s = mix(s, world_sky_clear(clear_b, EYEDIR, 0.0) * (1.0 - b.a) + b.rgb, sky_k); open = mix(open, 1.0 - b.a, sky_k); }
		if(stars > 0.0) s += star_field(EYEDIR, g_time.x) * stars * min(open * 2.0, 1.0) * smoothstep(0.02, 0.30, EYEDIR.y) * smoothstep(3.0, 14.0, a);
		float dl = smoothstep(disc_size, disc_size * 0.5483871, a);
		if(moon > 0.0 && a < disc_size * 1.2){ vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), g_sun_dir.xyz)), u = cross(g_sun_dir.xyz, r); vec2 p = vec2(dot(EYEDIR, r), dot(EYEDIR, u)) * 57.29578 / disc_size; float m = 0.0; m += 0.5 * exp(-dot(p - vec2(-0.30, 0.32), p - vec2(-0.30, 0.32)) * 9.0) + 0.45 * exp(-dot(p - vec2(0.15, 0.42), p - vec2(0.15, 0.42)) * 13.0) + 0.42 * exp(-dot(p - vec2(0.40, 0.05), p - vec2(0.40, 0.05)) * 16.0) + 0.5 * exp(-dot(p - vec2(-0.45, -0.12), p - vec2(-0.45, -0.12)) * 10.0) + 0.2 * exp(-dot(p - vec2(0.05, -0.5), p - vec2(0.05, -0.5)) * 20.0); dl = mix(dl, smoothstep(1.0, 0.94, length(p)) * (1.0 - 0.62 * m), moon); }
		s += g_sun_color.rgb * (disc.x * dl + disc.y * exp(-a * 1.05) + disc.z * exp(-a * 0.24));
		COLOR = s + (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) * 0.004 * s;   // breaks colour bands
	}
}
