shader_type spatial;
render_mode cull_disabled;
// Board: print under glass resin (clearcoat), wax, foam pad, water drops. flex bends the long axis.
#include "res://surfer/light.gdshaderinc"
uniform sampler2D t_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D t_orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D t_drops : hint_default_white, filter_linear_mipmap_anisotropic;
uniform float flex = 0.0;
uniform float wet = 0.7;
uniform float detail = 1.0;
void vertex() { VERTEX.y += flex * VERTEX.z * VERTEX.z; }
void fragment() {
	vec3 orm = texture(t_orm, UV).rgb; vec3 n = unpack_n(texture(t_normal, UV).xyz); float px = length(fwidth(UV) * vec2(2048.0, 4096.0)); vec4 dr = texture(t_drops, UV * vec2(7.5, 15.0)); float dm = detail * dr.a * smoothstep(0.35, 0.8, wet) * smoothstep(7.0, 2.0, px) * step(orm.g, 0.6); vec2 dn = (dr.xy * 2.0 - 1.0) * dm;
	NORMAL_MAP = blend_n(n, dn) * 0.5 + 0.5; vec3 c = texture(t_albedo, UV).rgb; float g = dot(c, vec3(0.3, 0.6, 0.1)); c = max(mix(vec3(g), c, 1.25), 0.0); c *= mix(0.72, 0.86, g); ALBEDO = c * mix(1.0, 0.94, dm); ROUGHNESS = aa_rough(n, mix(max(orm.g, 0.10), 0.08, dm * 0.8)); SPECULAR = 0.5; AO = orm.r; EMISSION = ALBEDO * fill_light(NORMAL, INV_VIEW_MATRIX) * 0.8; float gloss = 1.0 - smoothstep(0.15, 0.5, orm.g); CLEARCOAT = gloss * 0.9 + 0.4 * dm; CLEARCOAT_ROUGHNESS = aa_rough(NORMAL, 0.05);
	float uw = under_water((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); ALBEDO *= sunk(uw * 0.8); EMISSION = sunk_glow(EMISSION, uw * 0.8); SPECULAR *= 1.0 - uw; CLEARCOAT *= 1.0 - uw; ROUGHNESS = mix(ROUGHNESS, 0.9, uw);
}
