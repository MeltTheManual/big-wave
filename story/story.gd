extends Node3D
## STORY - tells the game while he surfs. Three chapters, each one a file with a list of cues that is easy to read and to tune:
##   chapter_first.gd (First light, dawn)   chapter_red.gd (Red tide, sunset)   chapter_black.gd (Blackout, night, the last ride, sunrise)
## Start: the title menu calls begin(chapter) and then Sim.start(&"free"). Tests: --story=first|red|black|end, --cue=<id> starts at one cue.
## A cue: {"id", then what it does:
##   "say": [[seconds after its start, "text of Nalu", how long], ...]    "tip": ["text", ["W"]]    "card": ["First light", 1]
##   "music": [&"first", tension]    "mood": [&"dawn", seconds]    "wave": [height, side, length, tubes] or [] = calm sea (without the key nothing changes)
##   "giant": [kind, side, metres ahead, depth, glow] or [] = it goes
##   "run": method of the chapter that is called when the cue starts    "each": method that is called in every frame (dt)
##   "until": method of the chapter or of this file: when it is true the next cue comes    "least": seconds it lasts at least
##   "most": seconds IN WHICH HE RIDES after which it goes on in any case (0 = never: the sea waits for him)
##   "stay": true = a fall in this cue does not go back: he comes back into the same fight
##   "save": true = checkpoint: after a fall the story goes on from here}
const Sea := preload("sea.gd")
const Veil := preload("veil.gd")
const Result := preload("result.gd")
const CHAPTERS := ["", "chapter_first.gd", "chapter_red.gd", "chapter_black.gd"]
const NAMES := {"first": 1, "red": 2, "black": 3, "end": 3}
var C: RefCounted = null               ## the chapter that runs
var number := 0
var on := false
var i := -1                            ## its cue
var t := 0.0                           ## seconds in this cue
var active := 0.0                      ## seconds in this cue in which he rides
var back := 0                          ## cue of the checkpoint
var sea := Sea.new()
var veil := Veil.new()
var result := Result.new()              ## how well he did, for ui
var ocean: Node; var world: Node; var fx: Node; var ui: Node; var action: Node
var last := {}                         ## event name -> Sim.time, since the start of the cue
var _said := 0
var _chapters := {}
var _fallen := false
var _tip := "-"
var _test := ""
var _next := 0

func _ready() -> void:
	process_priority = 40; add_to_group(&"story"); add_child(veil); Sim.event.connect(_on_sim); _test = Shot.arg("tale", Shot.arg("story")); _find()      # --tale= is --story= for tests with --only=...: main.gd then adds nothing by itself
	if Shot.arg("hands") != "": hands = (load(get_script().resource_path.get_base_dir() + "/hands.gd") as GDScript).new(); hands.S = self; add_child(hands)
	if Shot.arg("only") != "": _alone.call_deferred()

## Without menus (--only=...,story): starts at once
func _alone() -> void: _prepare(NAMES.get(_test, 1)); begin(NAMES.get(_test, 1)); if Sim.state != &"free": Sim.start(&"free")
func _find() -> void:
	var tr := get_tree(); ocean = tr.get_first_node_in_group(&"ocean"); world = tr.get_first_node_in_group(&"world"); ui = tr.get_first_node_in_group(&"ui"); action = tr.get_first_node_in_group(&"action")
	if fx == null and get_parent(): for c in get_parent().get_children(): if c.has_method(&"crown") and c.has_method(&"jet"): fx = c
	if ui and not ui.has_method(&"say_nalu"): ui = null

## Behind the loading picture: the models of all chapters are made and drawn once, so no cue makes a stop.
func warm_up() -> void:
	_find()
	for n in [1, 2, 3]: _prepare(n); await get_tree().process_frame
	for n: int in _chapters: if _chapters[n].has_method(&"warm"): await _chapters[n].warm()
	if _test != "": _start_test.call_deferred()
func _start_test() -> void:
	while ui and not ui.get(&"is_open"): await get_tree().process_frame
	begin(NAMES.get(_test, 1)); Sim.start(&"free")
func _prepare(n: int) -> void: if not _chapters.has(n): var c: RefCounted = load(get_script().resource_path.get_base_dir() + "/" + CHAPTERS[n]).new(); c.S = self; c.make(); _chapters[n] = c

