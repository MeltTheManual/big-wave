shader_type spatial;
render_mode cull_disabled;
// A straight tube, bent along the points of the cord (Catmull-Rom). Never thinner than about one pixel, so it is a line and not dots from far away.
#include "res://surfer/light.gdshaderinc"
uniform vec3 pts[18];
vec3 at(float u) { float f = clamp(u, 0.0, 1.0) * 17.0; int i = min(int(f), 16); f -= float(i); vec3 b = pts[i], c = pts[i + 1], a = i > 0 ? pts[i - 1] : 2.0 * b - c, d = i < 16 ? pts[i + 2] : 2.0 * c - b; return b + 0.5 * f * (c - a + f * (2.0 * a - 5.0 * b + 4.0 * c - d + f * (3.0 * (b - c) + d - a))); }
void vertex() {
	float u = UV.y; vec3 p = at(u), t = normalize(at(u + 0.004) - at(u - 0.004) + vec3(1e-6)); vec3 s = normalize(cross(t, abs(t.y) < 0.9 ? vec3(0, 1, 0) : vec3(1, 0, 0))), q = cross(s, t); vec2 c = VERTEX.xy;
	float strap = smoothstep(0.935, 0.945, u); float r = 0.0034 + 0.0022 * smoothstep(0.03, 0.015, u) + 0.0024 * smoothstep(0.02, 0.0, abs(u - 0.935)); float px = -(MODELVIEW_MATRIX * vec4(p, 1.0)).z * 2.0 / abs(PROJECTION_MATRIX[1][1]) / VIEWPORT_SIZE.y; if (PROJECTION_MATRIX[3][3] < 0.5) { r = max(r, 0.80 * px); }       // only for the eye. The shadow pass looks from the sun with a flat projection: there the cord keeps its real size
	vec2 e = vec2(mix(r, max(r, 0.0125), strap), mix(r, max(r * 0.5, 0.0022), strap)); NORMAL = normalize(s * c.x / e.x + q * c.y / e.y); VERTEX = p + s * c.x * e.x + q * c.y * e.y;       // the rail strap is a flat band
}
void fragment() { float dk = step(0.935, UV.y); ALBEDO = mix(vec3(0.020, 0.115, 0.135), vec3(0.020, 0.022, 0.026), dk); ROUGHNESS = mix(0.28, 0.6, dk); SPECULAR = mix(0.25, 0.04, dk); EMISSION = ALBEDO * fill_light(NORMAL, INV_VIEW_MATRIX) * 0.45; float w = under_water((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); ALBEDO *= sunk(w); SPECULAR *= 1.0 - w; EMISSION = sunk_glow(EMISSION, w); }
