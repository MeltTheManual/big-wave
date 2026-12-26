extends Node3D
## --perf=6 : only speed, at a true 1920x1080.   Look tests in the joined scene: stops the game at each moment and takes the same frame with other settings of light and picture.
## --times=drive@2.5,auto@13 --looks=base,a,b   (LOOKS below)   --out=shots/world/look
var LOOKS := {
	"base": {},
	"a": {"tonemap_exposure": 0.9, "tonemap_agx_white": 16.0, "tonemap_agx_contrast": 1.5, "glow_intensity": 0.12, "glow_hdr_threshold": 3.0, "glow_hdr_luminance_cap": 8.0, "adjustment_saturation": 1.2},
	"b": {"tonemap_exposure": 0.8, "tonemap_agx_white": 16.0, "tonemap_agx_contrast": 1.7, "glow_intensity": 0.10, "glow_hdr_threshold": 4.0, "glow_hdr_luminance_cap": 7.0, "adjustment_saturation": 1.3},
	"c": {"tonemap_mode": 3, "tonemap_exposure": 0.75, "tonemap_white": 9.0, "glow_intensity": 0.12, "glow_hdr_threshold": 3.0, "glow_hdr_luminance_cap": 8.0, "adjustment_saturation": 1.0},
	"noglow": {"glow_enabled": false},
	"oldshadow": {"_shadow": [4096, 8.4, 21.6, 54.0]},
	"mid": {"_shadow": [4096, 4.8, 12.5, 40.0]},
	"waves": {"_surf": 1}, "sheet": {"_surf": 2}, "all": {"_surf": 0},
	"oldlight": {"_sea": 0.0},
	"hard": {"_soft": [0.5, 1.0]},
	"soft": {"_soft": [0.5, 2.2]},
}
var _world: Node3D
func _ready() -> void:
	# Windows makes the window smaller than --resolution on a small screen: draw at the true size and let the window scale it
	var win := get_window(); win.content_scale_size = Vector2i(int(Shot.arg("w", "1920")), int(Shot.arg("h", "1080"))); win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT; win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	process_priority = -50; $Camera.add_to_group("main_camera")
	for m: String in Shot.arg("only", "world,ocean,surfer,fx").split(","): var n: Node = load("res://%s/%s.tscn" % [m, m]).instantiate(); add_child(n); if m == "world": _world = n
	for c in get_children(): if c.has_method(&"apply_quality"): c.call_deferred(&"apply_quality", int(Shot.arg("quality", "2")))
	if Shot.arg("ab") != "": _ab(); return
	if Shot.arg("balls") != "": _balls()
	if Shot.arg("change") != "": _change(); return
	if Shot.arg("abworld") != "": _abworld(); return
	if float(Shot.arg("perf", "0")) <= 0.0: _run()
	else: print("SIZE ", get_viewport().get_visible_rect().size, " texture ", get_viewport().get_texture().get_size())
func _soft(v: Array) -> void: var sun: DirectionalLight3D = _world.get_node("Sun"); sun.light_angular_distance = v[0]; sun.shadow_blur = v[1]
func _shadow(v: Array) -> void:
	var sun: DirectionalLight3D = _world.get_node("Sun"); var m := sun.directional_shadow_max_distance; RenderingServer.directional_shadow_atlas_set_size(v[0], true); sun.directional_shadow_split_1 = v[1] / m; sun.directional_shadow_split_2 = v[2] / m; sun.directional_shadow_split_3 = v[3] / m
func _process(_d: float) -> void:
	if Shot.arg("view") != "":   # --view=x,y,z,tx,ty,tz : from a place relative to the rider, as in main.gd
		var q := Shot.arg("view").split_floats(","); $Camera.look_at_from_position(Sim.rider.pos + Vector3(q[0], q[1], q[2]), Sim.rider.pos + Vector3(q[3], q[4], q[5])); $Camera.fov = float(Shot.arg("fov", "40"))
	else: $Camera.global_transform = Sim.cam_transform; $Camera.fov = Sim.cam_fov_deg
