shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, depth_draw_always, ambient_light_disabled;
// (with the giant inside) Water of quality level 0: the big patches. One file per level, so that an export can build the shaders before the game is sold.
#define DETAIL 0
#define GIANT
#define NO_SCREEN
#define ANISO filter_linear_mipmap
#include "res://core/waves.gdshaderinc"
#include "res://ocean/sea.gdshaderinc"
#include "res://ocean/water.gdshaderinc"
