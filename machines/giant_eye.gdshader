shader_type spatial;
render_mode cull_back;
#include "res://machines/water_look.gdshaderinc"
uniform sampler2D t_iris : source_color, repeat_disable, filter_linear_mipmap_anisotropic;   // rgb colour, a = height of the fibres
uniform vec3 gaze = vec3(0.0, 0.0, 1.0);     // direction in the space of the eye (z = straight out)
uniform float pupil : hint_range(0, 1) = 0.5;
uniform float glow : hint_range(0, 1) = 0.0;
uniform vec3 glow_color : source_color = vec3(0.10, 0.95, 0.78);
uniform float eye_open = 1.0;
const float R = 0.66; const float IRIS = 0.415; const float IRIS_Z = 0.50;     // radius of the ball, of the iris, place of the iris disc
varying vec3 lp;
varying vec3 lv;
void vertex() { lp = VERTEX; lv = VERTEX - (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; }
void fragment() {
	vec3 p = lp, n = normalize(lp), v = normalize(lv); vec3 gx = normalize(cross(vec3(0, 1, 0), gaze)), gy = cross(gaze, gx); vec3 r = refract(v, n, 1.0 / 1.36);
	float t = (IRIS_Z - dot(p, gaze)) / min(dot(r, gaze), -0.05); vec3 q = p + r * max(t, 0.0); vec2 c = vec2(dot(q, gx), dot(q, gy)) / IRIS; float h0 = texture(t_iris, c * 0.5 * vec2(1.0, -1.0) + 0.5).a; q += r * (0.5 - h0) * 0.035; c = vec2(dot(q, gx), dot(q, gy)) / IRIS;
	float d = length(c), surf = length(vec2(dot(p, gx), dot(p, gy))) / IRIS; vec4 ir = texture(t_iris, c * 0.5 * vec2(1.0, -1.0) + 0.5);
	// pupil: a wide soft oval, its upper edge hangs down like a curtain, as rays have it
	float ps = mix(0.80, 1.45, pupil); vec2 pc = (c - vec2(0.0, -0.02)) / ps; float ang = atan(pc.y, pc.x); float cur = 0.10 * exp(-pc.x * pc.x * 9.0) + 0.018 * sin(pc.x * 46.0) * smoothstep(0.0, 0.15, pc.y); float pd = length(vec2(pc.x / 0.50, (pc.y + max(pc.y, 0.0) * cur * 6.0) / 0.335)); float aa = fwidth(pd) + 0.03; float pu = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, pd);
	vec3 col = pow(ir.rgb, vec3(1.25)) * vec3(0.62, 0.56, 0.50); col *= mix(0.55, 1.0, smoothstep(-0.75, 0.35, -c.y)); col *= mix(0.30, 1.0, smoothstep(1.0, 1.35, pd)); col *= 1.0 - 0.75 * smoothstep(0.80, 1.0, d);     // dark rims
	vec3 back = vec3(0.001, 0.003, 0.004) + vec3(0.001, 0.007, 0.008) * smoothstep(1.0, 0.0, pd) * (0.35 + 0.65 * pow(max(dot(-v, gaze), 0.0), 3.0)); col = mix(col, back, pu);
	vec3 white = mix(vec3(0.018, 0.018, 0.018), vec3(0.055, 0.044, 0.036), ir.a * 0.5) * (1.0 - 0.45 * smoothstep(0.95, 1.25, surf)); float lim = smoothstep(0.93, 1.05, max(d, surf * 0.97)); col = mix(col, white, lim);
	float shade = smoothstep(-0.34, 0.10, -p.y + mix(-0.05, 0.34, eye_open)); col *= mix(0.30, 1.0, shade);       // shadow of the upper lid
	float caust = (1.0 - lim) * (1.0 - pu) * pow(max(1.0 - length(c - vec2(-0.25, -0.55)), 0.0), 1.5);              // light that the clear front collects in the lower iris
	ALBEDO = col; EMISSION = ir.rgb * caust * 0.38 + glow_color * glow * ((1.0 - lim) * (0.25 * ir.a * smoothstep(1.7, 1.0, pd) * (1.0 - pu)) + 0.004 * pu * smoothstep(1.0, 0.3, pd));
	float shut = smoothstep(0.02, 0.30, eye_open); ALBEDO *= shut; EMISSION *= shut;      // no light between closed lids
	NORMAL = normalize(NORMAL); ROUGHNESS = 0.035; SPECULAR = mix(0.55, 0.10, in_water); CLEARCOAT = mix(0.6, 0.12, in_water); CLEARCOAT_ROUGHNESS = 0.02;
	FOG = vec4(0.0);
	if (in_water > 0.0) { FOG = vec4(water_color, in_water * (1.0 - exp(-length(VERTEX) * water_view * mix(0.45, 0.10, pu * (1.0 - lim)))))     /* less haze: the look must stay deep */; vec3 rw = (INV_VIEW_MATRIX * vec4(reflect(normalize(VERTEX), NORMAL), 0.0)).xyz; EMISSION += vec3(0.55, 1.0, 0.95) * smoothstep(0.80, 0.97, rw.y) * 0.40 * in_water * (0.4 + 0.6 * shade) * shut * (1.0 - 0.6 * pu); }
}
