shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords, alpha_to_coverage;
// Trees and palms as pictures that turn to the camera. Light is made from the baked normals, so sun side, shade and glowing leaves are right.
#include "res://world/sky.gdshaderinc"
global uniform vec4 g_time;
global uniform vec4 g_sun_dir;
global uniform vec4 g_sun_color;
uniform sampler2D color_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D clear_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 sky_light = vec3(0.34, 0.46, 0.62);
uniform float fill[16];   // height of each plant in its cell
varying vec3 rt;
varying float hue;
varying vec3 fw;
varying vec4 cu;
varying float shade;
void vertex(){
	cu = INSTANCE_CUSTOM; vec3 c = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[1].xyz); vec3 v = CAMERA_POSITION_WORLD - c; fw = normalize(vec3(v.x, 0.0, v.z)); rt = vec3(fw.z, 0.0, -fw.x);
	vec2 l = c.xz - NODE_POSITION_WORLD.xz; float k = floor(cu.x + 0.5), cut = min(fill[int(k)] + 0.02, 1.0); vec2 p = vec2(UV.x, 1.0 - (1.0 - UV.y) * cut); float up = 1.0 - p.y,      // the card ends at the top of the plant: no empty air to draw
	 x = UV.x - 0.5; float t = g_time.x, ph = l.x * 0.031 + l.y * 0.05; bool palm = cu.x < 4.5;
	float gust = 0.6 + 0.4 * sin(t * 0.31 + l.x * 0.006), w = (sin(t * 0.9 + ph) + 0.5 * sin(t * 2.3 + ph * 2.7)) * gust * (palm ? 0.011 : 0.004) * up * up + (palm ? 0.004 : 0.0015) * sin(t * 3.7 + ph * 5.0 + x * 9.0) * up;
	float wide = palm ? 1.0 : mix(0.72, 1.30, fract(cu.w * 5.77)); VERTEX = c + (rt * (x * wide + w) + vec3(0.0, up, 0.0)) * s;
	if(cu.w > 0.5) p.x = 1.0 - p.x; UV = (vec2(mod(k, 4.0), floor(k / 4.0)) + mix(vec2(0.004), vec2(0.996), p)) * 0.25; UV2 = vec2(x, up / fill[int(k)]); hue = 0.5 + 0.5 * sin(l.x / 47.0 + 2.1 * sin(l.y / 39.0)) * sin(l.y / 58.0 + 1.9 * sin(l.x / 66.0));
	float cs = textureLod(noise_tex, l / vec2(3900.0, 3100.0) + vec2(t * 0.0016, 0.13), 0.0).g; shade = cu.y * mix(0.4, 1.0, smoothstep(0.36, 0.52, cs));
}
void fragment(){
	vec4 a = texture(color_tex, UV); a.rgb *= a.rgb; vec3 n = texture(normal_tex, UV).rgb; vec2 q = n.xy * 2.0 - 1.0; if(cu.w > 0.5) q.x = -q.x; vec3 N = normalize(rt * q.x + vec3(0.0, q.y, 0.0) + fw * sqrt(max(1.0 - dot(q, q), 0.04)));
	// a crown is a ball: the normals of the leaves lean to the normal of the crown
	N = normalize(N + (rt * UV2.x * 2.2 + vec3(0.0, UV2.y * 1.3 - 0.45, 0.0) + fw * 0.5) * 0.45);
	// colour: dark, a little blue and never bright; families of trees have their own tone, few plants are light or brown
	float r = fract(cu.w * 7.3), r2 = fract(cu.w * 23.7), palm = step(cu.x, 4.5), tone = clamp(hue * 0.65 + r * 0.35, 0.0, 1.0); vec3 tint = mix(vec3(0.95, 1.10, 1.05), vec3(1.55, 1.42, 1.05), tone) * mix(0.70, 1.30, r2 * r2) * (1.0 + 0.55 * step(0.94, r)); tint = mix(tint, vec3(1.45, 1.02, 0.70), 0.75 * step(0.965, r2));
	vec3 al = a.rgb * mix(tint, vec3(0.29, 0.33, 0.38) + 0.17 * r, palm); al = mix(vec3(dot(al, vec3(0.25, 0.65, 0.10))), al, 0.80);
	// the sky side of a crown has the light, the lower half stands in the shade of the forest
	float h = clamp(UV2.y, 0.0, 1.0), top = mix(smoothstep(0.0, 1.0, h), smoothstep(0.35, 0.8, h), palm), up_ = clamp(N.y * 0.75 + 0.45, 0.0, 1.0), d = dot(N, g_sun_dir.xyz), low = mix(0.42, 0.95, top) * mix(0.66, 1.0, up_); vec3 v = -(INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz; float back = pow(max(dot(v, g_sun_dir.xyz), 0.0), 3.0);
	vec3 sc = g_sun_color.rgb * g_sun_color.a * land_sun * shade; vec3 c = al * (sc * (max(d, 0.0) * 0.80 + 0.12 * max(d + 0.4, 0.0) + (1.0 - n.b) * back * vec3(1.6, 1.9, 0.6) + max(-d, 0.0) * vec3(0.16, 0.20, 0.08)) * low + sky_light * vec3(1.32, 1.34, 1.16) * cu.z * (0.55 + 0.45 * N.y) * mix(0.74, 1.0, top));
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD; ALBEDO = world_haze(c, w * 1.05, clear_tex); FOG = vec4(0.0);
	float lod = textureQueryLod(color_tex, UV).x; ALPHA = clamp(a.a * (1.0 + max(lod, 0.0) * 0.30), 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.35; ALPHA_ANTIALIASING_EDGE = 0.25; ALPHA_TEXTURE_COORDINATE = UV * 2048.0;
}
