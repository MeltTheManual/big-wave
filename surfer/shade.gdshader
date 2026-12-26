shader_type spatial;
render_mode shadows_disabled, unshaded;
// Hidden body under the hair. It only throws the shadow of the hair, moved a little away from the sun, so it never makes noise on the lit strands.
global uniform vec4 g_sun_dir;
void vertex() { VERTEX -= normalize(g_sun_dir.xyz) * 0.035; }
void fragment() { ALBEDO = vec3(0.0); }
