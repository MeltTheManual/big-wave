shader_type spatial;
render_mode cull_disabled;
uniform float detail = 1.0;
void fragment() { ALBEDO = mix(vec3(0.120, 0.075, 0.045), vec3(0.080, 0.047, 0.028), COLOR.r); ROUGHNESS = 0.9; SPECULAR = 0.08; AO = 0.55; AO_LIGHT_AFFECT = 0.4; }