# ---------------------------------------------------------------- chapters and cues
## 1 First light, 2 Red tide, 3 Blackout. Then Sim.start(&"free").
func begin(n: int) -> void:
	_find(); _prepare(n); stop(); number = n; C = _chapters[n]; result.start(n, action); on = true; ended = false; view = Vector3.ZERO; _view_k = 0.0; Sim.assist = 1; i = -1; back = 0; _next = 0; _fallen = false
	if action and action.has_method(&"set_mode"): action.set_mode(&"told")
	if C.has_method(&"start"): C.start()
	var first := _index(Shot.arg("cue", "last" if _test == "end" else "")); go(maxi(first, 0)); if first > 0: _mood_of(first)
	_prepare_sea()
## Behind the black picture: the water version with giant and night light stays active for the whole chapter, so no cue changes a shader. The story waits for it.
var _wait := false
func _prepare_sea() -> void:
	if ocean == null or not ocean.has_method(&"prepare"): return
	_wait = true; var alone := Shot.arg("only") != ""; if alone: await get_tree().process_frame; Sim.paused = true      # tests: the clock stands still meanwhile
	await ocean.prepare(true, true)
	if alone and C and C.has_method(&"warm"): await C.warm(); C.start(); go(i); if i > 0: _mood_of(i)      # the real game does it behind the loading picture (warm_up)
	_wait = false; if alone: Sim.paused = false; print("STORY sea ready, picture clock %.2f" % Shot._t)
## Back to the title: the cheap water of the surf game
func _leave() -> void: stop(); veil.to(Color.BLACK, 0.0, 0.3); if ocean and ocean.has_method(&"prepare"): ocean.prepare(false, false)
## A start in the middle (tests, --cue=): the light that the cues before it would have made
func _mood_of(n: int) -> void:
	veil.to(Color.BLACK, 0.0, 0.0); if C.has_method(&"middle"): C.middle(id())
	for k in range(n, -1, -1): if C.CUES[k].has("mood"): if world: world.apply_mood(C.CUES[k].mood[0], 0.0); return
func stop() -> void:
	if C and C.has_method(&"stop"): C.stop()
	on = false; C = null; sea.stop(); stop_fight(); asleep(false); tube_safe(false); if ocean: ocean.giant.leave()
	tip("")
func _index(id: String) -> int:
	if C: for k in C.CUES.size(): if C.CUES[k].id == id: return k
	return -1
var hands: Node = null                 ## tests only: hands.gd
var cinema := false                    ## ui: true = nothing on the screen but the words of Nalu
func cue() -> Dictionary: return C.CUES[i] if C and i >= 0 and i < C.CUES.size() else {}
func id() -> String: return cue().get("id", "")
func go(n: int) -> void:
	i = n; high = false; t = 0.0; active = 0.0; _said = 0; last.clear(); var q := cue()
	if q.is_empty(): _done(); return
	if q.get("save", false): back = i
	print("STORY %.2f chapter %d cue %s, %s, speed %.0f, wave %.1f m, side %d" % [Sim.time, number, q.id, Sim.rider.mode, Sim.rider.speed, Sim.rider.H, int(Sim.rider.line.get("side", 0))])
	if q.has("mood") and world: world.apply_mood(q.mood[0], q.mood[1])
	if q.has("next_mood") and world: world.prepare_mood(q.next_mood)
	if q.has("music"): get_tree().call_group(&"audio", &"music", q.music[0], q.music[1])
	if q.has("wave"):
		if q.wave.is_empty(): sea.stop()
		else: sea.want(q.wave[0], q.wave[1], q.wave[2], q.wave[3])
	if q.has("giant") and ocean:
		if q.giant.is_empty(): ocean.giant.leave()
		else: giant(q.giant[0], q.giant[2], q.giant[3], q.giant[4])
	if q.has("card") and ui: ui.chapter_card(q.card[0], q.card[1], 3.0)
	tip(q.tip[0] if q.has("tip") else "", q.tip[1] if q.has("tip") else [])
	cinema = q.get("cinema", false)
	if q.has("run"): C.call(q.run)
func _done() -> void:
	on = false; if ui: ui.chapter_done(number)
	var kept := Shot.save_file("story"); if kept != "": var c := ConfigFile.new(); c.load(kept); c.set_value("story", "done", maxi(int(c.get_value("story", "done", 0)), number)); c.save(kept)
	if number < 3: begin(number + 1); Sim.start(&"free")      # behind the black picture he sits on a quiet sea again
	elif C.has_method(&"finished"): ended = true; view = Vector3.ZERO; C.finished()

