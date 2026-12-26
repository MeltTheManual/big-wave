shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;
// Shore break: rows of small waves that rise, break and run up the sand. UV.x = place along the coast in m / 1000, UV.y = across the wave (0 sea side, 1 land side), UV2.x = row 0..1, UV2.y = 1 flat foam sheet
#include "res://world/sky.gdshaderinc"
#include "res://world/shaders/shore.gdshaderinc"
global uniform vec4 g_time;
global uniform vec4 g_sun_dir;
global uniform vec4 g_sun_color;
uniform sampler2D foam_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D clear_tex : filter_linear_mipmap, repeat_enable;
uniform int only = 0;   // test: 1 = only the wave rows, 2 = only the flat foam sheet, 10..15 = one row
uniform vec3 sky_light = vec3(0.34, 0.46, 0.62);
varying vec3 wpos;
varying vec4 st;      // life, foam, place across, height
varying vec3 nrm;
varying float rowv;
varying vec2 rest;
float prof(float p){ p = clamp(p, 0.0, 1.0); return p < 0.62 ? pow(p / 0.62, 1.7) : pow(max(1.0 - (p - 0.62) / 0.38, 0.0), 0.8); }
// smooth noise 0..1, about 1 wave for each unit. Not from a texture: its small mip levels are straight pieces of 3 m, and the crest got teeth
float soft(float x, float s){ return 0.5 + 0.17 * sin(x * 8.1 + s * 6.1) + 0.12 * sin(x * 14.7 - s * 9.7 + 1.3) + 0.09 * sin(x * 25.3 + s * 14.9 + 4.1) + 0.05 * sin(x * 41.9 - s * 21.0 + 2.2); }
void vertex(){
	float x = UV.x * 1000.0, p = UV.y, t = g_time.x, row = UV2.x; rowv = row; float n1 = soft(x / 900.0, row * 7.0 + t * 0.0021), n2 = soft(x / 210.0, row * 11.0 + 3.0 + t * 0.006); float hd = headland(x), e = 1.5;
	float slope = (shore_z(x + e) - shore_z(x - e)) / (2.0 * e); vec2 nn = normalize(vec2(-slope, 1.0));
	if(UV2.y > 0.5){ float d = mix(-105.0, 9.0, p); rest = vec2(x, d); VERTEX = vec3(x, 0.0, shore_z(x)) + vec3(nn.x, 0.0, nn.y) * d; VERTEX.y = 0.32 + 0.6 * smoothstep(-3.0, 9.0, d); st = vec4(0.0, 1.0, p, 0.0); nrm = vec3(0.0, 1.0, 0.0); }
	else {
		float f = fract(t / 21.0 + row + 0.55 * (n1 - 0.5)); float n3 = soft(x / 71.0, row * 5.0 + 1.7 - t * 0.012); float d = mix(-88.0, 3.0, pow(f, 0.8)) + (n2 - 0.5) * 18.0 + (n3 - 0.5) * 6.0; float set = smoothstep(0.30, 0.62, textureLod(noise_tex, vec2(x / 2600.0 - t * 0.0011, row * 0.37 + 0.2), 0.0).g);
		float piece = soft(x / 134.0, row * 9.0 + 5.0 + t * 0.009), H = mix(1.1, 3.3, set) * clamp(0.35 + 0.9 * n2 + 0.5 * n3, 0.3, 1.6) * smoothstep(0.46, 0.64, piece) * 1.25 * mix(1.0, 1.35, hd), up = smoothstep(0.0, 0.42, f) * (1.0 - smoothstep(0.62, 0.99, f)); float br = smoothstep(0.26, 0.42, f + (n2 - 0.5) * 0.5 + (n3 - 0.5) * 0.25), wd = mix(17.0, 12.0, br);
		float q = (p - 0.62) * wd, rough = textureLod(foam_tex, vec2(x / 34.0, p * 0.35 + row - t * 0.05), 6.4).g - 0.4; float h = prof(p) * H * up * (1.0 + br * 0.8 * rough); rest = vec2(x, d + q); vec3 b = vec3(x, 0.0, shore_z(x)) + vec3(nn.x, 0.0, nn.y) * (d + q + br * rough * 1.2 * p);
		VERTEX = vec3(b.x, -0.35 + h + smoothstep(0.72, 1.0, f) * 0.8, b.z); st = vec4(f, br, p, H * up); float dh = (prof(p + 0.04) - prof(p - 0.04)) * H * up / (0.08 * wd); nrm = normalize(vec3(-nn.x * dh, 1.0, -nn.y * dh));
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// nearer to the camera along the view ray: same place in the picture, but the swell of the ocean never cuts teeth into the foam. Land and rocks are tested in fragment()
	vec3 tc = CAMERA_POSITION_WORLD - wpos; float tl = length(tc); POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wpos + tc / max(tl, 0.01) * clamp(tl * 0.35, 0.0, 12.0), 1.0);
}
void fragment(){
	vec3 v = wpos - CAMERA_POSITION_WORLD; float L = length(v), t = g_time.x; vec3 sc = g_sun_color.rgb * g_sun_color.a; vec3 V = v / L; float al; vec3 c;
	vec4 f1 = texture(foam_tex, vec2(rest.x / 19.0, rest.y / 13.0 - t * 0.045)), f2 = texture(foam_tex, vec2(rest.x / 53.0 + 0.3, rest.y / 38.0 + t * 0.013)); float pt = texture(noise_tex, vec2(rest.x / 330.0, rest.y / 150.0 - t * 0.008)).g;
	if(st.x == 0.0){
		// foam that lies on the water between the waves: lace, thicker toward the sand
		float gap = smoothstep(0.36, 0.62, soft(rest.x / 97.0, 2.0 + t * 0.011) * 0.6 + pt * 0.45), k = smoothstep(0.0, 0.75, st.z) * mix(0.30, 1.0, gap), m = smoothstep(0.66 - 0.40 * k, 0.86 - 0.30 * k, max(f1.r, f2.r * 0.9) * (0.10 + 1.50 * pt)); al = m * mix(0.45, 0.85, k) * mix(0.25, 1.0, gap) * smoothstep(0.0, 0.2, st.z) * smoothstep(1.0, 0.955 + 0.03 * sin(t * 0.5 + rest.x * 0.02), st.z);
		c = vec3(0.76, 0.78, 0.76) * (sc * 0.36 + sky_light * 0.75) * mix(0.50, 1.22, f1.g * 0.45 + texture(foam_tex, rest / vec2(4.3, 3.6) + vec2(0.0, -t * 0.02)).g * 0.55);
	} else {
		float d = 0.5 + 0.5 * f1.g; vec3 N = normalize(nrm + vec3(f1.b - 0.5, 0.0, f1.g - 0.5) * 1.1); float nl = max(dot(N, g_sun_dir.xyz), 0.0), h = clamp(st.w, 0.0, 1.0);
		float ff = texture(foam_tex, vec2(rest.x / 5.3, rest.y / 4.1 - t * 0.09)).g; float big = smoothstep(0.25, 0.75, f2.g); vec3 foam = vec3(0.78, 0.79, 0.78) * (sc * (nl * 0.62 + 0.04) * mix(0.50, 1.1, big) + sky_light * vec3(0.85, 0.92, 1.0) * (0.52 + 0.30 * N.y)) * mix(0.50, 1.12, smoothstep(0.5, 1.0, d) * 0.55 + ff * 0.45);
		float fr = 0.03 + 0.97 * pow(1.0 - clamp(dot(nrm, -V), 0.0, 1.0), 5.0); vec3 rf = sky_soft(clear_tex, sky_uv(normalize(vec3(V.x, abs(V.y) + 0.12, V.z))), 3.0), water = vec3(0.008, 0.070, 0.085) + sc * vec3(0.002, 0.040, 0.038) * smoothstep(0.35, 0.7, st.z) * st.w * 0.5; water = mix(water, rf, min(fr, 0.35) * 0.7);
		float cover = clamp(st.y * 1.6 - 0.45 + (f1.g - 0.5) * 0.9 + smoothstep(0.50, 0.66, st.z) * smoothstep(0.5, 1.4, st.w) * 0.6, 0.0, 1.0); c = mix(water, foam, cover);
		float edge = smoothstep(0.02, 0.30, st.z + (f1.g - 0.5) * 0.25 * st.y); edge *= smoothstep(1.0, 0.86, st.z + (f1.g - 0.5) * 0.16); al = edge * smoothstep(0.05, 0.45, st.w) * mix(smoothstep(0.2, 0.8, st.w), 1.0, cover); al *= mix(1.0, smoothstep(0.35, 0.75, f1.b * 0.6 + f2.r * 0.6), smoothstep(0.66, 0.97, st.x)); al *= mix(0.55, 1.0, cover) * (1.0 - smoothstep(0.93, 1.0, st.x));
	}
	vec4 dp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0); al *= smoothstep(-0.05, 0.5, (VIEW_MATRIX * vec4(wpos, 1.0)).z - dp.z / dp.w);      // behind sand and rocks: gone, with a soft edge
	if((only == 1 && st.x == 0.0) || (only >= 2 && st.x != 0.0 && only < 10) || (only >= 10 && abs(rowv * 6.0 - float(only - 10)) > 0.1)) al = 0.0;
	ALBEDO = world_haze(c, v * 0.85, clear_tex); FOG = vec4(0.0); ALPHA = clamp(al, 0.0, 1.0);
}
