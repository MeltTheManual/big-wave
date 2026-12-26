extends Node3D
## Test scene of the ocean: simple sky, sun, a stand-in surfer. Arguments after "--" (besides those of core/shot.gd):
##   --at=1.5,48   times of the ride   --views=sim,side,back   at each time the game stops and each view is saved as shots/<out>_<time>_<view>.png   --q=0..3 quality  --debug=1..8  --frames=3 saves that many frames in a row (view sim)
var cam := Camera3D.new(); var dummy := Node3D.new(); var sun := DirectionalLight3D.new(); var times: Array = []; var views: PackedStringArray; var busy := false; var hold := false; var kept := Transform3D.IDENTITY; var view := "sim"

func _ready() -> void:
	if DisplayServer.get_name() != "headless": get_window().borderless = true; get_window().size = Vector2i(2560, 1440) if Shot.arg("big") != "" else Vector2i(1920, 1080)
	cam.far = 14000.0; cam.near = 0.1; cam.add_to_group("main_camera"); add_child(cam); cam.current = true
	var e := Environment.new(); var sky := Sky.new(); var pm := ShaderMaterial.new(); pm.shader = load("res://ocean/test_sky.gdshader"); sky.sky_material = pm; sky.radiance_size = Sky.RADIANCE_SIZE_512
	e.background_mode = Environment.BG_SKY; e.sky = sky; e.tonemap_mode = int(Shot.arg("tm", "4")); e.tonemap_agx_contrast = 1.5; e.tonemap_agx_white = 12.0; e.tonemap_exposure = float(Shot.arg("ev", "1.0")); e.glow_enabled = true; e.glow_intensity = 0.12; e.glow_bloom = 0.0; e.glow_hdr_threshold = 2.5; e.fog_enabled = true; e.fog_density = 0.00012; e.fog_aerial_perspective = 0.9; e.fog_sky_affect = 0.0
	var real := Shot.arg("sim") == "" and ResourceLoader.exists("res://world/world.tscn")
	if real: add_child((load("res://world/world.tscn") as PackedScene).instantiate())
	else: var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	sun.light_color = Color(1.0, 0.90, 0.75); sun.light_energy = 2.6; sun.light_angular_distance = 0.5; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 120.0; sun.visible = not real; add_child(sun); sun.look_at_from_position(Sim.SUN_DIR * 10.0, Vector3.ZERO)
	if not real: RenderingServer.global_shader_parameter_set(&"g_sun_color", Vector4(1.0, 0.9, 0.75, 2.6))
	_make_dummy()
	if real and ResourceLoader.exists("res://surfer/surfer.tscn") and Shot.arg("dummy") == "": dummy.visible = false; add_child((load("res://surfer/surfer.tscn") as PackedScene).instantiate())
	var o: Node = (load("res://ocean/ocean.tscn") as PackedScene).instantiate(); add_child(o); await get_tree().process_frame; await get_tree().process_frame; if Shot.arg("q") != "": o.apply_quality(int(Shot.arg("q")))
	if Shot.arg("debug") != "": o._all("debug", int(Shot.arg("debug")))
	if Shot.arg("s3d") != "": get_viewport().scaling_3d_scale = float(Shot.arg("s3d"))
	for x in Shot.arg("off").split(",", false):
		match x:
			"near": o.mesh._near.layers = 0
			"white": o.mesh._nodes[5].layers = 0
			"water":
				for i in [0, 1, 2, 3, 4, 6]: o.mesh._nodes[i].layers = 0
				o.mesh._near.layers = 0
			"all": o.queue_free()
			"mirror": o.mirror.on = false
			"glow": e.glow_enabled = false
			"shadow": sun.shadow_enabled = false
	for a in Shot.arg("at").split(",", false): times.append(float(a))
	if Shot.arg("probe") != "":
		var pb := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(60, 0.3, 0.3); pb.mesh = bx; var pm2 := StandardMaterial3D.new(); pm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; pm2.albedo_color = Color(1, 0, 0, 0.8); pb.material_override = pm2; pb.name = "Probe"; add_child(pb)
	for a in Shot.arg("ab").split(",", false): ab.append(float(a))
	views = Shot.arg("views", "sim").split(",", false)
	var land := MeshInstance3D.new(); var bm := PrismMesh.new(); bm.size = Vector3(900, 140, 200); land.mesh = bm; var lm := StandardMaterial3D.new(); lm.albedo_color = Color(0.13, 0.17, 0.07); land.material_override = lm; land.name = "Land"; add_child(land); land.visible = not real