func _run() -> void:
	await _tint()
	var env: Environment = _world.get_node("Env").environment; var ride := Shot.arg("ride", "auto")
	for w in Shot.arg("times", "drive@2.5").split(","):
		var p := w.split("@"); if p[0] != ride: ride = p[0]; Sim.load_mock(ride)
		Sim.seek(maxf(float(p[1]) - 1.0, 0.0)); Sim.paused = false
		for i in 60: await get_tree().process_frame
		if Shot.arg("seq") != "":   # --seq=20 : neighbouring frames while the game runs, to look for flicker
			for i in int(Shot.arg("seq")): await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://%s_%s_%02d.png" % [Shot.arg("out", "shots/world/seq/j"), w.replace("@", "_"), i])
			continue
		Sim.paused = true
		for l in Shot.arg("looks", "base").split(","):
			var old := {}
			for k: String in LOOKS[l]:
				if k == "_shadow": _shadow(LOOKS[l][k])
				elif k == "_surf": (_world.coast.get_node("Surf") as MeshInstance3D).material_override.set_shader_parameter(&"only", LOOKS[l][k])
				elif k == "_soft": _soft(LOOKS[l][k])
				elif k == "_sea": _world.sky_mat.set_shader_parameter(&"sea_light", LOOKS[l][k])
				else: old[k] = env.get(k); env.set(k, LOOKS[l][k])
			for i in 12: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://%s_%s_%s.png" % [Shot.arg("out", "shots/world/look"), w.replace("@", "_"), l])
			for k: String in old: env.set(k, old[k])
			_world.sky_mat.set_shader_parameter(&"sea_light", 1.4); _soft([0.0, 1.8]); _world.apply_quality(int(Shot.arg("quality", "2")))
	get_tree().quit()

## --ab=1 : GPU time of shadow settings, taken in turns in one process (atlas, split 1, 2, 3 in m), so other work on the card hits all of them alike
func _ab() -> void:
	var sets := {"before: splits 8.4/21.6/54, sun size 0.5": [4096, 8.4, 21.6, 54.0, 0.5, 1.0], "now: splits 4.8/12.5/40, soft filter": [4096, 4.8, 12.5, 40.0, 0.0, 1.8]}; var got := {}; var rid := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(rid, true); var sun: DirectionalLight3D = _world.get_node("Sun")
	for i in 120: await get_tree().process_frame
	for turn in 5:
		for k: String in sets:
			var v: Array = sets[k]; _soft([v[4], v[5]]); RenderingServer.directional_shadow_atlas_set_size(v[0], true); var m := sun.directional_shadow_max_distance; sun.directional_shadow_split_1 = v[1] / m; sun.directional_shadow_split_2 = v[2] / m; sun.directional_shadow_split_3 = v[3] / m
			Sim.seek(12.0); if not got.has(k): got[k] = []
			for i in 20: await get_tree().process_frame
			for i in 100: await get_tree().process_frame; pass
			for i in 100: await get_tree().process_frame; got[k].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	for k: String in got: var l: Array = got[k]; l.sort(); print("AB ", k, "  gpu median %.2f ms, 90%% %.2f" % [l[l.size() / 2], l[l.size() * 9 / 10]])
	get_tree().quit()

## --abworld=1 : the land of now and of --next=1 in one process, shown in turns: GPU time, minimum and median
func _abworld() -> void:
	Shot._args["next"] = "1"; var w2: Node3D = load("res://world/world.tscn").instantiate(); add_child(w2); w2.apply_quality(2); w2.get_node("Env").queue_free(); w2.get_node("Sun").visible = false; w2.get_node("Life").visible = false; w2.far_sea.visible = false
	var rid := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(rid, true); var got := [[], []]
	for i in 60: await get_tree().process_frame
	Sim.paused = true
	for turn in 40:
		for k in 2:
			_world.coast.visible = k == 0; w2.coast.visible = k == 1
			for i in 6: await get_tree().process_frame
			for i in 12: await get_tree().process_frame; got[k].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	for k in 2: var l: Array = got[k]; l.sort(); print("ABWORLD ", ["old", "new"][k], "  min %.2f  10%% %.2f  median %.2f ms" % [l[0], l[l.size() / 10], l[l.size() / 2]])
	get_tree().quit()

