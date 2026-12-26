shader_type spatial;
render_mode cull_disabled;
// Birds, dolphins, boats, houses, rocks: colour in the vertices. kind 0 = stiff, 1 = bird (UV.x = place on the wing), 2 = dolphin (UV.x = place along the body)
uniform int kind = 0;
uniform float rough = 0.7;
instance uniform float phase = 0.0;    // of the wing beat or the tail, rad
instance uniform float amp = 0.0;      // how strong
void vertex(){
	if(kind == 1){ float s = abs(UV.x), sg = sign(UV.x), a = (0.10 + amp * (0.62 * sin(phase) + 0.1)) , b = -0.16 + amp * 0.75 * sin(phase - 1.15); float root = abs(VERTEX.x) / max(s, 0.001), in_ = min(s, 0.42) * root, out_ = max(s - 0.42, 0.0) * root; if(s > 0.02){ float y = VERTEX.y; VERTEX.x = sg * (in_ * cos(a) + out_ * cos(a + b)); VERTEX.y = y + in_ * sin(a) + out_ * sin(a + b); } }
	if(kind == 2){ float w = 0.5 - 0.5 * UV.x; VERTEX.y += amp * sin(phase) * w * w * 0.5; }
}
void fragment(){ if(!FRONT_FACING) NORMAL = -NORMAL; ALBEDO = COLOR.rgb; ROUGHNESS = rough; SPECULAR = 0.4; if(kind == 1) BACKLIGHT = COLOR.rgb * 0.5; }
