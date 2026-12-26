shader_type canvas_item;
render_mode blend_premul_alpha;
// Letters that stand on flat water and rise into a wave. The text lies flat in a distance field; every pixel is bent back to its flat place, so the edges stay sharp at any size and the wave can move.
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform vec4 g[12];             // per letter: left edge, width, place in the atlas (all in font units), 1 = scale evenly, +2 = second row of the atlas
uniform int n = 0;
uniform vec4 box;               // left, top, width, height of the rectangle in font units, y up
uniform float word = 3000.0;    // width of the word
uniform float span = 3000.0;    // width that the wave needs
uniform float crest = 0.77;     // place of the top along the word
uniform float amp = 1.0;        // 0 = flat water, 1 = full wave
uniform float fill = 1.0;       // how far the wave has gone through the word (loading)
uniform float glow = 1.0;       // light through the lip
uniform float shade = 0.22;
uniform vec3 foam : source_color = vec3(1.0, 0.965, 0.902);
uniform vec3 lip : source_color = vec3(0.56, 0.94, 0.86);
uniform vec3 trough : source_color = vec3(0.016, 0.106, 0.169);
const float C = 700.0, BASE = 390.0, RISE = 850.0, TOP = 1240.0, PAD = 60.0, Y1 = 780.0, SPAN = 970.0;

float swell(float u) { float d = u - crest; return d < 0.0 ? exp(-d * d / 0.12) : exp(-d * d / 0.05); }
// The bars keep their thickness, only the space between them gets longer
float unstretch(float y, float h) {
	float f = min(1.0, h / C), a = 118.0 * f, m = 57.0 * f, s = max(h * 0.5 - m - a, 1.0);
	if (y <= a) return y / f;
	if (y >= h - a) return C - (h - y) / f;
	if (y < h * 0.5 - m) return 118.0 + (y - a) / s * 176.0;
	if (y > h * 0.5 + m) return 408.0 + (y - h * 0.5 - m) / s * 174.0;
	return 351.0 + (y - h * 0.5) / f;
}
void fragment() {
	vec2 p = vec2(box.x + UV.x * box.z, box.y - UV.y * box.w);
	float k = max(p.y / TOP, 0.0), x = p.x - amp * 210.0 * k * k, h = BASE + RISE * amp * swell(x / span), yl = p.y * C / h, yz = unstretch(p.y, h);
	vec2 d = vec2(0.0), tx = 1.0 / vec2(textureSize(atlas, 0));
	for (int i = 0; i < n; i++) {
		float lx = x - g[i].x; if (lx < 0.0 || lx > g[i].y) continue;
		float row = floor(g[i].w * 0.5 + 0.1), y = g[i].w - row * 2.0 > 0.5 ? yl : yz; if (y < Y1 - SPAN + 4.0 || y > Y1 - 4.0) continue;
		d = max(d, textureLod(atlas, vec2((g[i].z + clamp(lx, 3.0, g[i].y - 3.0)) * 0.5 * tx.x, ((Y1 - y) * 0.5 + row * 485.0) * tx.y), 0.0).rg);
	}
	float e = (d.r - 0.5) * 96.0, w = length(vec2(dFdx(e), dFdy(e)));
	float a = abs(e) > 44.0 ? step(0.0, e) : clamp(e / max(w, 1e-3) + 0.5, 0.0, 1.0);
	float s = smoothstep(0.405, 0.5, d.g); s *= s * shade;
	float on = mix(0.16, 1.0, smoothstep(-90.0, 70.0, fill * (word + 420.0) - x - 60.0));
	float up = smoothstep(0.62, 1.0, p.y / h) * smoothstep(0.45, 1.0, swell(x / span)) * amp;
	vec3 c = mix(foam, lip, up * glow * 0.3);
	a *= on; s *= on * (1.0 - a);
	COLOR = vec4(c * a + trough * s, a + s) * COLOR.a;
}
