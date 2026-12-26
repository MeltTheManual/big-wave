shader_type sky;
// Test skies: 0 = inside the lit wave (bright turquoise above, deep below), 1 = dawn, 2 = day, 3 = night
uniform int kind = 0; uniform vec3 sd = vec3(-0.55, 0.42, -0.72); uniform vec3 deep : source_color = vec3(0.0, 0.10, 0.14); uniform vec3 mid : source_color = vec3(0.05, 0.60, 0.60); uniform vec3 bright : source_color = vec3(0.55, 1.0, 0.93);
float hs(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hs(i), hs(i + vec2(1, 0)), f.x), mix(hs(i + vec2(0, 1)), hs(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { float a = 0.0, s = 0.5; for (int i = 0; i < 5; i++) { a += s * ns(p); p = p * 2.07 + 3.1; s *= 0.5; } return a; }
void sky() {
	vec3 e = EYEDIR, c; float s = max(dot(e, normalize(sd)), 0.0);
	if (kind == 0) { float y = e.y * 0.5 + 0.5; c = mix(deep, mid, smoothstep(0.18, 0.62, y)); float ray = fb(vec2(atan(e.x, e.z) * 7.0, 1.5)); c = mix(c, bright, smoothstep(0.55, 1.0, y) * 0.65 * (0.75 + 0.5 * ray)); c += bright * (0.55 * pow(s, 5.0) + 0.8 * pow(s, 40.0)); }
	else if (kind == 3) { c = mix(vec3(0.010, 0.022, 0.045), vec3(0.002, 0.005, 0.014), smoothstep(0.0, 0.6, e.y)); c += vec3(0.5, 0.65, 0.9) * (0.05 * pow(s, 20.0) + 2.0 * smoothstep(0.9993, 0.9996, s)); if (e.y < 0.0) c = vec3(0.001, 0.006, 0.010); }
	else { float y = max(e.y, 0.0); vec3 h = kind == 1 ? vec3(1.0, 0.56, 0.34) : vec3(0.62, 0.76, 0.90), z = kind == 1 ? vec3(0.17, 0.27, 0.48) : vec3(0.12, 0.30, 0.66); c = mix(h, z, pow(y, kind == 1 ? 0.42 : 0.5)); float cl = smoothstep(0.50, 0.78, fb(e.xz / (y + 0.12) * 1.1 + 4.0)) * smoothstep(0.02, 0.25, y); c = mix(c, kind == 1 ? vec3(1.0, 0.66, 0.52) : vec3(0.95), cl * 0.7); c += vec3(1.0, 0.65, 0.35) * (0.40 * pow(s, 6.0) + 1.0 * pow(s, 90.0)); if (s > 0.9997 && !AT_CUBEMAP_PASS) c = vec3(40.0); if (e.y < 0.0) c = mix(vec3(0.02, 0.13, 0.17), c, exp(e.y * 14.0)); }
	COLOR = c;
}
