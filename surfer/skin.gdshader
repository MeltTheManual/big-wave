shader_type spatial;
render_mode cull_back;
// Skin: light goes in and comes out red at the shadow edge (per channel wrap that depends on the curvature), it shines through thin parts, two shine lobes (skin and oil) and a film of water with drops.
#include "res://surfer/light.gdshaderinc"
uniform sampler2D t_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D t_orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D t_pores : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D t_drops : hint_default_white, filter_linear_mipmap_anisotropic;
uniform float wet : hint_range(0, 1) = 0.6;
uniform float detail = 1.0;
uniform vec3 tan_tint = vec3(0.80, 0.785, 0.785);   // deeper, warmer than the picture: bright sun washes skin out
varying float uw; varying float thin; varying float film; varying float curv; varying vec3 gn;
uniform vec4 glove_a = vec4(0.0);      // elbow, w = how far the skin under the glove goes in (0 = no glove)
uniform vec3 glove_b = vec3(0.0, 1.0, 0.0);      // wrist
void vertex() {
	float m = (1.0 - COLOR.a) * glove_a.w;
	if (m > 0.0) { vec3 d = glove_b - glove_a.xyz; vec3 c = glove_a.xyz + d * (dot(VERTEX - glove_a.xyz, d) / max(dot(d, d), 1e-5)); VERTEX = mix(VERTEX, c, m); }
}
void fragment() {
	vec2 uv = UV; vec3 alb = texture(t_albedo, uv).rgb; vec3 orm = texture(t_orm, uv).rgb; vec3 n = unpack_n(texture(t_normal, uv).xyz);
	float px = length(fwidth(uv)) * 4096.0; float near = detail * smoothstep(3.0, 0.8, px);
	vec3 pore = vec3(0.5); vec4 drop = vec4(0.5, 0.5, 0.0, 0.0);
	if (near > 0.0) { pore = texture(t_pores, uv * 66.0).xyz; n = blend_n(n, (pore.xy * 2.0 - 1.0) * 0.24 * near); }
	if (detail > 0.0) { drop = texture(t_drops, uv * 9.0); }
	float dm = drop.a * smoothstep(0.45, 0.9, wet) * smoothstep(7.0, 2.0, px); vec3 nd = blend_n(n, (drop.xy * 2.0 - 1.0) * 1.1 * dm);
	gn = NORMAL; vec3 g = normalize(NORMAL); curv = clamp(length(fwidth(g)) / max(length(fwidth(VERTEX)), 1e-5) * 0.018, 0.0, 1.0);
	NORMAL_MAP = nd * 0.5 + 0.5; NORMAL_MAP_DEPTH = 1.2;
	thin = COLOR.r; film = wet * (0.55 + 0.45 * dm) * mix(1.0, 0.22, COLOR.b);
	alb *= mix(1.0, 0.86, wet); alb = mix(alb, alb * alb * 1.25, 0.18 * wet);
	alb = mix(vec3(dot(alb, vec3(0.30, 0.59, 0.11))), alb, 0.80); ALBEDO = alb * tan_tint; float r = orm.g * mix(1.0, 1.16, COLOR.b) + (0.5 - pore.z) * 0.10 * near; ROUGHNESS = clamp(aa_rough(nd, mix(r, r * 0.80, wet)), 0.16, 1.0);
	SPECULAR = 0.42 * mix(0.75, 1.0, orm.b); float occ = mix(0.60, 1.0, orm.r) * mix(0.62, 1.0, COLOR.g); AO = occ; EMISSION = ALBEDO * fill_light(NORMAL, INV_VIEW_MATRIX) * occ; AO_LIGHT_AFFECT = 0.0; CLEARCOAT = 0.45 * film; CLEARCOAT_ROUGHNESS = mix(0.32, 0.12, dm);
	uw = under_water((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); ALBEDO *= sunk(uw); EMISSION = sunk_glow(EMISSION, uw); film *= 1.0 - uw; thin *= 1.0 - uw; CLEARCOAT *= 1.0 - uw; SPECULAR *= 1.0 - uw; ROUGHNESS = mix(ROUGHNESS, 1.0, uw);
}
void light() {
	vec3 L = LIGHT; vec3 N = NORMAL; float ndl = dot(N, L); float g = dot(normalize(gn), L); vec3 w = mix(vec3(0.16, 0.075, 0.05), vec3(0.32, 0.17, 0.12), curv); vec3 nl = mix(vec3(ndl), vec3(g), vec3(0.45, 0.24, 0.15));      // red light spreads farther: it sees a smoother surface
	vec3 d = clamp((nl + w) / ((1.0 + w) * (1.0 + w)), 0.0, 1.0); d *= d * (3.0 - 2.0 * d) * 0.25 + 0.75; float sh = ATTENUATION; vec3 shc = vec3(sh) + vec3(0.05, 0.015, 0.0) * sh * (1.0 - sh) * 2.0;
	DIFFUSE_LIGHT += d * shc * LIGHT_COLOR / PI;
	float back = pow(clamp(dot(VIEW, -normalize(L + N * 0.35)), 0.0, 1.0), 3.0) * 0.9 + 0.35 * clamp(-g, 0.0, 1.0); DIFFUSE_LIGHT += thin * thin * back * vec3(1.0, 0.26, 0.10) * 2.0 * LIGHT_COLOR / PI * mix(sh, 1.0, 0.55 * thin);
	float s = 0.78 * spec_lobe(N, VIEW, L, ROUGHNESS, 0.030) + 0.32 * spec_lobe(N, VIEW, L, ROUGHNESS * 0.62, 0.030) + film * 0.62 * spec_lobe(N, VIEW, L, max(ROUGHNESS * 0.50, 0.20), 0.022); s = s / (1.0 + 0.30 * s); SPECULAR_LIGHT += s * (1.0 - uw) * LIGHT_COLOR * sh * SPECULAR_AMOUNT * 1.15;
}