func _process(_d: float) -> void:
	veil.update(_d if not Sim.paused else 0.0)
	if ended: _rest(_d)
	if on and not _wait and _ff > 0.0 and Sim.native and Sim.state == &"free": _forward()
	if Shot.arg("watch") != "" and int(Sim.time / 5.0) != int((Sim.time - Sim.dt) / 5.0): print("WATCH %.1f %s t %.1f active %.1f on %s fallen %s wait %s state %s paused %s mode %s left %d" % [Sim.time, id(), t, active, on, _fallen, _wait, Sim.state, Sim.paused, Sim.rider.mode, fight_left()])
	_tick(); _look_away(_d); _orbit(_d); _crane(_d); _strips(); if Shot.arg("gpu") != "": _gpu(_d)
## The picture turns round him until it looks to `view` (flat direction, ZERO = the camera of the core alone). For moments that he must see, wherever he looks. He stays in his place in the picture.
var view := Vector3.ZERO
var _view_k := 0.0
var _view_dir := Vector3.FORWARD
func _orbit(d: float) -> void:
	if view != Vector3.ZERO: _view_dir = view
	if not Sim.paused: _view_k = move_toward(_view_k, 1.0 if view != Vector3.ZERO and on or _keep_view() else 0.0, d / 4.2)
	if _view_k <= 0.0 or camera() == null: return
	var f := -_cam.global_transform.basis.z; f.y = 0.0; var e := _view_k * _view_k * (3.0 - 2.0 * _view_k); var a := f.signed_angle_to(_view_dir, Vector3.UP) * e; var r := Sim.rider.pos
	_cam.global_transform = Transform3D(Basis(Vector3.UP, a) * _cam.global_transform.basis, r + (_cam.global_position - r).rotated(Vector3.UP, a))
## Behind the title at the end the sea stays low
var _low := 0.0
func _rest(d: float) -> void:
	_low -= d; if Sim.state == &"demo": ended = false; return
	if _low < 0.0 and Sim.rider.speed < 3.0: _low = 20.0; Sim.waves.calm(40.0)
## After the last word the picture stays until he goes surfing again
var ended := false
func _keep_view() -> bool: return ended and Sim.rider.speed < 3.0
## The camera rises slowly over him and looks down (for things that are too big to see from the board). The keys go on as always.
var high := false
var _high := 0.0
var _cam: Camera3D
func camera() -> Camera3D:
	if _cam == null: _cam = get_tree().get_first_node_in_group(&"main_camera")
	return _cam
func _crane(d: float) -> void:
	if not Sim.paused: _high = move_toward(_high, 1.0 if high and on else 0.0, d / 3.4)
	if _high <= 0.0: return
	if _cam == null: _cam = get_tree().get_first_node_in_group(&"main_camera")
	if _cam == null: return
	var f := -Sim.cam_transform.basis.z; f.y = 0.0; f = f.normalized(); var r := Sim.rider.pos; var from := r - f * 17.0 + Vector3.UP * 21.0; var e := _high * _high * (3.0 - 2.0 * _high)
	var want := Transform3D(Basis.IDENTITY, from).looking_at(r + f * 5.0); _cam.global_transform = Transform3D(Basis(_cam.global_transform.basis.get_rotation_quaternion().slerp(want.basis.get_rotation_quaternion(), e)), _cam.global_position.lerp(from, e))
## Tests: --gpu=1 prints the time of the card and the longest picture for each second (no --fixed-fps, limited CPU)
var _g := PackedFloat32Array(); var _long := 0.0; var _gt := 0.0; var _gall := PackedFloat32Array()
func _over_picture() -> void:
	var r := Sim.rider; print("OVERPIC %.2f %s mode %s H %.1f b %.2f y01 %.2f foam %.2f line %s cam to him %s" % [Sim.time, id(), r.mode, r.H, r.b, r.y01, r.foam, r.line, (Sim.cam_transform.origin - r.pos).snappedf(0.1)])
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("res://shots/story/over_%s_%05.1f.jpg" % [Shot.arg("log", Shot.arg("story")), Sim.time], 0.85)
var _over := 0; var _over_ms := 0.0; var _peak := 0.0
func _gpu(d: float) -> void:
	var v := get_viewport().get_viewport_rid(); if _gt == 0.0: RenderingServer.viewport_set_measure_render_time(v, true)
	_g.append(RenderingServer.viewport_get_measured_render_time_gpu(v))
	if _g[-1] > 11.0 and Sim.time > 5.0: _over += 1; _over_ms += d * 1000.0; _peak = maxf(_peak, _g[-1])      # how long the card is over the limit in one piece
	if d > 0.018 and Sim.time > 12.0: print("LONG %.2f s %s: %.1f ms, fight: %s" % [Sim.time, id(), d * 1000.0, action.recent.slice(-3) if action and "recent" in action else []])
	if _over == 8 and Sim.time > 12.0: _over_picture()
	if _g[-1] > 11.0 and Sim.time > 5.0: pass
	elif _over > 0: print("OVER %.2f s %s: %d pictures, %.0f ms long, most %.1f ms" % [Sim.time, id(), _over, _over_ms, _peak]); _over = 0; _over_ms = 0.0; _peak = 0.0
	_gall.append(_g[-1]); _long = maxf(_long, d * 1000.0); _gt += d
	if _g.size() > 5 and fmod(_gt, 1.0) < d: var s := Array(_g); s.sort(); print("GPU %.1f s %s  median %.2f  most %.2f ms  longest picture %.1f ms  %d pictures" % [Sim.time, id(), s[s.size() / 2], s[-1], _long, s.size()]); _g.clear(); _long = 0.0
