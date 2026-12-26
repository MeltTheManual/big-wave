shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://world/sky.gdshaderinc"
uniform sampler2D clear_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
varying vec3 w;
void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
// a little less air than physics gives: the islands stay readable
void fragment(){ ALBEDO = world_haze(COLOR.rgb * tint, (w - CAMERA_POSITION_WORLD) * 0.8, clear_tex); FOG = vec4(0.0); }
