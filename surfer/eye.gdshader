shader_type spatial;
render_mode cull_back;
// Eye: dark ring around the iris, small pupil in the sun, shade of the upper lid, wet gloss. UV: two eyes in one picture.
uniform sampler2D t_eye : source_color, filter_linear_mipmap_anisotropic;
uniform float detail = 1.0;
void fragment() {
	vec4 t = texture(t_eye, UV); if (t.a < 0.5) discard; vec2 c0 = UV.x > UV.y ? vec2(0.705, 0.295) : vec2(0.292, 0.705); vec2 p = (UV - c0) * vec2(1.0, -1.0) / 0.112; float r = length(p); float iris = smoothstep(1.06, 0.98, r); float g = dot(t.rgb, vec3(0.3, 0.6, 0.1));
	vec3 ir = mix(vec3(g), t.rgb, 0.22) * vec3(0.155, 0.235, 0.31) * mix(1.0, 0.16, smoothstep(0.70, 1.0, r)) * mix(0.8, 1.35, smoothstep(0.75, 0.35, r)); vec3 sc = t.rgb * vec3(0.66, 0.60, 0.57) * mix(1.0, 0.55, smoothstep(1.0, 2.4, r));
	float lid = mix(0.30, 1.0, smoothstep(1.35, -0.15, p.y)); ALBEDO = mix(sc, ir, iris) * lid; ROUGHNESS = 0.10; SPECULAR = 0.22; AO = 0.38 + 0.42 * lid; AO_LIGHT_AFFECT = 0.35;
}
