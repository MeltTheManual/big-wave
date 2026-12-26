extends Node3D
## Plays a recorded ride with sound only, records the Master bus and measures the time of audio.gd.
##   python tools/run.py --timeout=120 godot --headless res://audio/test_audio.tscn -- --ride=auto --rec=70 --name=auto
## Writes audio/src/work/rec_<name>.wav and .csv (the curves, 20 lines per second). More: --solo=wave_near,Sea (only these loops or buses), --case=pause|slow|ui|title|mute, --music=0
var _a: Node
var _rec: AudioEffectRecord
var _cap := AudioEffectCapture.new()    ## counts the samples, so each line of the table knows its place in the recording
var _drop := 0
var _t := 0.0
var _left := 0.0
var _csv: Array[String] = []
var _us: Array[float] = []
var _load_ms := 0.0
var _next := 0.0
var _case := ""
var _done := 0
var _stems := {}
var _said := 0

func _ready() -> void:
	if DisplayServer.get_name() != "headless": get_window().size = Vector2i(128, 72)
	if Shot.arg("action") != "":     # a fight with a test player: --action=1 --player=both|shoot|lazy --seed=7
		Sim._alone = true; add_child((load("res://action/action.tscn") as PackedScene).instantiate()); Sim.start(&"free")
	if Shot.arg("story") != "": add_child((load("res://%s/%s.tscn" % [Shot.arg("tree", "story"), Shot.arg("tree", "story")]) as PackedScene).instantiate())      # --only=x --story=red --cue=chase: the real story without a picture
	var t0 := Time.get_ticks_usec(); _a = (load("res://audio/%saudio.tscn" % ("stage/" if Shot.arg("stage") != "" else "")) as PackedScene).instantiate(); add_child(_a)
	if not _a.has_method("play_ui"): get_tree().quit(1); set_process(false); return
	_load_ms = (Time.get_ticks_usec() - t0) / 1000.0; _a.set_process(false)
	if _a._fight: _a._fight.logging = true
	if Shot.arg("chapter") != "": _a.music(StringName(Shot.arg("chapter")), -1.0)      # --chapter=red: its music, the tension follows the fight
	process_priority = 60; process_mode = Node.PROCESS_MODE_ALWAYS; _left = float(Shot.arg("rec", "20")); _case = Shot.arg("case", "")
	if Shot.arg("music") != "": _a.set_volume(&"Music", float(Shot.arg("music")))      # the game starts with 0.7
	var solo := Shot.arg("solo", "")
	if solo != "":
		for n: String in _a._loops:
			if not n in solo.split(","): _a._loops[n].gain = 0.0
		_a.set_volume(&"Music", 0.0)
		if not "shots" in solo: _a.ready_to_play = false
	if _case == "title": Sim.state = &"demo"; Sim.paused = false
	_rec = AudioEffectRecord.new(); _rec.format = AudioStreamWAV.FORMAT_16_BITS; _cap.buffer_length = 1.0; AudioServer.lock(); AudioServer.add_bus_effect(0, _rec); AudioServer.add_bus_effect(0, _cap); _rec.set_recording_active(true)
	if Shot.arg("stems") != "":                  # the parts of the mix, each before the fader of its bus; the table holds the faders
		for b: String in ["Music", "Warn", "Giant", "Fight", "Ship", "Hit"]: var i := AudioServer.get_bus_index(b); if i >= 0: var e := AudioEffectRecord.new(); e.format = AudioStreamWAV.FORMAT_16_BITS; AudioServer.add_bus_effect(i, e); e.set_recording_active(true); _stems[b] = e
	AudioServer.unlock()
	if _case == "seam": _a.ready_to_play = false
	_csv.append("t,audio,sim,mode,near,wash,far,dist,pan,speed,tube,air,under,carve,rate,calm,drive,gate,gMusic,gWarn,gGiant,gFight,gShip,gHit,cue,ship,events"); Sim.event.connect(func(n: StringName, _d: Dictionary) -> void: _ev.append(n))
	if _case == "seam": Sim.paused = true; _seams()
var _ev: Array[String] = []

## --case=seam: plays every loop and the music over its end, alone, one after the other.
func _seams() -> void:
	_a._bus_level(&"World", 1.0, 99.0); _a._bus_level(&"Music", 1.0, 99.0); _a._bus_level(&"Master", 1.0, 99.0)
	for n: String in _a._loops:
		var p: Node = _a._loops[n].node; p.pitch_scale = 1.0; p.stream_paused = false; p.volume_db = 0.0; _csv.append("%.3f,%.3f,0,%s,0,0,0,0,0,0,0,0,0,0,1,0,0,1,%s" % [_t, _drop / AudioServer.get_mix_rate(), "ride", n]); p.play(p.stream.get_length() - 1.0); await get_tree().create_timer(2.0).timeout; p.volume_db = -80.0; await get_tree().create_timer(0.2).timeout; p.stop()
	for i in 2: _a._sync.set_sync_stream_volume(0, 0.0 if i == 0 else -60.0); _a._sync.set_sync_stream_volume(1, 0.0 if i == 1 else -60.0); _csv.append("%.3f,%.3f,0,ride,0,0,0,0,0,0,0,0,0,0,1,0,0,1,music%d" % [_t, _drop / AudioServer.get_mix_rate(), i]); _a._music.play(102.35); await get_tree().create_timer(4.5).timeout
	_finish()

