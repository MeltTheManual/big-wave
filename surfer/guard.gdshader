shader_type spatial;
render_mode cull_back;
// Black wetsuit, hard rubber, helmet and orange visor of the guard. COLOR.r = part, COLOR.g = shade in folds, COLOR.b = orange mark
#include "res://surfer/light.gdshaderinc"
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D t_weave : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D t_drops : hint_default_white, filter_linear_mipmap_anisotropic;
uniform float wet : hint_range(0, 1) = 0.7;
uniform float detail = 1.0;
uniform float alert = 0.3;            // light in the visor: 0 dark .. 1 he attacks
void fragment() {
	float suit = 1.0 - smoothstep(0.12, 0.20, COLOR.r); float shell = smoothstep(0.46, 0.54, COLOR.r); float visor = smoothstep(0.80, 0.86, COLOR.r); float mark = smoothstep(0.45, 0.55, COLOR.b);
	float px = length(fwidth(UV)) * 4096.0; float near = detail * smoothstep(3.5, 1.0, px); vec3 w = texture(t_weave, UV * 60.0).xyz; vec4 drop = texture(t_drops, UV * 9.0); float dm = drop.a * smoothstep(0.4, 0.9, wet) * smoothstep(7.0, 2.0, px) * (1.0 - shell);
	vec3 n = mix(vec3(0.0, 0.0, 1.0), unpack_n(texture(t_normal, UV).xyz), 0.10 * suit); n = blend_n(n, ((w.xy * 2.0 - 1.0) * 0.18 * near * (1.0 - shell) + (drop.xy * 2.0 - 1.0) * dm)); NORMAL_MAP = n * 0.5 + 0.5; NORMAL_MAP_DEPTH = 1.0;
	vec3 a = mix(vec3(0.017, 0.019, 0.022), vec3(0.052, 0.056, 0.062), 1.0 - suit); a = mix(a, vec3(0.024, 0.026, 0.029), shell); a = mix(a, vec3(0.74, 0.17, 0.02), mark * (1.0 - visor)); a = mix(a, vec3(0.85, 0.24, 0.03), visor); ALBEDO = a; METALLIC = 0.75 * visor;
	float r = mix(mix(0.62, 0.44, wet), 0.68, 1.0 - suit); r = mix(r, 0.30, shell); r = mix(r, 0.12, visor); ROUGHNESS = clamp(aa_rough(n, r - 0.12 * dm), 0.08, 1.0); CLEARCOAT = 0.5 * shell; CLEARCOAT_ROUGHNESS = 0.08;
	float occ = COLOR.g; AO = occ; AO_LIGHT_AFFECT = 0.0; EMISSION = ALBEDO * fill_light(NORMAL, INV_VIEW_MATRIX) * occ * (1.0 - 0.6 * visor); float edge = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.0); EMISSION += vec3(1.0, 0.30, 0.03) * visor * alert * (0.5 + 1.4 * edge) + vec3(1.0, 0.25, 0.02) * mark * (1.0 - visor) * 0.10;
	float uw = under_water((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); ALBEDO *= sunk(uw); EMISSION = sunk_glow(EMISSION, uw); CLEARCOAT *= 1.0 - uw; SPECULAR = 0.5 * (1.0 - uw); ROUGHNESS = mix(ROUGHNESS, 1.0, uw);
}
