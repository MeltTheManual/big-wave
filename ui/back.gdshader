shader_type canvas_item;
// Loading picture: the sea before sunrise. A quiet slope of dark blue with a little light on the horizon.
uniform vec2 px = vec2(1920.0, 1080.0);
void fragment() {
	float y = UV.y; vec3 c = mix(vec3(0.020, 0.080, 0.130), vec3(0.030, 0.200, 0.270), smoothstep(0.0, 0.43, y));
	if (y > 0.43) c = mix(vec3(0.022, 0.165, 0.225), vec3(0.012, 0.070, 0.110), smoothstep(0.43, 1.0, y));
	c = mix(vec3(0.024, 0.182, 0.248), c, smoothstep(0.0, 0.004, abs(y - 0.43)));
	vec2 s = (UV - vec2(0.70, 0.43)) * vec2(px.x / px.y, 1.0); c += vec3(0.10, 0.16, 0.15) * exp(-length(s * vec2(0.9, 3.2)) * 3.0);
	COLOR = vec4(c + (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0, COLOR.a);
}