## the ocean with the tint of the mood, until ocean/ has it itself. Waits until the ocean has read its first sky
func _tint() -> void:
	var o := get_tree().get_first_node_in_group("ocean"); if o == null: return
	for i in 48: await get_tree().process_frame
	var t: Node = load("res://world/test_tint.gd").new(); add_child(t); t.start(o); t.set_mood(_world.mood)

## --balls=1 : an orange ball (hurts) and a teal shot (helps) near the rider: are they easy to see in this mood?
func _balls() -> void:
	for i in 6:
		var m := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.2; sm.height = 0.4; m.mesh = sm; var q := StandardMaterial3D.new(); q.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; q.albedo_color = Color(1.0, 0.27, 0.035) if i % 2 == 0 else Color(0.06, 0.95, 0.75); q.albedo_color *= 1.7; m.material_override = q; m.name = "Ball%d" % i; add_child(m)
	get_tree().process_frame.connect(func() -> void:
		for i in 6: (get_node("Ball%d" % i) as Node3D).global_position = Sim.rider.pos + [Vector3(-4, 1.4, 3), Vector3(-5, 1.2, 1.5), Vector3(4, 1.2, 4), Vector3(5, 1.6, 2), Vector3(-8, 2.2, 5), Vector3(-9, 1.5, 3)][i])
## --change=sunset,noon --seconds=8 : a change while he rides: longest frame, CPU time of world, video memory, pictures at 25, 50, 75 %
func _change() -> void:
	await _tint(); for i in 60: await get_tree().process_frame
	if Shot.arg("warm") != "":      # as in the real game: the night shaders of the ocean are drawn once before play
		var o: Node = get_tree().get_first_node_in_group("ocean")
		for v: float in [0.5, 0.0]: o.set("night_glow", v); for i in 40: await get_tree().process_frame
	var sec := float(Shot.arg("seconds", "8")); var vm := func() -> int: return int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)
	for n in Shot.arg("change").split(","):
		var quiet: Array[float] = []; var ms: Array[float] = []; var where: Array[String] = []; var cpu := 0.0; var v0: int = vm.call(); var last := Time.get_ticks_usec()
		for i in 240: await get_tree().process_frame; quiet.append((Time.get_ticks_usec() - last) / 1000.0); last = Time.get_ticks_usec()
		_world.prepare_mood(StringName(n)); for i in 120: await get_tree().process_frame; ms.append((Time.get_ticks_usec() - last) / 1000.0); where.append("k %.2f ride %.1f s" % [_world.mood.k, Sim.time]); last = Time.get_ticks_usec()
		var t := Time.get_ticks_usec(); _world.apply_mood(StringName(n), sec); cpu = (Time.get_ticks_usec() - t) / 1000.0; var top: int = 0; var pics := [0.25, 0.5, 0.75]
		await get_tree().process_frame
		while _world.mood.k < 1.0 or _world.mood.name != StringName(n):
			await get_tree().process_frame; ms.append((Time.get_ticks_usec() - last) / 1000.0); where.append("k %.2f ride %.1f s" % [_world.mood.k, Sim.time]); last = Time.get_ticks_usec(); top = maxi(top, vm.call())
			if Shot.arg("pics") != "" and pics.size() and _world.mood.k >= pics[0]: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/world/moods/change_%s_%d.png" % [n, int(pics.pop_front() * 100)]); last = Time.get_ticks_usec()
		for i in 60: await get_tree().process_frame; ms.append((Time.get_ticks_usec() - last) / 1000.0); where.append("k %.2f ride %.1f s" % [_world.mood.k, Sim.time]); last = Time.get_ticks_usec()
		var far := []      # the long frames: which one, how far the change was, second of the ride
		for i in where.size(): if ms[i] > 14.0: far.append("%d: %.0f ms %s" % [i, ms[i], where[i]])
		print("LONG ", n, " ", far); quiet.sort(); ms.sort(); print("CHANGE %s: apply %.1f ms | frame before: median %.1f, 99%% %.1f, longest %.1f | in the change: median %.1f, 99%% %.1f, longest %.1f ms | video memory %d, top %d, after %d MB" % [n, cpu, quiet[120], quiet[-3], quiet[-1], ms[ms.size() / 2], ms[int(ms.size() * 0.99)], ms[-1], v0, top, vm.call()])
	get_tree().quit()
