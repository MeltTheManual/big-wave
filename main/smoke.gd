extends Node3D
## Smallest scene that uses the shared wave model: a flat grid moved by core/waves.gdshaderinc. Proves the base; the real ocean is ocean/.
func _ready() -> void:
	var c := Camera3D.new(); c.name = "Cam"; c.far = 12000.0; add_child(c); c.current = true
	var m := PlaneMesh.new(); m.size = Vector2(300, 300); m.subdivide_width = 400; m.subdivide_depth = 400; var i := MeshInstance3D.new(); i.mesh = m; i.extra_cull_margin = 9999.0; i.name = "Sea"; add_child(i)
	var s := Shader.new(); s.code = "shader_type spatial; render_mode cull_disabled;\n#include \"res://core/waves.gdshaderinc\"\nvarying vec3 wn; void vertex(){ vec2 r=VERTEX.xz+floor(g_rider.xz); int i=waveCell(r); WaveS s=waveEval(r,waveA(max(i,0)),waveB(max(i,0)),g_time.x); VERTEX=s.pos; wn=s.n; NORMAL=s.n; }\nvoid fragment(){ ALBEDO=vec3(0.02,0.2,0.3); ROUGHNESS=0.3; NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.0)).xyz); }"; var mat := ShaderMaterial.new(); mat.shader = s; i.material_override = mat
	var l := DirectionalLight3D.new(); add_child(l); l.look_at_from_position(Sim.SUN_DIR * 10.0, Vector3.ZERO); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.4, 0.6, 0.9); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.5, 0.6, 0.7); add_child(e)
	var b := MeshInstance3D.new(); b.name = "Board"; var bm := BoxMesh.new(); bm.size = Vector3(0.47, 0.06, 1.85); b.mesh = bm; add_child(b)
func _process(_d: float) -> void:
	$Cam.global_transform = Sim.cam_transform; $Cam.fov = Sim.cam_fov_deg; $Board.global_transform = Transform3D(Sim.rider.basis, Sim.rider.pos)
