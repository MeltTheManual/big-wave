shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords, fog_disabled;
// Points of light: warm windows, and the lamp of the lighthouse (custom.z = 1) that flashes when its beam meets the camera. Never smaller than two pixels, so nothing flickers
uniform float power = 1.0;
uniform float turn = 0.0;
varying float br;
varying vec3 tint;
void vertex(){
	vec3 c = MODEL_MATRIX[3].xyz, v = CAMERA_POSITION_WORLD - c; float L = length(v); v /= L; vec3 r = normalize(vec3(v.z, 0.0, -v.x)), u = cross(v, r); float lh = INSTANCE_CUSTOM.z, s = max(lh > 0.5 ? 9.0 : 5.0, L * 0.0105); br = INSTANCE_CUSTOM.x * power * 1.7; tint = mix(vec3(1.0, 0.56, 0.20), vec3(1.0, 0.70, 0.36), INSTANCE_CUSTOM.y);
	if(lh > 0.5){ vec2 d = vec2(sin(turn), cos(turn)); float f = abs(dot(normalize(v.xz), d)), fl = pow(f, 180.0); br = power * (0.8 + 9.0 * fl); s = max(9.0, L * 0.016) * (1.0 + 2.2 * fl); tint = vec3(1.0, 0.88, 0.62); }
	else br *= 0.85 + 0.15 * sin(TIME * (0.7 + INSTANCE_CUSTOM.y) + INSTANCE_CUSTOM.y * 40.0);
	VERTEX = c + (r * (UV.x - 0.5) - u * (UV.y - 0.5)) * s + v * 3.0;
}
void fragment(){ float d = length(UV - 0.5) * 2.0; ALBEDO = tint * br * (2.6 * exp(-d * d * 60.0) + 0.30 * exp(-d * 5.0)) * smoothstep(1.0, 0.7, d); }
