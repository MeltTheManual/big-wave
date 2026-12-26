shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://machines/giant_move.gdshaderinc"
#include "res://machines/water_look.gdshaderinc"
uniform sampler2D t_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D t_mask : hint_default_white, filter_linear_mipmap_anisotropic;    // hollows, roughness, lines of light
uniform sampler2D t_detail : hint_default_white, filter_linear_mipmap_anisotropic;  // fine skin: normal in RG, hollows in B
uniform float glow : hint_range(0, 1) = 0.0;
uniform vec3 glow_color : source_color = vec3(0.10, 0.95, 0.78);
uniform vec3 glow_far : source_color = vec3(0.10, 0.55, 1.0);
uniform float glow_power = 3.8;
uniform vec4 pulse = vec4(0.0, 0.0, 0.0, 0.0);    // way of two called waves of light 0..1.4 and their strength
uniform float wet : hint_range(0, 1) = 1.0;
uniform float flow = 0.0;                          // time of the light, comes from giant.gd
varying vec3 rest;
varying vec3 wpos;
void vertex() { float bs = dot(cross(NORMAL, TANGENT), BINORMAL) < 0.0 ? -1.0 : 1.0; rest = VERTEX; vec3 n = NORMAL, t = TANGENT, v = VERTEX; giant_move(v, n, t, UV2); VERTEX = v; NORMAL = normalize(n); TANGENT = normalize(t); BINORMAL = bs * cross(NORMAL, TANGENT); wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float dist = length(VERTEX); vec3 m = texture(t_mask, UV).rgb; vec3 alb = texture(t_albedo, UV).rgb; vec2 nx = texture(t_normal, UV).rg * 2.0 - 1.0;
	float near1 = smoothstep(70.0, 18.0, dist), near2 = smoothstep(16.0, 5.0, dist); vec3 d1 = texture(t_detail, UV * 33.0).rgb, d2 = texture(t_detail, UV.yx * 121.0 + 0.37).rgb;
	nx += (d1.rg * 2.0 - 1.0) * 0.30 * near1 + (d2.rg * 2.0 - 1.0) * 0.20 * near2; float cav = mix(1.0, 0.74 + 0.36 * d1.b, near1) * mix(1.0, 0.75 + 0.33 * d2.b, near2);
	NORMAL_MAP = vec3(nx * 0.5 + 0.5, 1.0); alb *= cav; float ro = clamp(m.g + (0.5 - d1.b) * 0.12 * near1, 0.05, 1.0); ALBEDO = alb * mix(1.0, 0.80, wet); ROUGHNESS = mix(ro + 0.22, ro * 0.72, wet); SPECULAR = mix(0.42, 0.13, in_water);       // skin in water hardly mirrors
	 AO = m.r; AO_LIGHT_AFFECT = 0.35;
	// lines of light: they breathe all the time, waves run from the heart to the wing tips
	float way = length(rest.xz - vec2(0.0, 2.0)) / 30.0, a = fract(way * 0.85 - flow * 0.16), run = exp(-a * 5.0) + 0.0; run += 0.55 * exp(-fract(way * 1.7 - flow * 0.23 + 0.4) * 7.0);
	float call = pulse.y * exp(-pow((way - pulse.x) * 7.0, 2.0)) + pulse.w * exp(-pow((way - pulse.z) * 7.0, 2.0)); float core = m.b * m.b, al = 0.35 + 1.1 * smoothstep(0.25, 0.75, 0.5 + 0.25 * (sin(rest.x * 0.9 + rest.z * 0.5 + flow * 0.5) + sin(rest.z * 1.3 - rest.x * 0.35 - flow * 0.37))), l = (0.13 + 1.0 * run) * al * glow + call * 1.6; vec3 gc = mix(glow_color, glow_far, smoothstep(0.35, 1.0, way));
	EMISSION = (gc * core * 1.15 + mix(gc, vec3(1.0), 0.35) * pow(m.b, 6.0) * 0.8 + gc * m.b * 0.24) * l * glow_power;
	FOG = vec4(0.0);
	if (in_water > 0.0) { vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); EMISSION += alb * vec3(0.55, 1.0, 0.92) * caustic_net(wpos.xz * 0.55 + wpos.y * 0.12, TIME * 1.1) * max(wn.y, 0.0) * caustics * 0.75 * in_water * m.r; FOG = vec4(water_color, in_water * (1.0 - exp(-dist * water_view))); }
}
