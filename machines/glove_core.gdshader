shader_type spatial;
// Living water inside the glove: fills up with `tide` from the elbow to the hand; moves faster when awake.
uniform float tide : hint_range(0, 1) = 0.4; uniform float awake : hint_range(0, 1) = 1.0; uniform float shot = 0.0; uniform vec3 color : source_color = vec3(0.08, 0.95, 0.80); uniform bool muzzle = false;
varying vec3 p;
float hs(vec3 q) { q = fract(q * 0.1031); q += dot(q, q.zyx + 31.32); return fract((q.x + q.y) * q.z); }
float ns(vec3 q) { vec3 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(hs(i), hs(i + vec3(1, 0, 0)), f.x), mix(hs(i + vec3(0, 1, 0)), hs(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(hs(i + vec3(0, 0, 1)), hs(i + vec3(1, 0, 1)), f.x), mix(hs(i + vec3(0, 1, 1)), hs(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { p = VERTEX; }
void fragment() {
	float k = (p.z - 0.078) / 0.122, n = ns(p * vec3(160.0, 160.0, 90.0) - vec3(0, 0, TIME * (1.5 + 3.0 * awake))), full = smoothstep(tide + 0.03, tide - 0.03, k + 0.03 * sin(TIME * 2.3 + p.x * 300.0)); if (muzzle) { full = 0.25 + 0.75 * step(0.02, tide); n = 0.6; }
	float f = max(dot(NORMAL, VIEW), 0.0), pul = 0.85 + 0.15 * sin(TIME * (1.6 + 3.0 * awake)); vec3 c = mix(color, vec3(0.80, 1.0, 0.95), smoothstep(0.55, 0.95, n * 0.6 + f * 0.5) * 0.7);
	ALBEDO = color * 0.03; ROUGHNESS = 0.2; EMISSION = c * awake * pul * (0.06 + full * (0.5 + 1.5 * n) * (0.6 + 0.8 * f)) * (1.45 + 9.0 * shot);
}
