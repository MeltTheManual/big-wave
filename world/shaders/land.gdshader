shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Sun, shadow, sky light and plants are baked (src/land_bake.py); here: colour x light, moving cloud shadows, mist, air, falling water.
#include "res://world/sky.gdshaderinc"
#include "res://world/shaders/shore.gdshaderinc"
global uniform vec4 g_time;
global uniform vec4 g_sun_color;
global uniform vec4 g_sun_dir;
uniform sampler2D albedo_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D light_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D clear_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 shade_tint = vec3(1.42, 1.38, 1.02);
uniform vec3 sky_light = vec3(0.34, 0.46, 0.62);
uniform float mist = 1.0;
varying vec3 loc;
varying vec3 wpos;
void vertex(){ loc = VERTEX; wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec4 a = texture(albedo_tex, UV); vec4 l4 = texture(light_tex, UV); vec3 l = l4.rgb * l4.rgb; float sand = l4.a; vec4 s4 = textureLod(light_tex, UV, textureQueryLod(light_tex, UV).x + 3.0); float soft_ = s4.g; l.g *= clamp(1.0 + 1.1 * (l.g / max(soft_ * soft_, 0.02) - 1.0), 0.45, 1.7);      // more relief where only the sky gives light
	 l.r *= 1.25; a.rgb *= a.rgb;
	if(loc.x > 1300.0) a.rgb = mix(a.rgb, vec3(0.105, 0.080, 0.056) * (0.7 + 0.6 * texture(noise_tex, loc.xz / 40.0).g), smoothstep(5.0, 8.5, loc.y) * smoothstep(0.02, 0.10, dot(a.rgb, vec3(0.33))) * smoothstep(1300.0, 1500.0, loc.x) * smoothstep(0.02, 0.3, max(sand, 1.0 - smoothstep(20.0, 110.0, loc.z - shore_z(loc.x)))));      // no pale sand high in the gullies of the dry cape
	// the forest at the foot: gaps between the trees are soft leaves, not black holes; openings with grass and red earth (same formula as in src/plants_place.py)
	float sd = loc.z - shore_z(loc.x), forest = smoothstep(26.0, 70.0, sd) * smoothstep(900.0, 560.0, sd) * (1.0 - headland(loc.x)) * (1.0 - sand);
	if(forest > 0.01){
		float lo = textureQueryLod(albedo_tex, UV).x + 3.0; vec3 sl = s4.rgb * s4.rgb, sa = textureLod(albedo_tex, UV, lo).rgb; sl.r *= 1.25; sa *= sa;
		float o = sin(loc.x / 83.0 + 1.7 * sin(loc.z / 61.0)) * sin(loc.z / 97.0 + 1.3 * sin(loc.x / 71.0 + 2.0)) + 0.5 * sin(loc.x / 31.0 + 2.0 * sin(loc.z / 23.0)) * sin(loc.z / 37.0 + loc.x / 53.0); vec4 nt = texture(noise_tex, loc.xz / 61.0); float nn = nt.g, n2 = nt.b; o = smoothstep(0.30, 0.62, o + (nn - 0.5) * 0.5) * smoothstep(70.0, 170.0, sd);
		float lum = dot(a.rgb, vec3(0.3, 0.6, 0.1)) / max(dot(sa, vec3(0.3, 0.6, 0.1)), 0.004); vec3 grass = mix(vec3(0.070, 0.078, 0.030), vec3(0.120, 0.110, 0.048), nn), earth = mix(vec3(0.082, 0.050, 0.032), vec3(0.125, 0.080, 0.052), n2);
		a.rgb = mix(a.rgb, mix(sa * vec3(0.80, 0.92, 1.10), a.rgb, 0.45), forest * (1.0 - o)); a.rgb = mix(a.rgb, mix(grass, earth, smoothstep(0.52, 0.72, nn * 0.6 + n2 * 0.5) * 0.85) * clamp(lum, 0.55, 1.5), forest * o * 0.85); l = mix(l, mix(sl, l, 0.40), forest * mix(0.85, 0.5, o));
	}
	vec3 v = wpos - CAMERA_POSITION_WORLD; float L = length(v);
	float near = smoothstep(420.0, 60.0, L), film = 0.0, foam = 0.0; vec3 wet_sky = vec3(0.0);
	if(near > 0.0){
		float d = texture(detail_tex, loc.xz / 9.0 + loc.y * 0.03).r; a.rgb *= mix(1.0, 0.5 + 1.0 * d, near * (1.0 - sand));
		if(sand > 0.02){   // close to the beach: ripples, trodden sand, grains, the thin water of each wave that runs up and leaves a mirror
			vec4 s1 = texture(sand_tex, loc.xz / 22.0), s2 = texture(sand_tex, loc.zx / 9.0 + 0.37); float g1 = texture(sand_tex, loc.xz / 3.0).b, g2 = texture(sand_tex, loc.zx / 0.83).b, dry_s = smoothstep(1.2, 2.1, loc.y); float e = 0.004;
			vec2 tr = vec2(s2.a - texture(sand_tex, (loc.zx / 9.0 + 0.37) + vec2(0.0, e)).a, s2.a - texture(sand_tex, (loc.zx / 9.0 + 0.37) + vec2(e, 0.0)).a) * 2.6 * dry_s; vec3 n = normalize(vec3((s1.r - 0.5) * 1.1 * (0.35 + 0.65 * dry_s) + tr.x, 1.0, -(s1.g - 0.5) * 1.1 * (0.35 + 0.65 * dry_s) + tr.y));
			float k = clamp(dot(n, g_sun_dir.xyz) / g_sun_dir.y, 0.0, 2.2); a.rgb *= mix(1.0, (0.45 + 1.1 * g1) * mix(1.0, 0.5 + g2, smoothstep(60.0, 12.0, L)), near * sand); l.r *= mix(1.0, k, near * sand);
			float ph = texture(noise_tex, vec2(loc.x / 240.0, g_time.x * 0.004)).g, run = 0.42 + 0.72 * pow(0.5 + 0.5 * sin(g_time.x * 0.55 + loc.x * 0.011 + ph * 16.0), 1.7) + 0.16 * (texture(noise_tex, vec2(loc.x / 38.0, g_time.x * 0.01)).g - 0.5);
			film = sand * smoothstep(run, run - 0.05, loc.y) * near; float lace = texture(detail_tex, vec2(loc.x / 7.0, loc.z / 5.0 - g_time.x * 0.02)).b; foam = near * sand * clamp(smoothstep(0.055, 0.0, abs(loc.y - run + 0.02 * lace)) * (0.15 + 0.9 * lace) + film * smoothstep(0.55, 0.95, lace) * 0.8, 0.0, 1.0);
			float wet = sand * smoothstep(1.25, 0.85, loc.y) * near; vec3 V = v / max(L, 0.01), wn = normalize(mix(n, vec3(0.0, 1.0, 0.0), 0.6 + 0.35 * film)); float fr = 0.02 + 0.98 * pow(1.0 - clamp(dot(wn, -V), 0.0, 1.0), 5.0); vec3 R = reflect(V, wn); R.y = abs(R.y) + 0.02; wet_sky = sky_soft(clear_tex, sky_uv(normalize(R)), 2.0) * fr * wet * mix(0.45, 0.9, film);
		}
	}
	float cs = texture(noise_tex, loc.xz / vec2(3900.0, 3100.0) + vec2(g_time.x * 0.0016, 0.13)).g; float sun = mix(0.34, 1.0, smoothstep(0.36, 0.52, cs));
	vec3 sc = g_sun_color.rgb * g_sun_color.a * land_sun;
	float fall = 1.0 - a.a; if(fall > 0.02) a.rgb *= 0.75 + 0.5 * texture(noise_tex, vec2(loc.x / 23.0, loc.y / 160.0 + g_time.x * 0.055)).r;
	vec3 c = a.rgb * (sc * (l.r * sun) + sky_light * shade_tint * l.g * (1.0 + 0.10 * (1.0 - sun)) + sc * vec3(0.17, 0.19, 0.09) * l.b * sun);
	c = c * (1.0 - 0.35 * film) + wet_sky; c = mix(c, vec3(0.86) * (sc * 0.42 * sun + sky_light), foam);
	c = world_haze(c, v * 1.05, clear_tex);
	// sea mist over the beach and thin air in the valleys
	float y = max(loc.y, 0.0), m = texture(noise_tex, loc.xz / vec2(640.0, 520.0) + vec2(g_time.x * 0.0021, 0.0)).g * 0.6 + texture(noise_tex, vec2(loc.x / 270.0 + g_time.x * 0.004, y / 190.0 + loc.z / 500.0)).g * 0.4;
	float f = mist * smoothstep(0.34, 0.62, m) * (0.16 * exp(-y / 9.0) + 0.018 * exp(-y / 90.0) + (1.0 - l.g) * 0.03 * exp(-y / 300.0));
	vec3 air = sky_soft(clear_tex, sky_uv(normalize(vec3(v.x, L * 0.05, v.z))), 4.0) * 0.75 + sc * 0.10; ALBEDO = mix(c, air, clamp(f, 0.0, 0.8)); FOG = vec4(0.0);
}
