shader_type spatial;
render_mode cull_disabled;
// Board shorts: quick-dry cloth. Sun shines through, wet cloth is darker, smoother and sticks to the leg.
#include "res://surfer/light.gdshaderinc"
uniform sampler2D t_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D t_weave : hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec4 sway = vec4(0.0);
uniform float wet = 0.6;
uniform float detail = 1.0;
varying float uw; varying float inner; varying float film;
void vertex() { float k = COLOR.r * COLOR.r; float ph = TIME * 17.0 + UV.x * 30.0 + UV.y * 9.0; vec3 on = NORMAL * (COLOR.g > 0.5 ? -1.0 : 1.0); vec3 mv = sway.xyz * k * (0.75 + 0.25 * sin(UV.x * 25.0)); mv -= on * min(dot(mv, on), 0.0) * 0.95;      // cloth can leave the leg, it can not go into it
	VERTEX += mv + NORMAL * (COLOR.g > 0.5 ? -1.0 : 1.0) * k * (sway.w * sin(ph) * 0.8 + 0.001); inner = COLOR.g;
	// the outside of the cloth is drawn 7 mm nearer (12 mm at the waistband), at the same place of the picture: skin that lies closer than that can not cut through it
	if (PROJECTION_MATRIX[3][3] < 0.5) { vec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); float l = length(vp.xyz); vp.xyz *= 1.0 - 0.006 * step(COLOR.g, 0.5) / max(l, 0.1); POSITION = PROJECTION_MATRIX * vp; }
}
void fragment() {
	vec4 t = texture(t_albedo, UV); vec3 n = unpack_n(texture(t_normal, UV).xyz); float px = length(fwidth(UV)) * 2048.0; float near = detail * smoothstep(2.5, 0.6, px); vec3 w = texture(t_weave, UV * vec2(42.0, 24.0)).xyz; n = blend_n(n, (w.xy * 2.0 - 1.0) * 0.55 * near);
	NORMAL_MAP = n * 0.5 + 0.5; NORMAL_MAP_DEPTH = 1.15; vec3 c = t.rgb * mix(1.0, 0.62, wet) * (0.92 + 0.16 * mix(0.5, w.z, near)); float in_ = FRONT_FACING ? smoothstep(0.2, 0.9, inner) : 1.0; ALBEDO = mix(c, vec3(0.010, 0.016, 0.026), in_ * 0.92);
	ROUGHNESS = aa_rough(n, mix(0.85, 0.64, wet)); SPECULAR = 0.035 * (1.0 - in_); film = mix(wet, 2.0, in_); AO = mix(1.0, 0.35, in_); EMISSION = ALBEDO * fill_light(NORMAL, INV_VIEW_MATRIX) * AO;
	uw = under_water((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); ALBEDO *= sunk(uw); EMISSION = sunk_glow(EMISSION, uw); SPECULAR *= 1.0 - uw;
}
void light() {
	float ndl = dot(NORMAL, LIGHT); float d = clamp((ndl + 0.15) / 1.3225, 0.0, 1.0); DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI; DIFFUSE_LIGHT += clamp(-ndl, 0.0, 1.0) * 0.16 * LIGHT_COLOR / PI * mix(ATTENUATION, 1.0, 0.3);
	float fuzz = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * 0.035 * (1.0 - min(film, 1.0) * 0.6) * clamp(ndl + 0.3, 0.0, 1.0); SPECULAR_LIGHT += (1.0 - uw) * step(film, 1.5) * (spec_lobe(NORMAL, VIEW, LIGHT, ROUGHNESS, 0.020) * 0.26 + fuzz) * LIGHT_COLOR * ATTENUATION;
}
