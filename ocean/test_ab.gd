extends Node
## Old and new water in the same stopped moment.  --mood=sunset --times=drive@3,auto@12 --vars=,_t [--ab_view=x,y,z,tx,ty,tz --fov=50] [--g=1: version with giant] --out=shots/ocean/ab   [--gpu=1: time of the graphics card, in turns] [--strip=6: pictures in movement, new only]
var cam: Camera3D; var o: Node; var V: Array = []; var sh := {}; var up_: Array = []
func _ready() -> void:
	cam = Camera3D.new(); add_child(cam); cam.current = true; cam.add_to_group("main_camera"); process_priority = -50
	if Shot.arg("ab_view") != "": V = Array(Shot.arg("ab_view").split_floats(","))
	for m: String in ["world", "ocean", "surfer", "fx"]: add_child(load("res://%s/%s.tscn" % [m, m]).instantiate())
	o = get_child(2)
	for c in get_children(): if c.has_method(&"apply_quality"): c.call(&"apply_quality", int(Shot.arg("quality", "2")))
	await o.warm_up()
	if Shot.arg("g") != "": await o.prepare(true, true)
	var g := "_g" if o.with_giant else ""; var q := int(Shot.arg("quality", "2")); var vars := Shot.arg("vars", ",_t").split(",")
	for v in vars: sh[v] = [load("res://ocean/water_far%s%s_q%d.gdshader" % [g, v, q]), load("res://ocean/water_near%s%s_q%d.gdshader" % [g, v, q]), load("res://ocean/white%s.gdshader" % v)]
	if Shot.arg("fall") != "":          # live fall: times after --fall, needs --mode=free --bot=1 --seed=7
		var f := float(Shot.arg("fall")); _use(vars[-1])
		for w in Shot.arg("times").split(","):
			while Sim.time < f + float(w): await get_tree().process_frame
			await _pic("fall_%s%s" % [w, vars[-1]])
		get_tree().quit(); return
	var ride := ""; var n := 0
	for w in Shot.arg("times", "drive@3").split(","):
		var p := w.split("@"); if p[0] != ride: ride = p[0]; Sim.load_mock(ride)
		Sim.seek(maxf(float(p[1]) - 1.5, 0.0)); Sim.paused = false; _use(vars[-1]); await _frames(90)
		if Shot.arg("strip") != "":
			for i in int(Shot.arg("strip")): await _pic("%s_%s_s%02d" % [Shot.arg("mood", "noon"), w.replace("@", "_"), i]); await _frames(int(Shot.arg("step", "6")))
			continue
		Sim.paused = true
		if Shot.arg("gpu") != "": await _gpu(vars, w); continue
		for v in vars: _use(v); await _frames(8); await _pic("%s_%s%s" % [Shot.arg("mood", "noon"), w.replace("@", "_"), v if v != "" else "_a"])
	get_tree().quit()
func _use(v: String) -> void:
	o._all("debug", int(Shot.arg("odebug", "0"))); o.m_water.shader = sh[v][0]; o.m_near.shader = sh[v][1]; o.m_white.shader = sh[v][2]
func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame
func _pic(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("res://%s_%s.jpg" % [Shot.arg("out", "shots/ocean/ab"), n], 0.92)
func _gpu(vars: PackedStringArray, w: String) -> void:
	var rid := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(rid, true); var got := {}
	for turn in 6:
		for v in vars:
			_use(v); await _frames(20); if not got.has(v): got[v] = []
			for i in 40: await get_tree().process_frame; got[v].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	for v: String in got: var l: Array = got[v]; l.sort(); print("GPU %s %s  median %.2f  10%% %.2f ms" % [w, v if v != "" else "old", l[l.size() / 2], l[l.size() / 10]])
func _process(_d: float) -> void:
	if Shot.arg("spots") != "" and o and o.ready_to_draw:
		var r := Sim.rider; var s := signf(r.vel.x) if absf(r.vel.x) > 1.0 else 1.0; var l: Array = []
		for i in 2: var f: Dictionary = Sim.face_point([7.0, 3.0][i], [0.66, 0.25][i]); l.append([r.pos + Vector3(s * [27.0, 45.0][i], 3.0, [14.0, 21.0][i]), f.pos if not f.is_empty() else r.pos + Vector3(s * [7.0, 2.0][i], [3.0, 0.5][i], [-3.0, 1.0][i]), 2.2, float(Shot.arg("spots"))])
		o.spots = l
	if V.size() == 6: var p := Sim.rider.pos + Vector3(V[0], V[1], V[2]); cam.look_at_from_position(p, Sim.rider.pos + Vector3(V[3], V[4], V[5])); cam.fov = float(Shot.arg("fov", "50"))
	else: cam.global_transform = Sim.cam_transform; cam.fov = Sim.cam_fov_deg
