extends Node
## Longest picture at each cue: giant in, giant out, night in, night out. --moods=noon,sunset,...  --pin=1: with ocean.prepare(true, true)
var cam: Camera3D; var w: Node; var o: Node; var last := 0; var ms: Array[float] = []; var rec := false
func _ready() -> void:
	cam = Camera3D.new(); add_child(cam); cam.current = true; cam.add_to_group("main_camera"); process_priority = -50
	for m: String in ["world", "ocean", "surfer", "fx"]: add_child(load("res://%s/%s.tscn" % [m, m]).instantiate())
	w = get_child(1); o = get_child(2)
	for c in get_children(): if c.has_method(&"apply_quality"): c.call(&"apply_quality", int(Shot.arg("quality", "2")))
	await o.warm_up()
	for c in get_children(): if c != o and c.has_method(&"warm_up"): await c.call(&"warm_up")
	if Shot.arg("pin") != "": await o.prepare(true, true)
	Sim.load_mock("auto"); Sim.seek(12.0); await _wait(3.0)
	for m in Shot.arg("moods", "noon").split(","):
		w.prepare_mood(StringName(m)); await _wait(1.0); w.apply_mood(StringName(m), 0.0); await _wait(2.0); await _cue(m + " nothing", func() -> void: pass, 4.0)
		await _cue(m + " giant in", func() -> void: o.giant.appear(&"wall", 0, 12.0, 0.9), 4.0)
		await _cue(m + " giant out", func() -> void: o.giant.leave(), 5.0)
		if m != "night":
			w.prepare_mood(&"night"); await _wait(2.0); await _cue(m + " night in", func() -> void: w.apply_mood(&"night", 3.0), 4.0)
			w.prepare_mood(StringName(m)); await _wait(1.0); await _cue(m + " night out", func() -> void: w.apply_mood(StringName(m), 3.0), 4.0)
	get_tree().quit()
func _wait(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0: await get_tree().process_frame
func _cue(name_: String, f: Callable, s: float) -> void:
	if Sim.time > 40.0: Sim.seek(12.0); await _wait(1.0)
	ms.clear(); rec = true; f.call(); await _wait(s); rec = false; var a := ms.duplicate(); a.sort(); var far := []
	for i in ms.size(): if ms[i] > 16.0: far.append("%d:%.0f" % [i, ms[i]])
	print("CUE %-20s median %.1f  longest %.1f  second %.1f   frames over 16 ms: %s" % [name_, a[a.size() / 2], a[-1], a[-2], str(far.slice(0, 12))])
func _process(_d: float) -> void:
	var n := Time.get_ticks_usec(); if rec: ms.append((n - last) / 1000.0)
	last = n; cam.global_transform = Sim.cam_transform; cam.fov = Sim.cam_fov_deg