func _process(d: float) -> void:
	if _case == "seam": _t += d; _drop += _cap.get_frames_available(); _cap.clear_buffer(); return
	var t0 := Time.get_ticks_usec(); _a._process(d); _us.append(Time.get_ticks_usec() - t0); _t += d
	var got := _cap.get_frames_available(); _drop += got; _cap.clear_buffer()
	if _a._fight: _ev.append_array(_a._fight.log); _a._fight.log.clear()
	if _t > _next:
		_next += 0.05; var s: Object = _a.sense; _csv.append("%.3f,%.3f,%.3f,%s,%.3f,%.3f,%.3f,%.1f,%.2f,%.3f,%.3f,%.3f,%.1f,%.3f,%.2f,%.2f,%.2f,%.2f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%s,%.2f,%s" % [_t, _drop / AudioServer.get_mix_rate(), Sim._clock, Sim.rider.mode, s.near, s.wash, s.far, s.dist, s.pan, _a._speed, _a._tube, _a._air, _a._under, _a._carve, _a._rate, _a._calm, _a._drive, _a._gate, _fader("Music", false), _fader("Warn"), _fader("Giant"), _fader("Fight"), _fader("Ship"), _fader("Hit"), _cue_name(), _a._story._near if _a._story else 0.0, " ".join(_ev)]); _ev.clear()
	if Shot.arg("weak") != "" and _a._fight and _a._fight.A and _t > float(Shot.arg("weak")):      # --weak=16: after 16 s the Hound is nearly beaten, to hear its end
		for e in _a._fight.A.enemies:
			if e.kind == &"hound" and e.life > 0.1 and e.state != &"end": e.step = 3; e.life = 0.05
	_cases(); _night_guns(); _left -= d
	if _left < 0.0 and _done >= 0: _finish()

func _fader(b: String, world := true) -> float: var i := AudioServer.get_bus_index(b); return 0.0 if i < 0 else db_to_linear(AudioServer.get_bus_volume_db(i) + (AudioServer.get_bus_volume_db(AudioServer.get_bus_index("World")) if world else 0.0) - 2.2)
## Without fx/ the Hounds of the story do not shoot (watch.gd asks for it), so the test calls the gun at the same moments
var _gun_n := 0
var _hits: Array[float] = []
var _struck := 0
func _night_guns() -> void:
	if _cue_name() != "shield": _gun_n = 0; _struck = 0; _hits.clear(); return
	var w: Object = get_tree().get_first_node_in_group(&"story").C.watch
	if w.S.fx == null and _gun_n < 6 and w._shoot >= 1.25 + _gun_n * 0.32: _a.story_shot(w.boats[_gun_n % 2].global_position + Vector3.UP * 2.0); _gun_n += 1; _ev.append("story_shot"); _hits.append(0.5)
	for i in range(_hits.size() - 1, -1, -1):
		_hits[i] -= get_process_delta_time()
		if _hits[i] <= 0.0: _hits.remove_at(i); _struck += 1; if _a.has_method(&"giant_struck"): _a.giant_struck(w.S.C.wing.body.global_position + Vector3.UP * 8.0, _struck)
func _cue_name() -> String: var s := get_tree().get_first_node_in_group(&"story"); return s.id() if s and s.has_method(&"id") else ""
func _at(t: float, step: int) -> bool:
	if _done == step and _t >= t: _done += 1; return true
	return false

