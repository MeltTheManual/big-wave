shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// Sun-bleached hair on cards: one white and one coloured shine along the strands, and light that passes through against the sun (Marschner idea, cheap form).
#include "res://surfer/light.gdshaderinc"
uniform sampler2D t_hair : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 sway = vec3(0.0);
uniform vec3 head_c = vec3(0.0);      // middle of the head in model space
uniform mat3 head_b = mat3(1.0);      // model space -> head space
varying float away; varying vec3 hp; varying float rim;
uniform float wet = 0.6;
uniform float detail = 1.0;
varying vec3 flow; varying float shift; varying float gloss; varying float ao_; varying float root_; varying float far_;
void vertex() { float k = COLOR.r * COLOR.r; VERTEX += sway * k * (0.7 + 0.6 * COLOR.b) + vec3(sin(TIME * 9.0 + COLOR.b * 40.0), 0.0, cos(TIME * 7.0 + COLOR.b * 30.0)) * length(sway) * 0.10 * k; 
	// from far away the hair is one soft shape: each card takes the normal of the round head, not its own. Many small different normals look like curls
	away = smoothstep(3.2, 5.5, -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z); NORMAL = normalize(mix(NORMAL, normalize(VERTEX - head_c), 0.12 + 0.45 * away)); VERTEX += normalize(VERTEX - head_c) * away * (0.014 * pow(COLOR.b, 5.0) - 0.004) * smoothstep(0.35, 1.0, COLOR.r);      // some locks stand out: a broken outline, no cap
	hp = head_b * (VERTEX - head_c); rim = 1.0 - abs(dot(normalize(MODEL_NORMAL_MATRIX * (VERTEX - head_c)), normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(head_c, 1.0)).xyz)));
}
void fragment() {
	vec4 t = texture(t_hair, UV); float along = COLOR.r; float lod = max(log2(max(length(fwidth(UV * vec2(2048.0))), 1.0)), 0.0); float a = clamp(t.a * (1.0 + 0.22 * lod), 0.0, 1.0);
	ALPHA = a; ALPHA_SCISSOR_THRESHOLD = 0.38; ALPHA_ANTIALIASING_EDGE = 0.30; ALPHA_TEXTURE_COORDINATE = UV * vec2(2048.0);
	// dark at the root, bleached at the tip; every lock and every hair has its own tone
	float far = away; float hair = (t.r - 0.5) * (1.0 - 0.75 * far);      // far away single hairs are smaller than a pixel: calm tone, soft shine, the same head as near
	float lock = (COLOR.b - 0.5) * (1.0 - 0.85 * far); float az = atan(hp.x, hp.z + 0.02); float streak = 0.45 * sin(az * 13.0 + hp.y * 24.0 + 2.0 * sin(az * 5.0)) + 0.35 * sin(az * 29.0 + 1.7 + hp.y * 41.0) + 0.25 * sin(az * 6.0 + 4.0);
	along = mix(along, clamp(0.34 + (0.075 - hp.y) * 3.4, 0.16, 0.72) + 0.34 * streak, 0.88 * far);      // each pixel shows another card there, so the tone comes from the place on the head: dark crown, light ends, streaks of 2 to 4 cm
	ALPHA *= smoothstep(0.0, 0.06, mix(0.92, 0.80, far) + mix(0.17, 0.42, far) * streak + 0.10 * (t.r - 0.5) - COLOR.r);      // uneven, broken ends: some locks are shorter
	vec3 root = vec3(0.100, 0.060, 0.036), mid = vec3(0.335, 0.218, 0.132), tip = vec3(0.760, 0.590, 0.410);
	float tone = clamp(along * 0.78 + hair * 0.95 + lock * 0.42 + 0.09, 0.0, 1.0); vec3 c = mix(root, mix(mid, tip, smoothstep(0.22, 0.95, tone)), smoothstep(-0.02, 0.42, along + hair * 0.30 + lock * 0.12)); c = mix(c, c * mix(vec3(0.40), vec3(0.70), tone), wet);
	ao_ = mix(mix(0.30, 1.0, COLOR.g) * mix(0.72, 1.0, t.g), 0.74 + 0.16 * streak, far * 0.95); ALBEDO = c * mix(0.60, 1.0, ao_) * mix(mix(0.70, 1.15, smoothstep(0.05, 0.9, t.r)), 0.22 + 0.20 * streak, far); AO = ao_ * mix(0.70, 1.0, along); ROUGHNESS = mix(mix(0.72, 0.60, wet), 0.85, far); far_ = far; SPECULAR = 0.12;
	root_ = along; flow = normalize(BINORMAL + hair * 0.30 * TANGENT); shift = hair * 0.42 + lock * 0.12;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	float u_ = abs(fract(UV.x * 8.0) * 2.0 - 1.0); ALBEDO *= mix(1.0, 0.42, smoothstep(0.45, 1.0, u_) * (1.0 - far));       // each lock is round and has a dark side: gaps between wet strands
	gloss = 0.35 + 1.1 * smoothstep(0.1, 0.9, fract(COLOR.b * 7.7 + t.r * 1.3));
	EMISSION = ALBEDO * fill_light(NORMAL, INV_VIEW_MATRIX) * AO * mix(1.9, 1.0, far);
}
float strand(vec3 t, vec3 h, float e) { float th = dot(t, h); float s = sqrt(max(1.0 - th * th, 0.0)); return pow(s, e) * smoothstep(-1.0, 0.0, th); }
void light() {
	float sh = mix(ATTENUATION, 1.0, 0.45);       // light wanders through blond hair, its shade is never hard
	vec3 T = normalize(flow); vec3 H = normalize(LIGHT + VIEW); float ndl = dot(NORMAL, LIGHT); float tl = sqrt(max(1.0 - pow(dot(T, LIGHT), 2.0), 0.0)); float d = clamp(ndl * 0.55 + 0.35, 0.0, 1.0) * mix(0.55, 1.0, tl); DIFFUSE_LIGHT += d * 0.85 * sh * LIGHT_COLOR / PI;
	// white shine near the root side, coloured shine a little farther out: thin bands that follow the strands
	float vis = clamp(ndl * 0.8 + 0.35, 0.0, 1.0) * ATTENUATION * mix(0.35, 1.0, ao_); float e = mix(mix(0.8, 1.7, wet), 0.45, far_); float s1 = strand(normalize(T + NORMAL * (0.09 + shift)), H, 110.0 * e), s2 = strand(normalize(T + NORMAL * (-0.14 + shift)), H, 24.0 * e); SPECULAR_LIGHT += (vec3(0.050) * gloss * s1 * smoothstep(0.05, 0.35, root_) * mix(0.7, 1.5, wet) + pow(ALBEDO, vec3(0.75)) * 0.17 * s2) * vis * LIGHT_COLOR;
	// against the sun: light goes through the loose outer hair, most at the edge of the head
	float thinner = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.5) * ao_; thinner = mix(thinner, rim * rim * rim * 0.8, far_); float back = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 4.0); SPECULAR_LIGHT += pow(ALBEDO, vec3(0.62)) * vec3(1.0, 0.86, 0.66) * back * mix(mix(0.12, 0.03, far_), 1.25, thinner) * mix(0.25, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
