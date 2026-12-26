shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Machines of NAUTRA: composite, metal, lights, sea water on the skin, damage.
#include "res://machines/water_look.gdshaderinc"
uniform sampler2D t_albedo : source_color, filter_linear_mipmap_anisotropic;    // a = lights
uniform sampler2D t_orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D t_drops : hint_default_white, filter_linear_mipmap_anisotropic; // drops: normal in RG, water in B
uniform vec4 light_color : source_color = vec4(1.0, 0.36, 0.05, 1.0);
uniform float light = 0.4;             // strength of the lights
uniform float broken : hint_range(0, 1) = 0.0;
uniform float wet : hint_range(0, 1) = 0.8;
uniform float drop_scale = 9.0;        // drops pictures per metre
uniform float soot_scale = 9.0;       // size of the damage pattern
uniform float heat : hint_range(0, 1) = 0.0;   // glowing hot metal (engine of the Hound)
uniform bool lens = false;
uniform float warning : hint_range(0, 1) = 0.0;
varying vec3 lp; varying vec3 ln;
float hs(vec3 p) { return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.5); }
float ns(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(hs(i), hs(i + vec3(1, 0, 0)), f.x), mix(hs(i + vec3(0, 1, 0)), hs(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(hs(i + vec3(0, 0, 1)), hs(i + vec3(1, 0, 1)), f.x), mix(hs(i + vec3(0, 1, 1)), hs(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec4 a = texture(t_albedo, UV); vec3 o = texture(t_orm, UV).rgb; vec3 n = texture(t_normal, UV).rgb; float dist = length(VERTEX);
	ALBEDO = a.rgb; AO = o.r; AO_LIGHT_AFFECT = 0.3; ROUGHNESS = o.g; METALLIC = o.b; SPECULAR = 0.42; EMISSION = light_color.rgb * a.a * light; vec2 nx = n.rg * 2.0 - 1.0;
	float w = wet * smoothstep(200.0 / drop_scale, 40.0 / drop_scale, dist); vec3 aw = abs(ln); vec2 q = aw.y > 0.6 ? lp.xz : (aw.x > 0.6 ? lp.zy : lp.xy); vec3 dr = texture(t_drops, q * drop_scale).rgb;
	nx += (dr.rg * 2.0 - 1.0) * w * 0.34 * (1.0 - a.a); ROUGHNESS = mix(ROUGHNESS * mix(1.0, 0.62, wet), 0.06, dr.b * w); ALBEDO *= mix(1.0, 0.82, wet * (1.0 - METALLIC));
	NORMAL_MAP = vec3(nx * 0.5 + 0.5, 1.0);
	if (lens) {                         // the eye: rings of glass, a burning slit
		vec3 p = normalize(lp); vec2 c = p.xy; float d = length(c), hot = mix(0.55, 1.0, warning); float iris = smoothstep(mix(0.30, 0.52, warning), 0.05, length(c * vec2(mix(1.0, 0.8, warning), mix(2.6, 1.1, warning)))); vec3 col = light_color.rgb * (0.03 + 0.12 * smoothstep(0.02, 0.0, abs(d - 0.62)) + 0.10 * smoothstep(0.015, 0.0, abs(d - 0.78)));
		ALBEDO = vec3(0.012); ROUGHNESS = 0.05; METALLIC = 0.0; CLEARCOAT = 1.0; CLEARCOAT_ROUGHNESS = 0.02; EMISSION = (col * 1.5 + mix(light_color.rgb, vec3(1.0, 0.86, 0.6), iris * iris) * iris * (1.6 + 9.0 * warning)) * max(light, 0.0) * hot; NORMAL_MAP = vec3(0.5, 0.5, 1.0); AO = 1.0;
	}
	if (broken > 0.0) {                  // soot, torn paint, glowing cracks that die away
		float s = ns(lp * soot_scale * 2.6) * 0.50 + ns(lp * soot_scale * 8.0) * 0.30 + ns(lp * soot_scale * 23.0) * 0.20, b = min(broken * 2.0, 1.0); float so = smoothstep(0.95 - 0.75 * b, 1.05 - 0.55 * b, s + 0.10); ALBEDO = mix(ALBEDO, vec3(0.010, 0.009, 0.008), so * 0.93); ROUGHNESS = mix(ROUGHNESS, 0.92, so); float cr = smoothstep(0.016, 0.0, abs(s - (0.88 - 0.58 * b))) * smoothstep(0.35, 0.65, ns(lp * soot_scale * 4.0 + 7.0)); EMISSION = EMISSION * (1.0 - so) + vec3(1.0, 0.25, 0.03) * cr * 3.0 * b * (1.0 - smoothstep(0.55, 1.0, broken));
	}
	if (heat > 0.0) { float hn = ns(lp * 3.1) * 0.6 + ns(lp * 9.0) * 0.4; EMISSION += vec3(1.0, 0.20, 0.02) * heat * METALLIC * smoothstep(0.30, 0.85, hn + 0.25 * o.r) * 0.62; }
	FOG = vec4(0.0); if (in_water > 0.0) FOG = vec4(water_color, in_water * (1.0 - exp(-dist * water_view)));
}
