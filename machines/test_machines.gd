extends Node3D
## Test stage of the machines. Arguments after "--":  --what=giant|gull|rider  --views=shape,near,eye,breach,night,strip  --tag=name   pictures go to shots/machines/<tag>_<view>.png
## Without --views it turns slowly around the model (for looking in the editor).
const DAWN := Vector3(-0.62, 0.17, 0.55)
var cam := Camera3D.new(); var sun := DirectionalLight3D.new(); var env := Environment.new(); var sky := ShaderMaterial.new(); var sea := MeshInstance3D.new(); var it: Node3D; var what := ""
func _ready() -> void:
	what = Shot.arg("what", "giant"); add_child(cam); add_child(sun); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.light_angular_distance = 0.5; cam.near = 0.05; cam.far = 4000.0; cam.current = true
	sky.shader = load("res://machines/test_sky.gdshader"); var s := Sky.new(); s.sky_material = sky; env.background_mode = Environment.BG_SKY; env.sky = s; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_hdr_threshold = 1.2; env.ssao_enabled = true; env.ssao_radius = 0.6; var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var pm := PlaneMesh.new(); pm.size = Vector2(3000, 3000); sea.mesh = pm; var sm := ShaderMaterial.new(); var sh := Shader.new()
	sh.code = "shader_type spatial; render_mode cull_disabled; uniform sampler2D nz : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform float em = 1.0; varying vec3 w; void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; } void fragment(){ mat2 r1=mat2(vec2(0.8,0.6),vec2(-0.6,0.8)),r2=mat2(vec2(0.31,-0.95),vec2(0.95,0.31)); float fd=clamp(28.0/length(VERTEX),0.06,1.0); vec2 a=texture(nz,r1*w.xz*0.043+TIME*0.008).xy+texture(nz,r2*w.xz*0.0117-TIME*0.004).xy+(texture(nz,r2*r1*w.xz*0.19-TIME*0.02).xy-0.5)*0.6-1.0; a*=fd; vec3 n=normalize(vec3(a.x*0.45,1.0,a.y*0.45)); NORMAL=normalize((VIEW_MATRIX*vec4(n,0.0)).xyz)*(FRONT_FACING?1.0:-1.0); ALBEDO=vec3(0.005,0.09,0.11); EMISSION=vec3(0.0,0.045,0.05)*em; ROUGHNESS=mix(0.32,0.09,fd); SPECULAR=0.35; }"
	sm.shader = sh; var nt := NoiseTexture2D.new(); nt.width = 512; nt.height = 512; nt.seamless = true; nt.as_normal_map = true; nt.bump_strength = 5.0; sm.set_shader_parameter("nz", nt); sea.material_override = sm; sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sea)
	it = (load("res://machines/%s.tscn" % what) as PackedScene).instantiate(); add_child(it); DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/machines")); await get_tree().process_frame
	if Shot.arg("hide") == "1": it.visible = false      # cost of the stage alone
	if Shot.arg("views") != "": _run()
	else: _stage(2, Vector3(-0.5, 0.6, 0.5), 3.0, 60.0); _look(Vector3(40, 18, 50) if what == "giant" else Vector3(2.5, 1.4, 3.5), Vector3.ZERO, 40.0)
func _stage(kind: int, dir: Vector3, light: float, shadow: float, col := Color(1, 0.93, 0.84)) -> void:
	sky.set_shader_parameter("kind", kind); sky.set_shader_parameter("sd", dir.normalized()); sun.light_color = col; sun.light_energy = light; sun.look_at_from_position(dir.normalized() * 100.0, Vector3.ZERO); sun.directional_shadow_max_distance = shadow; sea.visible = kind != 0; (sea.material_override as ShaderMaterial).set_shader_parameter("em", 0.05 if kind == 3 else 0.6 if kind == 1 else 1.0); env.ambient_light_energy = 1.0; env.background_energy_multiplier = 1.0
func _look(from: Vector3, to: Vector3, fov: float) -> void: cam.look_at_from_position(from, to); cam.fov = fov
func _snap(n: String, frames := 10) -> void:
	for i in frames: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/machines/%s_%s.png" % [Shot.arg("tag", what), n]); print("picture ", n)
func _run() -> void:
	for i in 14: await get_tree().process_frame      # window size settles
	if what != "giant" and not it.has_method("test_view"): printerr("ERROR the script of ", what, " does not run"); get_tree().quit(1); return     # never hold the shared slot
	for v in Shot.arg("views").split(","):
		if what == "giant": await _giant(v)
		else: await it.call("test_view", v, self)
	print("VRAM MB ", int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0), " buffers MB ", int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0)); get_tree().quit()
