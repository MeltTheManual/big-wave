shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Glowing cone of a search light: one open cone, no volume. UV.y = 0 at the lamp, 1 at the end.
uniform vec3 color : source_color = vec3(1.0, 0.62, 0.28); uniform float power = 1.0; uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec3 wp;
float hs(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float ns(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(hs(i), hs(i + vec3(1, 0, 0)), f.x), mix(hs(i + vec3(0, 1, 0)), hs(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(hs(i + vec3(0, 0, 1)), hs(i + vec3(1, 0, 1)), f.x), mix(hs(i + vec3(0, 1, 1)), hs(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float side = abs(dot(normalize(NORMAL), normalize(VIEW))), t = clamp(UV.y * 2.0, 0.0, 1.0);       // side of a CylinderMesh uses v 0..0.5
	 float a = pow(side, 2.2) * pow(1.0 - t, 2.2) * smoothstep(0.0, 0.006, t); a *= 0.62 + 0.75 * ns(wp * 0.55 + vec3(TIME * 0.5, 0.0, TIME * 0.8));     // spray in the air
	float d = texture(depth_tex, SCREEN_UV).r; vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0); a *= smoothstep(0.0, 1.6, -q.z / q.w + VERTEX.z) * smoothstep(0.3, 2.5, -VERTEX.z);      // soft where it meets water or things
	ALBEDO = color * power; ALPHA = clamp(a, 0.0, 1.0);
}
