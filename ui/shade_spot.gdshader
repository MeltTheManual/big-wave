shader_type canvas_item;
render_mode blend_mul;
// A soft dark place behind a line of text on bright water
uniform float amount = 1.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float m = exp(-3.2 * (pow(abs(p.x), 2.6) * 1.4 + p.y * p.y)) * (1.0 - smoothstep(0.55, 1.0, abs(p.x))) * (1.0 - smoothstep(0.55, 1.0, abs(p.y)));
	COLOR = vec4(mix(vec3(1.0), vec3(0.50, 0.56, 0.64), m * amount * COLOR.a) + (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0, 1.0);
}
