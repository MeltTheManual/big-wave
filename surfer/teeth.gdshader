shader_type spatial;
uniform sampler2D t_teeth : source_color, filter_linear_mipmap;
uniform float detail = 1.0;
void fragment() { ALBEDO = texture(t_teeth, UV).rgb * vec3(0.42, 0.37, 0.31); ROUGHNESS = 0.4; SPECULAR = 0.2; AO = 0.22; AO_LIGHT_AFFECT = 0.7; }
