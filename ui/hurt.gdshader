shader_type canvas_item;
// A hit: warm light comes in from the edge of the picture for a moment, the middle stays clear
uniform float k = 0.0;
void fragment() { vec2 q = abs(UV - 0.5) * 2.0; float d = pow(q.x, 7.0) + pow(q.y, 7.0); COLOR = vec4(mix(vec3(1.0, 0.36, 0.08), vec3(1.0, 0.62, 0.25), d * 0.4), clamp(d, 0.0, 1.0) * k); }