func _cases() -> void:
	match _case:
		"pause":
			if _at(3.0, 0): Sim.paused = true
			if _at(5.0, 1): Sim.paused = false
			if _at(8.0, 2): _a.set_muted(true)
			if _at(9.0, 3): _a.set_muted(false)
			if _at(11.0, 4): Sim.seek(50.0)
			if _at(14.0, 5): Sim.seek(2.0)
		"slow":
			if _at(3.0, 0): Engine.time_scale = 0.45
			if _at(3.0 + 1.0 * 0.45, 1): Engine.time_scale = 1.0
		"all":       # every event of the action once, on flat water: --action=1 --case=all
			var A: Node = _a._fight.A; var list := [[&"shot", {}, 40.0], [&"shot", {}, 80.0], [&"shot", {}, 1.0], [&"hit", {"open": false}, 40.0], [&"hit", {"open": true}, 40.0], [&"kill", {"kind": &"gull", "how": &"shot"}, 40.0], [&"kill", {"kind": &"rider", "how": &"dash"}, 40.0], [&"kill", {"kind": &"rider", "how": &"wave"}, 40.0], [&"hurt", {"by": "gull"}, 40.0], [&"hurt", {"by": "rider"}, 40.0], [&"lost", {}, 40.0], [&"light", {}, 40.0], [&"dash", {}, 40.0], [&"spray", {}, 40.0], [&"ball_back", {"n": 1}, 40.0], [&"wave", {}, 10.0], [&"clear", {}, 60.0], [&"done", {}, 100.0]]
			if A and _done < list.size() and _at(4.0 + 2.6 * _done, _done): var e: Array = list[_done - 1]; A.tide = e[2]; A.dry = e[2] < 2.0; var x: Dictionary = e[1].duplicate(); x["pos"] = A.chest + Vector3(10, 4, -8); A.emit_signal(&"event", e[0], x)
		"hound":     # every new event once, on flat water: --action=1 --case=hound --stems=1. From 31 s the ship comes, 38 to 43 s he is in the tunnel
			var A: Node = _a._fight.A; var list := [[&"hound_comes", {}], [&"hound_shot", {}], [&"hound_opens", {}], [&"hit", {"kind": &"hound", "open": true}], [&"hound_closes", {}], [&"hound_hurt", {"step": 2}], [&"hound_bang", {}], [&"kill", {"kind": &"hound", "how": &"wave"}], [&"wake", {}], [&"surge", {}], [&"blast", {}], [&"pulled", {}], [&"pulled_gone", {}]]
			if A and _done < list.size() and _at(3.0 + 2.1 * _done + (3.0 if _done > 7 else 0.0), _done): var x: Dictionary = list[_done - 1][1].duplicate(); x["pos"] = A.chest + Vector3(18, 3, 10); A.emit_signal(&"event", list[_done - 1][0], x)
			if _t > 31.0 and _t < 46.0: _a.ship(clampf((_t - 31.0) / 7.0, 0.0, 1.0) if _t < 43.0 else 0.0)
			if _said == 0 and _t > 47.0: _said = 1; _a.story_shot(Sim.rider.pos + Vector3(-60, 2, 60)); _ev.append("story_shot")
		"story":     # all chapters with rising and falling tension, and the giant in its three moods
			var plan := [[0.5, &"first", 0.0], [8.0, &"first", 1.0], [16.0, &"red", 0.0], [21.0, &"red", 0.35], [26.0, &"red", 1.0], [34.0, &"red", 0.2], [42.0, &"black", 0.0], [50.0, &"black", 1.0], [66.0, &"last", 0.3], [73.0, &"last", 1.0], [84.0, &"sunrise", 0.0], [100.0, &"", 0.0]]
			if _done < plan.size() and _at(plan[mini(_done, plan.size() - 1)][0], _done): _a.music(plan[_done - 1][1], plan[_done - 1][2]); _ev.append("%s:%.1f" % [plan[_done - 1][1], plan[_done - 1][2]])
			var talk := [[38.0, &"far"], [46.0, &"near"], [56.0, &"call"], [90.0, &"near"]]
			if _said < talk.size() and _t > talk[_said][0]: _a.giant(talk[_said][1], Sim.rider.pos + Vector3(20, 3, -10)); _ev.append(String(talk[_said][1])); _said += 1
		"ui":
			for i in 7:
				if _at(1.0 + i * 1.6, i): _a.play_ui([&"move", &"move", &"select", &"move", &"start", &"record", &"select"][i])

func _finish() -> void:
	if _us.is_empty(): _us.append(0.0)
	_done = -1; var w := _rec.get_recording(); _rec.set_recording_active(false); var n := Shot.arg("name", "test"); DirAccess.make_dir_recursive_absolute("res://audio/src/work"); w.save_to_wav("res://audio/src/work/rec_%s.wav" % n)
	for b: String in _stems: _stems[b].get_recording().save_to_wav("res://audio/src/work/rec_%s_%s.wav" % [n, b]); _stems[b].set_recording_active(false)
	var f := FileAccess.open("res://audio/src/work/rec_%s.csv" % n, FileAccess.WRITE); f.store_string("\n".join(_csv)); f.close(); _us.sort()
	print("AUDIO ", JSON.stringify({"load_ms": snappedf(_load_ms, 1), "frames": _us.size(), "median_us": _us[_us.size() / 2], "p99_us": _us[int(_us.size() * 0.99)], "worst_us": _us[-1], "mix_rate": AudioServer.get_mix_rate(), "physics_ms": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.001), "seconds": w.get_length()})); get_tree().quit()
