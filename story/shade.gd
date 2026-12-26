extends MeshInstance3D
## SHADE - a dark shape under flat water: something very big passes below a machine (Red tide). Only a soft picture on the sea, in the form of the giant, so it can be anywhere (ocean.giant is always near the surfer).
const CODE := """shader_type spatial; render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform float k = 0.0; uniform float wall = 0.0; varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ vec2 p=(UV-0.5)*vec2(60.0,44.0); float x=abs(p.x), y=p.y; y+=sin(p.x*0.35+TIME*1.4)*0.5;
	float front=-9.0+x*0.30+x*x*0.006, back=9.0-x*0.34; float d=max(front-y,y-back); d=min(d,length(vec2(p.x*1.5,y+1.0))-10.0); d=min(d,max(abs(p.x)-0.5,abs(y-12.0)-8.0));
	ALBEDO=vec3(0.006,0.012,0.022); ALPHA=k*(1.0-smoothstep(-3.5,3.0,d))*smoothstep(wall,wall+6.0,wp.z); }"""
var _t := -1.0
var _at := Vector3.ZERO
var _dir := Vector3.FORWARD
func _ready() -> void:
	var q := PlaneMesh.new(); q.size = Vector2(60, 44); q.subdivide_width = 24; q.subdivide_depth = 18; mesh = q; var s := Shader.new(); s.code = CODE; var m := ShaderMaterial.new(); m.shader = s; m.render_priority = 3; material_override = m; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; visible = false
func warm() -> void:
	visible = true; (material_override as ShaderMaterial).set_shader_parameter(&"k", 0.02); global_position = Sim.cam_transform * Vector3(0, -8, -60); for i in 3: await get_tree().process_frame
	visible = false
## It is below the machine after 1.2 s and goes on. The machine rides with the wave, so the shape goes with it (who = an enemy of action.gd)
var _who = null
func pass_below(who, way: Vector3) -> void: _t = 0.0; _who = who; _at = who.world(); _dir = Vector3(way.x, 0, way.z).normalized(); visible = true
func update(dt: float) -> void:
	if _t < 0.0: return
	_t += dt; if _t > 4.0: _t = -1.0; visible = false; return
	if _who and not _who.dead and _who.state == &"pulled": _at = _who.world()
	else: _who = null; _at += Vector3(Sim.rider.vel.x, 0.0, Sim.rider.vel.z) * dt
	var p := _at + _dir * (_t - 1.2) * 15.0; p.y = (Sim.native.height(p.x, p.z) if Sim.native else 0.0) + 0.35; global_transform = Transform3D(Basis.looking_at(_dir, Vector3.UP), p); (material_override as ShaderMaterial).set_shader_parameter(&"wall", Sim.rider.pos.z + 2.5)      # soft toward the foot of the wave, where the sea is no longer flat
	(material_override as ShaderMaterial).set_shader_parameter(&"k", 0.86 * smoothstep(0.0, 0.7, _t) * (1.0 - smoothstep(2.0, 3.8, _t)))
