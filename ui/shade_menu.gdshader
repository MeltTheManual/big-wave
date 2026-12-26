shader_type canvas_item;
// Behind settings, controls, pause and results: the near water goes out of focus and dark on the left, the right side stays clear.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float amount = 1.0;
uniform vec2 px = vec2(1920.0, 1080.0);
uniform float reach = 1180.0;
void fragment() {
	float x = UV.x * px.x, m = (1.0 - smoothstep(reach * 0.5, reach * 1.45, x)) * amount, r = 24.0 * m * m / px.y;
	vec2 asp = vec2(px.y / px.x, 1.0); float lod = log2(max(r / SCREEN_PIXEL_SIZE.y * 0.42, 1.0)); vec3 c = vec3(0.0);
	float t = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	for (int i = 0; i < 12; i++) { float a = float(i) * 2.399963, q = sqrt((float(i) + 0.5) / 12.0); c += textureLod(screen, SCREEN_UV + vec2(cos(a), sin(a)) * q * r * asp, lod).rgb; }
	c /= 12.0; vec3 deep = vec3(0.012, 0.085, 0.135);
	c = mix(c, mix(c * vec3(0.20, 0.36, 0.45), deep, 0.42), m);
	c *= mix(vec3(1.0), vec3(0.30, 0.45, 0.53), smoothstep(px.y - 210.0, px.y - 40.0, UV.y * px.y) * (1.0 - m) * amount);     // under the names of the keys
	COLOR = vec4(c + (t - 0.5) / 255.0, step(0.001, amount) * COLOR.a);
}
