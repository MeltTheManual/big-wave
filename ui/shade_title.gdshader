shader_type canvas_item;
render_mode blend_mul;
// Evening light on the left side: it takes light away like a graduated filter on a camera, so clouds and waves keep their contrast.
uniform float amount = 1.0;
uniform vec2 px = vec2(1920.0, 1080.0);
void fragment() {
	vec2 p = UV * px;
	float left = 1.0 - smoothstep(0.0, 1020.0, p.x), low = smoothstep(px.y - 220.0, px.y - 30.0, p.y) * 0.5;
	float m = clamp((left * (0.62 + 0.38 * smoothstep(0.35, 0.9, UV.y))) + low, 0.0, 1.0) * amount;
	vec3 c = mix(vec3(1.0), vec3(0.17, 0.33, 0.43), m);
	COLOR = vec4(c + (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0, 1.0);
}