## Tests: --strip=<cue>,<seconds after its start>,<how many> saves neighbouring pictures and quits. story/strip.py looks for jumps
var _strip := PackedStringArray(Shot.arg("strip").split(",", false))
var _sn := -1
func _strips() -> void:
	if _strip.size() < 3 or not on: return
	if _sn < 0 and id() == _strip[0] and t >= float(_strip[1]): _sn = 0
	if _sn < 0: return
	var n := _sn; _sn += 1; if n >= int(_strip[2]): get_tree().quit(); return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("res://%s_%03d.jpg" % [Shot.arg("out"), n], 0.92)
## Tests: --ff=12 plays the first 12 seconds of the cue without pictures
var _ff := float(Shot.arg("ff", "0"))
func _forward() -> void:
	for n in int(_ff * 60.0): Sim.native.step(1.0 / 60.0, 1, 0.0); Sim._read_state(); Sim._send_events(); veil.update(1.0 / 60.0); _tick()
	_ff = 0.0; Sim.cam_cut = true
func _tick() -> void:
	if not on: return
	if Sim.state == &"demo": if t > 1.0: _leave()
	if not on or Sim.paused or Sim.state != &"free": return
	if _wait: sea.quiet(); return      # the sea must be low from the first moment, or a wave of its own comes before the ordered one
	if action and action.mode != &"told": action.set_mode(&"told")      # the menu sets "story" at a start: here the story leads
	var dt := Sim.dt; var q := cue(); sea.update(dt)
	if _fallen: if C.has_method(&"each"): C.each(dt)
	if _fallen: return   # he is under water: the story waits
	_pause(dt)
	t += dt; result.update(dt); if Sim.rider.speed > 5.0: active += dt
	if q.has("say"):
		while _said < q.say.size() and t >= q.say[_said][0]: nalu(q.say[_said][1], q.say[_said][2]); _said += 1
	if C.has_method(&"each"): C.each(dt)
	if q.has("each"): C.call(q.each, dt)
	if t < float(q.get("least", 0.0)) or _said < q.get("say", []).size() and not q.get("cut", false): return
	var ok := true
	if q.has("until"): ok = C.call(q.until) if C.has_method(q.until) else call(q.until)
	if ok or (q.get("most", 0.0) > 0.0 and active > float(q.most)): go(i + 1)

## The giant in the water comes. All its values are set here, so nothing stays from the scene before (its speed from chapter 1 let it swim away in chapter 2 and 3)
func giant(kind: StringName, ahead: float, depth: float, glow: float, size := 0.55, speed := 0.0, yaw := 0.0) -> void:
	if ocean == null: return
	var g: Node3D = ocean.giant; g.size = size; g.speed = speed; g.yaw = yaw; g.roll = 0.0; g.glow = glow; g.appear(kind, 1 if kind == &"under" else 0, ahead, depth)
## How long a fight stands still because he has no wave of 6 m (judge CONTROL: at most 8 s). After 2 s Nalu says a word, once in each fight
var _gap := 0.0
var _gap_said := -1
## Tests: --gaps=1 writes twice a second what the sea does while he waits
func _trace() -> void:
	var r := Sim.rider; var l := []
	for k in 8: var dz := r.pos.z - Sim.wave_a[k * 4] - OceanMesh.bend(r.pos.x); if absf(dz) < 260.0: l.append("%.0f:%.1f" % [dz, Sim.wave_a[k * 4 + 1]])
	print("  %.1f %s H %.1f b %.2f y01 %.2f v %.0f head %.2f line %s left %.1f next %.1f ask %.1f | waves (m to the sea: height) %s" % [Sim.time, r.mode, r.H, r.b, r.y01, r.speed, r.basis.z.z, not r.line.is_empty(), Sim.waves.left, Sim.waves.next_in(), sea._ask, " ".join(l)])