func _part(m: Mesh, at: Vector3, col: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; var s := StandardMaterial3D.new(); s.albedo_color = col; s.roughness = 0.45; i.material_override = s; i.position = at; i.rotation = rot; i.layers = 2; dummy.add_child(i); return i
func _caps(r: float, h: float) -> CapsuleMesh: var c := CapsuleMesh.new(); c.radius = r; c.height = h; return c
func _make_dummy() -> void:
	add_child(dummy); dummy.add_to_group("surfer"); var b := SphereMesh.new(); b.radius = 0.5; b.height = 1.0; _part(b, Vector3(0, 0.02, 0), Color(0.93, 0.92, 0.9)).scale = Vector3(0.49, 0.07, 1.9); var skin := Color(0.72, 0.45, 0.30)
	for k in 2: _part(_caps(0.14, 0.62), Vector3.ZERO, skin).name = "torso%d" % k
	_part(SphereMesh.new(), Vector3.ZERO, Color(0.8, 0.62, 0.35)).name = "head"; ($"." as Node3D).get_node(dummy.get_path()).get_node("head").scale = Vector3.ONE * 0.24
	for k in ["leg_l", "leg_r"]: _part(_caps(0.075, 0.85), Vector3.ZERO, skin).name = k
	for k in ["arm_l", "arm_r"]: _part(_caps(0.05, 0.62), Vector3.ZERO, skin).name = k
func _pose() -> void:
	var r := Sim.rider; dummy.global_transform = Transform3D(r.basis, r.pos); var s := r.sit; var g := func(n: String, p: Vector3, a: Vector3) -> void: var x: Node3D = dummy.get_node(n); x.position = p; x.rotation = a
	g.call("torso0", Vector3(-0.07, lerpf(0.95, 0.36, s), -0.1), Vector3(0.35 * (1.0 - s), 0, 0)); g.call("torso1", Vector3(0.07, lerpf(0.95, 0.36, s), -0.1), Vector3(0.35 * (1.0 - s), 0, 0)); g.call("head", Vector3(0, lerpf(1.42, 0.84, s), lerpf(0.1, -0.1, s)), Vector3.ZERO)
	g.call("leg_l", Vector3(0.05, 0.4, 0.3).lerp(Vector3(0.30, -0.16, 0.12), s), Vector3(-0.35, 0, 0.1).lerp(Vector3(-0.35, 0, 0.5), s)); g.call("leg_r", Vector3(-0.05, 0.4, -0.35).lerp(Vector3(-0.30, -0.16, 0.12), s), Vector3(0.35, 0, -0.1).lerp(Vector3(-0.35, 0, -0.5), s))
	g.call("arm_l", Vector3(0.36, lerpf(1.1, 0.42, s), 0.0), Vector3(0, 0, lerpf(1.2, 0.3, s))); g.call("arm_r", Vector3(-0.36, lerpf(1.1, 0.42, s), 0.0), Vector3(0, 0, lerpf(-1.2, -0.3, s)))

## Views are placed from the rider. px = the wave runs along x, +z is the shore. dir = the way he looks along the crest.
func _set_view(v: String) -> void:
	var p := Sim.rider.pos; var d := signf(Sim.rider.vel.x) if absf(Sim.rider.vel.x) > 1.0 else 1.0; var at := func(o: Vector3, t: Vector3, f: float) -> void: cam.look_at_from_position(p * Vector3(1, 0, 1) + o, p * Vector3(1, 0, 1) + t); cam.fov = f
	match v:
		"sim": cam.global_transform = Sim.cam_transform; cam.fov = Sim.cam_fov_deg
		"side": at.call(Vector3(d * 26, 4, 14), Vector3(0, 4, 2), 60)           # in front of the wave, looks back at the tube
		"face": at.call(Vector3(0, 3, 30), Vector3(-d * 10, 5, 0), 60)
		"back": at.call(Vector3(d * 6, 13, -26), Vector3(-d * 8, 5, 2), 60)      # from behind, over the lip
		"white": at.call(Vector3(-d * 30, 4, 34), Vector3(-d * 45, 3, 0), 55)    # broken wave from 30 m
		"white2": at.call(Vector3(-d * 40, 2.5, 18), Vector3(-d * 60, 2.5, 2), 55)
		"high": at.call(Vector3(0, 60, 70), Vector3(0, 0, -30), 60)
		"top": at.call(Vector3(5, 60, 5), Vector3(0, 0, 0), 60)
		"shore": at.call(Vector3(0, 3, -12), Vector3(0, 2, 40), 60)              # away from the sun
		"sunny": at.call(Vector3(5, 2.4, 6), Vector3(-9, 0.6, -14), 60)
		"close": at.call(Vector3(2.0, 1.0, 2.4), Vector3(0, 0.0, 0), 50)
		"near": at.call(Vector3(1.2, 1.5, 1.6), Vector3(-1, -0.1, -1), 50)
		"below": at.call(Vector3(3, -2.0, 5), Vector3(0, 1.5, 0), 70)
		"far": at.call(Vector3(0, 6, 60), Vector3(-20, 3, -60), 50)
		"lip2": at.call(Vector3(d * 24, 6, 8), Vector3(d * 21, 9, 0), 40)
		"lip3": at.call(Vector3(d * 16, 9, 12), Vector3(d * 10, 8, 3), 40)
		# close views, 1.5 m from the water
		"rest1": at.call(Vector3(1.3, 0.75, 1.3), Vector3(0.1, 0.1, 0), 50)
		"tail1": at.call(Vector3(-signf(d) * 2.6, 1.1, 1.6), Vector3(-signf(d) * 0.8, 0.0, 0.0), 50)
		"rail": var bs := Sim.rider.basis; var sd := bs.x * (1.0 if bs.x.z > 0.0 else -1.0); cam.look_at_from_position(p + sd * 2.3 + bs.y * 0.7 - bs.z * 0.6, p + bs.y * 0.2 + bs.z * 0.1); cam.fov = 45.0
		"front": cam.look_at_from_position(p + Sim.rider.basis.z * 2.3 + Vector3(0.5, 1.1, 0.5), p + Vector3(0, 0.3, 0)); cam.fov = 45.0
		"foam1": _low(Vector2(-d * 34.0, 15.5), Vector2(-d * 36.0, 12.5), 1.3)
		"foam2": _low(Vector2(-d * 60.0, -14.0), Vector2(-d * 63.0, -18.0), 1.6)
		"lip1": _tip(d * 5.0, 2.2, d)
		"white5": at.call(Vector3(-d * 36, 2.0, 15.5), Vector3(-d * 40, 2.6, 8), 55)
		"over": at.call(Vector3(-d * 34, 11.5, -7), Vector3(-d * 48, 5.0, 5), 60)       # like the camera in a fall: above and behind the broken wave
		"over2": at.call(Vector3(-d * 60, 9.0, -12), Vector3(-d * 84, 2.5, 3), 60)
		"ball": at.call(Vector3(-d * 4, 1.2, 1.5), Vector3(-d * 24, 3.0, 1.0), 60)
		"white1": at.call(Vector3(-d * 34, 3.0, 19), Vector3(-d * 40, 3.0, 8), 50)
		"turn": at.call(Vector3(-d * 7, 5, 9), Vector3(d * 1, 0, 0), 55)
		"lip": at.call(Vector3(d * 7, 7, 9), Vector3(-d * 6, 6, 3), 60)

## --prof=2: GPU time of each step of the engine (lowest value of many frames, so other programs on the card disturb less)
var _prof := {}
func _profile() -> void:
	var rd := RenderingServer.get_rendering_device(); var n := rd.get_captured_timestamps_count(); var d := {}
	for i in n - 1:
		var k := rd.get_captured_timestamp_name(i); d[k] = d.get(k, 0.0) + (rd.get_captured_timestamp_gpu_time(i + 1) - rd.get_captured_timestamp_gpu_time(i)) / 1e6
	d["viewport"] = RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()); var oc := get_tree().get_first_node_in_group("ocean"); d["ocean script cpu"] = oc.cpu_ms if oc else 0.0
	for k in d: if not _prof.has(k): _prof[k] = []
	for k in d: _prof[k].append(d[k])
	if Engine.get_frames_drawn() < 80: RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
