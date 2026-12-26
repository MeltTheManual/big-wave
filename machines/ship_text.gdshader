shader_type spatial;
render_mode cull_back;
// Big painted letters on the hull: R = letters, G = how much of the paint is left.
uniform sampler2D t_text : filter_linear_mipmap_anisotropic; uniform vec3 color : source_color = vec3(0.62, 0.62, 0.60); uniform float self_light = 0.0; uniform vec3 light_color : source_color = vec3(1.0, 0.42, 0.09); uniform float sec[8];
varying float s;
void vertex() { s = sec[int(clamp(COLOR.r * 8.0, 0.0, 7.0))]; }
void fragment() { vec2 t = texture(t_text, UV).rg; ALBEDO = color * (0.55 + 0.45 * t.g); ALPHA = t.r * mix(0.55, 1.0, t.g) * 0.94; ALPHA_SCISSOR_THRESHOLD = 0.42; ROUGHNESS = 0.55; EMISSION = light_color * self_light * t.g * s; }
