shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// HARVESTER: repeating steel, with large stains, water line, light that spills from the lamp rows, and the glow of the tunnel. COLOR: r = place along the ship, g = shade, b = 1 in the tunnel.
#include "res://machines/water_look.gdshaderinc"
uniform sampler2D t_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;   // a = lights
uniform sampler2D t_orm : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 origin = vec3(0.0);            // place of this part in the ship
uniform float sec[8];                       // light of the eight sections
uniform float suck : hint_range(0, 1) = 0.0;
uniform float run = 0.0;                    // time of the moving light
uniform float has_lights = 1.0;
uniform vec3 light_color : source_color = vec3(1.0, 0.42, 0.09);
uniform float light_power = 3.2;
varying vec3 sp; varying vec3 sn;
float hs(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float ns(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(hs(i), hs(i + vec3(1, 0, 0)), f.x), mix(hs(i + vec3(0, 1, 0)), hs(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(hs(i + vec3(0, 0, 1)), hs(i + vec3(1, 0, 1)), f.x), mix(hs(i + vec3(0, 1, 1)), hs(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { sp = VERTEX + origin; sn = NORMAL; }
void fragment() {
	vec4 a = texture(t_albedo, UV); vec3 o = texture(t_orm, UV).rgb; float s = sec[int(clamp(COLOR.r * 8.0, 0.0, 7.0))]; float n1 = ns(sp * 0.09), n2 = ns(sp * vec3(0.55, 0.07, 0.55)), n3 = ns(sp * 0.8);
	vec3 c = a.rgb * (0.70 + 0.65 * n1); float rust = smoothstep(0.60, 0.85, n2 * 0.75 + n1 * 0.35) * (1.0 - a.a); c = mix(c, vec3(0.085, 0.032, 0.013), rust * 0.42); float wl = smoothstep(4.2, 0.6, sp.y + n3 * 1.6 - 0.8); c = mix(c, vec3(0.012, 0.020, 0.014), wl * 0.75);      // weed and wet at the water line
	float ru = smoothstep(7.5, 4.0, sp.y + 2.0 * n2) * (1.0 - wl); c = mix(c, vec3(0.075, 0.030, 0.014), ru * 0.35); ALBEDO = c; ROUGHNESS = clamp(mix(o.g + 0.12 * rust, 0.14, max(wl, 0.55 * smoothstep(0.62, 0.8, n2 * 0.5 + n3 * 0.5))), 0.05, 1.0); METALLIC = o.b * (1.0 - wl); SPECULAR = 0.45; NORMAL_MAP = texture(t_normal, UV).rgb; AO = o.r * COLOR.g; AO_LIGHT_AFFECT = 0.5;
	float pls = 1.0 + suck * 0.7 * sin(sp.z * 0.16 + run * 5.0); vec3 em = light_color * a.a * has_lights * light_power * s;
	float out_ = (1.0 - COLOR.b) * smoothstep(0.3, 0.8, abs(sn.x)); float spill = exp(-abs(sp.y - 15.6) * 0.75) * 0.8 + exp(-abs(sp.y - 19.2) * 0.45) * 0.7 + exp(-abs(sp.y - 4.2) * 0.9) * 0.7; em += light_color * (mix(vec3(dot(c, vec3(0.34))), c, 0.4) * vec3(2.4, 2.9, 3.0) + 0.004) * spill * out_ * s * COLOR.g * step(sp.z, 68.0);       // lamps light the steel beside them
	float d = abs(fract((80.0 - sp.z) / 8.4 + 0.5) - 0.5) * 8.4; em += light_color * COLOR.b * (c * 5.0 + 0.010) * (0.22 + 1.25 * exp(-d * 0.55)) * s * pls * COLOR.g * (1.0 + 0.8 * suck);
	EMISSION = em; FOG = vec4(0.0); if (in_water > 0.0) FOG = vec4(water_color, in_water * (1.0 - exp(-length(VERTEX) * water_view)));
}