func _prof_out() -> void:
	for k in _prof: var a: Array = _prof[k]; a.sort(); if a[a.size() / 10] > 0.03: print("PROF %6.2f ms (low) %6.2f (median)  %s" % [a[a.size() / 10], a[a.size() / 2], k])
	get_tree().quit()

## camera h metres above the water at a place relative to the rider (the shader-side wave model is not on the CPU, so look at the picture)
func _low(a: Vector2, b: Vector2, h: float) -> void: var p := Sim.rider.pos; cam.look_at_from_position(Vector3(p.x + a.x, h, p.z + a.y), Vector3(p.x + b.x, 0.0, p.z + b.y)); cam.fov = 50.0
func _tip(x: float, back: float, d: float) -> void: var p := Sim.rider.pos; cam.look_at_from_position(Vector3(p.x + x, p.y + 3.4, p.z + 6.5 + back), Vector3(p.x + x - d * 2.0, p.y + 4.0, p.z + 5.0)); cam.fov = 50.0

## --parts=48 --q=0: GPU ms of the parts of the ocean: the whole, then the whole without one part, in turns
func _parts() -> void:
	var o: Node = get_tree().get_first_node_in_group("ocean"); var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true); Sim.paused = true; var r := {}; var sets := {"nothing": [], "all": [0, 1, 2, 3, 4, 5, 6, 7], "no near": [0, 1, 2, 3, 4, 5, 6], "no white": [0, 1, 2, 3, 4, 6, 7], "no rows0-1": [2, 3, 4, 5, 6, 7], "no rows2-4": [0, 1, 4, 5, 7], "no far strips": [0, 1, 2, 3, 5, 6, 7], "only near": [7], "only white": [5]}
	for round in 12:
		for k: String in sets:
			for i in 7: o.mesh._nodes[i].layers = 4 if i in sets[k] else 0
			o.mesh._near.layers = 4 if 7 in sets[k] else 0
			for i in 8:
				await get_tree().process_frame
				if i > 3: if not r.has(k): r[k] = []
				if i > 3: r[k].append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	for k: String in r: var a: Array = r[k]; a.sort(); print("PART %-14s low %.2f med %.2f" % [k, a[a.size() / 10], a[a.size() / 2]])
	for i in 7: o.mesh._nodes[i].layers = 4
	o.mesh._near.layers = 4; var sh := [o.m_water.shader, o.m_near.shader]; var vars := {"as it is": [sh[0], sh[1]]}; r.clear()
	for d: String in ["NO_SCREEN", "FLAT", "FLAT\n#define NO_SCREEN"]:
		var two := []
		for x: Shader in sh: var y := Shader.new(); y.code = x.code.replace("#include \"res://core", "#define " + d + "\n#include \"res://core"); two.append(y)
		vars[d.replace("\n#define", " +")] = two
	for round in 8:
		for v: String in vars:
			o.m_water.shader = vars[v][0]; o.m_near.shader = vars[v][1]
			for i in 14:
				await get_tree().process_frame
				if i > 7: if not r.has(v): r[v] = []
				if i > 7: r[v].append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	for v: String in r: var a: Array = r[v]; a.sort(); print("PART shader %-18s low %.2f med %.2f" % [v, a[a.size() / 10], a[a.size() / 2]])
	print("PART patches ", o.mesh._n); get_tree().quit()