func _giant(v: String) -> void:
	var g := it as Giant; g.beat_rate = 0.0; g.blink = false; g.glow = 0.0; g.in_water = 0.0; g.turn = 0.0; g.dive = 0.0; g.power = 0.7; g.beat = 0.30; g.eye_open = 0.92; g.fins_open = 0.25; g.look_at_player = false; g.detail = 0; g.transform = Transform3D.IDENTITY; g.wet = 1.0; sea.position.y = 0.0
	match v:
		"shape": _stage(0, Vector3(-0.2, 0.75, -0.6), 2.2, 160.0, Color(0.75, 1, 0.95)); g.in_water = 1.0; g.water_color = Color(0.10, 0.66, 0.64); g.water_view = 0.0125; g.turn = 0.35; g.beat = 0.16; g.snap(); _look(Vector3(14, -30, 62), Vector3(-1, 1, -4), 52.0)
		"side": _stage(0, Vector3(-0.2, 0.75, -0.6), 2.2, 160.0, Color(0.75, 1, 0.95)); g.in_water = 1.0; g.water_color = Color(0.10, 0.66, 0.64); g.water_view = 0.012; g.beat = 0.05; g.snap(); _look(Vector3(74, -4, 18), Vector3(0, 0, -6), 44.0)
		"far": _stage(0, Vector3(-0.2, 0.75, -0.6), 2.2, 160.0, Color(0.75, 1, 0.95)); g.in_water = 1.0; g.water_color = Color(0.10, 0.66, 0.64); g.water_color = Color(0.01, 0.20, 0.24); g.water_view = 0.010; g.detail = 1; g.turn = -0.5; g.beat = 0.8; g.snap(); _look(Vector3(-40, 55, 60), Vector3(0, 0, -6), 44.0)
		"near": _stage(1, DAWN, 3.4, 90.0, Color(1.0, 0.72, 0.48)); g.position = Vector3(0, 9, 0); sea.position.y = 0.0; g.beat = 0.22; g.turn = 0.15; g.snap(); _look(Vector3(-15, 11.5, 27), Vector3(0.5, 9.3, 5), 46.0)
		"back": _stage(1, Vector3(-0.62, 0.35, -0.35), 3.4, 120.0, Color(1.0, 0.76, 0.54)); g.position = Vector3(0, 6, 0); g.beat = 0.95; g.snap(); _look(Vector3(17, 27, -30), Vector3(1, 6, -1), 50.0)
		"head": _stage(0, Vector3(0.5, 0.85, 0.35), 3.0, 60.0, Color(0.8, 1, 0.95)); g.in_water = 1.0; g.water_view = 0.02; g.fins_open = 0.9; g.glow = 0.25; g.snap(); _look(Vector3(11.5, 1.8, 21), Vector3(1.8, -0.2, 8.5), 44.0)
		"eye", "eye_half", "eye_shut": _stage(0, Vector3(0.65, 0.8, 0.25), 3.0, 30.0, Color(0.85, 1, 0.95)); g.in_water = 1.0; g.water_view = 0.02; g.glow = 0.3; g.look_at_player = true; g.look_target = Vector3(9.4, 0.9, 9.6); g.power = 0.0; g.eye_open = 0.92 if v == "eye" else 0.45 if v == "eye_half" else 0.0; g.snap(); _look(Vector3(8.9, 0.75, 9.1), Vector3(5.45, 0.42, 7.85), 38.0)
		"breach": _stage(2, Vector3(-0.45, 0.62, -0.5), 3.6, 160.0); g.transform = Transform3D(Basis(Vector3.RIGHT, -0.62) * Basis(Vector3.BACK, 0.25), Vector3(0, 24, -6)); g.beat = 0.02; g.power = 0.9; g.dive = -0.3; g.fins_open = 0.7; g.glow = 0.5; g.snap(); _look(Vector3(9, 1.6, 30), Vector3(0, 24, -2), 82.0)
		"night": _stage(3, Vector3(0.4, 0.55, -0.6), 0.35, 120.0, Color(0.7, 0.82, 1)); sea.visible = false; g.position = Vector3(0, 6, 0); g.glow = 1.0; g.beat = 0.92; g.turn = -0.25; g._flow = 2.0; g.snap(); _look(Vector3(22, 34, 26), Vector3(0, 5, -3), 52.0)
		"belly": _stage(3, Vector3(0.4, 0.55, -0.6), 0.35, 120.0, Color(0.7, 0.82, 1)); sea.visible = false; g.glow = 1.0; g.beat = 0.35; g._flow = 2.6; g.snap(); _look(Vector3(8, -26, 24), Vector3(0, 0, -1), 60.0)
		"strip":
			_stage(0, Vector3(-0.2, 0.75, -0.6), 2.2, 160.0, Color(0.75, 1, 0.95)); g.in_water = 1.0; g.water_color = Color(0.10, 0.66, 0.64); g.water_view = 0.008; g.power = 1.0
			for i in 8: g.beat = i / 8.0; g.snap(); _look(Vector3(20, 10, 66), Vector3(0, 0, -4), 50.0); await _snap("strip%d" % i, 4)
			return
	await _snap(v)
