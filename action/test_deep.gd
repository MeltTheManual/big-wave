extends "players.gd"
## TEST DEEP - "up" held in the tube: how long before the fall does the warning come, and is one key enough to be safe? python tools/run.py --timeout=25 godot --headless --quit-after 5 res://action/test_deep.tscn
func _ready() -> void:
	Sim.set_process(false); Sim._alone = true; var out: Array = []
	A = (load("res://action/action.tscn") as PackedScene).instantiate(); A.auto = true; add_child(A); A.set_process(false); A.set_mode(&"told")
	var warned := [-1.0]; A.say.connect(func(t: String, _k: StringName, _s: float, _l: bool) -> void: if t.begins_with("Too deep") and warned[0] < 0.0: warned[0] = Sim.time)
	for hr: Array in [[1, 99.0], [1, 0.3], [1, 0.7], [1, 1.0], [1, 1.3], [1, -0.7], [1, -1.2], [0, 99.0], [0, 0.3], [0, 0.7], [0, -0.5]]:      # help of the sea (0 = Heat), then: 99 = he never lets go; 0.7 = he lets go 0.7 s after the words; -0.7 = 0.7 s after the words he presses the other key
		var help: int = hr[0]; var react: float = hr[1]
		for sd: int in [7, 11, 23]:
			Sim.native.setup(sd, false, false, "free"); Sim.native.take_events(); Sim._read_state(); A.restart(); A.mode = &"told"; Sim.assist = 1; warned[0] = -1.0; var t0: float = Sim.time; var asked := false; var went := -1.0; var fell := -1.0; Sim.waves.request(6.0, 9.0, 1, 60.0, [])
			while Sim.time - t0 < 60.0 and fell < 0.0:
				var r = Sim.rider; keys = 1; var up: int = 4 if A.up_key() == "A" else 8; A.turn_key = 0.0
				if not asked and A.on_wave and r.H > 6.0 and Sim.waves.left > 20.0 and A.wave_time > 3.0: asked = Sim.waves.tube(12.0)
				if r.mode == &"tube":
					if went < 0.0: went = Sim.time; A.mode = &"told" if help == 1 else &"free"; Sim.assist = help      # he takes the wave with help, then the help ends
					if warned[0] < 0.0 or Sim.time - warned[0] < absf(react): keys |= up; A.turn_key = -1.0 if up == 4 else 1.0
					elif react < 0.0 and Sim.time - warned[0] < absf(react) + 1.0: keys |= 12 - up      # one second
				elif went > 0.0 and r.mode == &"ride" and Sim.time - went > 3.0: break
				Sim.native.step(1.0 / 60.0, keys, 0.0); Sim._read_state(); Sim._send_events(); A.tick(Sim.dt); if Sim.rider.mode == &"wipeout" and went > 0.0: fell = Sim.time
			out.append("assist %d, react %.1f s, seed %d: in the tube at %.1f, warned after %.1f s, %s" % [help, react, sd, went - t0, warned[0] - went, "FALL %.2f s after the words, reason %s" % [fell - warned[0], Sim.rider.fall.get("reason", "?")] if fell > 0.0 else "no fall"])
	for l: String in out: print("DEEP ", l)
	get_tree().quit()