## --ab=1.5,48: at each time the game stops; GPU ms of the same picture without the ocean (off) and with quality 0..3, in turns, so that clock and other programs hit all alike
func _ab(t: float) -> void:
	var o: Node = get_tree().get_first_node_in_group("ocean"); for q in 4: var t0 := Time.get_ticks_msec(); o.apply_quality(q); print("AB set quality ", q, ": ", Time.get_ticks_msec() - t0, " ms"); await get_tree().process_frame; await get_tree().process_frame
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true); Sim.paused = true; var r := {}
	for round in 9:
		for q in [-1, 0, 1, 2, 3]:
			for n: Node3D in o.mesh._nodes: n.layers = 4 if q >= 0 else 0
			o.mesh._near.layers = 4 if q >= 0 else 0; if q >= 0: o.apply_quality(q)
			for i in 9:
				await get_tree().process_frame
				if i > 3: if not r.has(q): r[q] = []
				if i > 3: r[q].append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	var line := "AB %s:" % t
	for q in r: var a: Array = r[q]; a.sort(); line += "  %s low %.2f med %.2f" % ["off" if q < 0 else "q%d" % q, a[a.size() / 10], a[a.size() / 2]]
	o.apply_quality(2); await get_tree().process_frame; await get_tree().process_frame; var vn := [33 * 481, 33 * 241, 33 * 121, 33 * 61, 33 * 57, 33 * 73, 33 * 31]; var tot := 0
	for i in 7: tot += o.mesh._n[i] * vn[i]
	print("AB patches ", o.mesh._n, " vertices k ", tot / 1000)
	print(line); o.apply_quality(2); Sim.paused = false; busy = false; if ab.is_empty(): get_tree().quit()

