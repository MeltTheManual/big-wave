shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never;
// Copy of machines/glove_glass.gdshader with a safe power (a number below 0 made a white spot with a black point). Glass tube of the tide glove: thin at the middle, bright at the edge.
uniform vec3 tint : source_color = vec3(0.45, 0.95, 0.88); uniform float glow = 0.0;
void fragment() { float f = pow(clamp(1.0 - dot(NORMAL, VIEW), 0.0, 1.0), 2.5); ALBEDO = tint * 0.10; ALPHA = 0.10 + 0.55 * f; ROUGHNESS = 0.03; SPECULAR = 0.7; EMISSION = tint * glow * (0.05 + 0.35 * f); }
