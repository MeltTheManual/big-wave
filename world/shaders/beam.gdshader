shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// The beam of the lighthouse: a flat fan along +z of its node, always turned to the camera. Seen most when it points a little toward us, as light in real mist
uniform float power = 1.0;
instance uniform float up = 0.0;
varying float k;
varying float x_;
void vertex(){
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz, d = normalize((MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz), v = normalize(CAMERA_POSITION_WORLD - o); vec3 s = cross(d, normalize(CAMERA_POSITION_WORLD - (o + d * 300.0))); s = normalize(s + vec3(1e-4)); k = UV.y; x_ = UV.x * 2.0 - 1.0;
	float len = 1300.0, z = k * k * len, w = 1.5 + z * 0.050; vec3 p = o + d * z + s * x_ * w; VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz; float c = dot(d, v); COLOR.r = 0.35 + 1.5 * pow(max(c, 0.0), 6.0) + 0.25 * pow(max(-c, 0.0), 4.0); COLOR.g = up;
}
void fragment(){ float e = COLOR.g > 0.5 ? exp(-x_ * x_ * 26.0) * 0.7 : exp(-x_ * x_ * 5.0); ALBEDO = vec3(1.0, 0.86, 0.60) * power * COLOR.r * e * 0.21 * (0.08 + 1.0 / (1.0 + k * k * 30.0)) * pow(max(1.0 - k, 0.0), 1.5) * smoothstep(1.0, 0.75, abs(x_)); }