var ab: Array = []
func _process(_d: float) -> void:
	if Shot.arg("parts") != "" and not busy and get_tree().get_frame() > 45 and Sim._clock >= float(Shot.arg("parts")): busy = true; _parts()
	if ab.size() and not busy and get_tree().get_frame() > 45 and Sim._clock >= ab[0]: busy = true; _ab(ab.pop_front())
	if Shot.arg("prof") != "":
		if Engine.get_frames_drawn() > 60: _profile()
		if Time.get_ticks_msec() > 5000 + 1000 * float(Shot.arg("prof")): _prof_out()
	if not busy and hold: cam.global_transform = kept; cam.fov = 60.0
	elif not busy: view = "sim"; _set_view("sim")
	if has_node("Probe"): $Probe.position = Sim.rider.pos + Vector3(0, -1.0, 0)
	_pose(); if has_node("Land"): $Land.global_position = Vector3(cam.global_position.x * 0.9 + 250, 30, Sim.zone + 520)
	if times.size() and not busy and Sim.time >= 0.0 and Sim._clock >= times[0] and get_tree().get_frame() > 20: busy = true; _shoot(times.pop_front())

func _shoot(t: float) -> void:
	Sim.paused = true; var n := int(Shot.arg("frames", "0"))
	for v in views:
		_set_view(v); for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; _save("%s_%s" % [str(t), v])
	if n:
		hold = Shot.arg("hold") != ""; kept = cam.global_transform
		Sim.paused = false; busy = false
		for i in n: await get_tree().process_frame; await RenderingServer.frame_post_draw; _save("%s_f%02d" % [str(t), i])
	Sim.paused = false; busy = false
	if times.is_empty(): get_tree().quit()
func _save(n: String) -> void: var p := "res://%s_%s.png" % [Shot.arg("out", "shots/ocean"), n]; get_viewport().get_texture().get_image().save_png(p); print("wrote ", p)