func _pause(dt: float) -> void:
	if not cue().get("stay", false) or fight_left() == 0: _gap = 0.0; return
	if sea.on_wave and Sim.rider.H > 6.0:
		if _gap > 1.0 and Shot.arg("tell") != "": print("GAP %.1f s until %.1f in %s, wave %.1f m, left %.0f s" % [_gap, Sim.time, id(), Sim.rider.H, Sim.waves.left])
		_gap = 0.0; return
	_gap += dt; if Shot.arg("gaps") != "" and int(_gap * 2.0) != int((_gap - dt) * 2.0): _trace()
	if _gap > 2.0 and _gap_said != i and id() == "chase": _gap_said = i; nalu("It waits for you. The next one is near.", 2.6)
# ---------------------------------------------------------------- where he looks
var _surfer: Node = null
var _look := 0.0
## Call it in each frame: his head and eyes follow this place. When nobody calls, he looks where he goes
func look(p: Vector3, weight := 1.0) -> void:
	_look = 0.25; if _surfer == null: _surfer = get_tree().get_first_node_in_group(&"surfer")
	if _surfer and _surfer.has_method(&"look_at_point"): _surfer.look_at_point(p, weight)
func _look_away(dt: float) -> void:
	if _look <= 0.0: return
	_look -= dt; if _look <= 0.0 and _surfer: _surfer.look_at_point(Sim.rider.pos + Sim.rider.basis.z * 20.0, 0.0)

# ---------------------------------------------------------------- conditions that every chapter can use
func moving() -> bool: return Sim.rider.speed > 5.0
func on_wave() -> bool: return sea.on_wave and sea.ride_time > 1.0
## On a wave that lives long enough for a fight
func fresh_wave() -> bool: return sea.on_wave and sea.ride_time > 1.0 and Sim.waves.left > 13.0
func in_tube() -> bool: return Sim.rider.mode == &"tube" and Sim.rider.mode_time > 0.6
func out_of_tube() -> bool: return last.has(&"tubeOut") and Sim.rider.mode != &"tube"
func jumped() -> bool: return last.has(&"land")
func off_wave() -> bool: return not sea.on_wave and sea.ride_time <= 0.0 and Sim.rider.mode == &"ride" and Sim.rider.H < 3.0
func clear() -> bool: return fight_left() == 0

# ---------------------------------------------------------------- words
func nalu(text: String, sec: float) -> void:
	if Shot.arg("tell") != "": print("  %.1f Nalu: %s" % [t, text])
	if Shot.arg("words", "1") == "0": return
	if ui: ui.say_nalu(text, sec)
	else: veil.say("Nalu:  " + text, sec)
func tip(text: String, keys: Array = []) -> void:
	if text == _tip: return
	_tip = text; if Shot.arg("tell") != "" and text != "": print("  %.1f TIP %s %s" % [Sim.time, text, keys])
	if ui: ui.tip(text, keys)
	elif Shot.arg("words", "1") != "0": veil.tip(text + ("   [" + " ".join(keys) + "]" if keys.size() else ""))

# ---------------------------------------------------------------- fight: ACTION owns it. See Wishes in docs/gauntlet/progress_story.md
func fight(list: Array, gap := 1.6) -> void: if action: action.fight(list, gap)
func stop_fight() -> void: if action: action.stop_fight()
## The glove is dark (true) or awake
func asleep(yes: bool) -> void: if action: action.asleep = yes
## The core holds him at the safe depth of the tube (no fall by "too deep"). Nothing happens while the core does not have it
func tube_safe(yes: bool) -> void: if &"tube_safe" in Sim: Sim.set(&"tube_safe", yes)
## The end of a chapter: time, hits, rank, one reason and one wish (docs/gauntlet/progress_ui.md, "From STORY to UI")
func tell_result() -> void:
	result.read(action); var d := result.data(); print("STORY %.2f result %s" % [Sim.time, d]); if ui and ui.has_method(&"chapter_result"): ui.chapter_result(d)
func fight_left() -> int: return action.fight_left() if action else 0

func _on_sim(type: StringName, _d: Dictionary) -> void:
	last[type] = Sim.time
	if not on: return
	if type == &"wipeout" and not _fallen:
		_fallen = true; result.falls += 1; Sim.rescue(3.0); tip("")
		if C.has_method(&"fell"): C.fell()
	elif type == &"respawn" and _fallen:      # written on own lines: an elif after a line that ends with a short if belongs to that if
		_fallen = false
		if C.has_method(&"reset"): C.reset()
		if cue().get("stay", false): print("STORY %.2f fall in %s, the fight goes on" % [Sim.time, id()])      # the machines keep their damage
		else: go(back)
