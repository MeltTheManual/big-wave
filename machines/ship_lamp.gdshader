shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Lamps as small discs that always look at the camera. Far away they never get smaller than about 1.4 dots, but weaker: so rows of light stay calm on the horizon. UV = corner, UV2.x = size in metres, COLOR.r = place along the ship, COLOR.g = own number.
uniform float sec[8]; uniform vec3 color : source_color = vec3(1.0, 0.45, 0.11); uniform float power = 1.0; uniform float flick = 0.0;
varying float e;
void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); float dist = length(v.xyz), px = dist * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y), s = UV2.x * 2.6, m = max(s, px * 2.6); e = pow(s / m, 1.15) * sec[int(clamp(COLOR.r * 8.0, 0.0, 7.0))]; e *= 1.0 - flick * step(0.6, fract(sin(floor(TIME * 9.0) + COLOR.g * 91.7) * 4375.5)); v.xy += (UV * 2.0 - 1.0) * m; v.z += s * 0.6; POSITION = PROJECTION_MATRIX * v;
}
void fragment() { float r = length(UV * 2.0 - 1.0); float a = exp(-r * r * 26.0) * 3.4 + exp(-r * 4.6) * 0.42 * smoothstep(1.0, 0.7, r); ALBEDO = mix(color, vec3(1.0, 0.82, 0.55), exp(-r * r * 40.0)) * a * e * power; }
