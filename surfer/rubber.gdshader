shader_type spatial;
render_mode cull_disabled;
uniform float detail = 1.0;
void fragment() { ALBEDO = mix(vec3(0.018, 0.020, 0.024), vec3(0.75, 0.17, 0.07), smoothstep(0.46, 0.47, UV.y) * smoothstep(0.62, 0.61, UV.y)); ROUGHNESS = 0.5; }
