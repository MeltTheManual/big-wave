extends Node
## SCENE - what the sound reads from the story by itself: the giant that leaves the sea and falls into it, the two Hounds of the night, the silence before the shadow,
## the calm between two fights, and how the music grows with the machines. story/ calls nothing for it. Without a story or a fight it does nothing.
const RED := {"thin": 0.22, 1: 0.45, 2: 0.72, 3: 1.0}      ## tension of the music by the step of the Hound
var M: Node
var S: Node = null                     ## story/
var C: Object = null                   ## its chapter
var night := 0.0                       ## 0..1 the two Hounds are near: he goes softly, the sea is lower
var quiet := 0.0                       ## 0..1 the silence of First light
var hush := 0.0                        ## 0..1 the sea holds its breath while the giant is in the air
var rest := 0.0                        ## 0..1 calm between two fights
var focus := 0.0                       ## 0..1 the engine of the Hound has just opened: all others step back
var opened := 0.0                      ## 0..1 it is open
var cut := 0.0                         ## 0..1 no music: the bar of silence before the big end
var no_drums := 0.0
var back := 0.0                        ## dB that everything steps back for a big hit. Only the bus "Hit" (and the giant, for a kill) stays
var _back_to := 0.0
var _back_t := 0.0
var alone := 0.0                       ## 0..1 the last 0.8 s before the Hound breaks: also the giant and the warnings are quiet
var shelter := 0.0                     ## 0..1 he hides in the tube from the lights: only water
var _over_in := -1.0
var _sign := 0
var _passed := 0
var _lock := &""
var _files := {}
var _voice: Array[AudioStreamPlayer3D] = []
var _broke := false
var _fell := false
var _rose := false
var _steel_in := -1.0
var _breaths := 0
var _cue := ""
var _t := 0.0
var _fight_t := 0.0
var _hound_t := 0.0
var _cut_for := 0.0
var _ends := false
var _boats: Array = []                 ## for each night Hound: [engine, lamp, level, level, lamp is on]
var _alarm: AudioStreamPlayer
var _alarm_level := 0.0
var _found_at := -9.0
var _was_lit := false

func setup(m: Node) -> void:
	M = m; name = "Scene"; process_mode = Node.PROCESS_MODE_ALWAYS
	for n: String in ["b_rise_1", "b_rise_2", "b_fall_1", "b_steel_1", "b_breath_1", "b_breath_2", "n_found_1", "n_found_2", "h_light_1", "b_struck_1", "b_struck_2", "b_struck_3", "b_struck_4", "b_struck_5", "b_struck_6", "n_sign_1", "n_over_1", "t_sign_1", "t_strike_1", "t_strike_2", "t_touch_1", "t_touch_2", "l_sign_1", "l_open_1", "f_strong_2", "f_light_back_1"]: _files[n] = load("res://audio/sfx/%s.wav" % n)
	for i in 7: _voice.append(_player(&"Giant"))
	for i in 2: _boats.append([_loop("h_engine"), _loop("n_lamp"), 0.0, 0.0, false])
	_alarm = AudioStreamPlayer.new(); _alarm.bus = &"Ship"; _alarm.stream = load("res://audio/loops/n_alarm.wav"); _alarm.volume_db = -80.0; add_child(_alarm); _alarm.play(); _alarm.stream_paused = true

func _player(bus: StringName) -> AudioStreamPlayer3D: var p := AudioStreamPlayer3D.new(); M._place(p); p.bus = bus; p.panning_strength = 0.6; M._room.add_child(p); return p
func _loop(n: String) -> AudioStreamPlayer3D: var p := _player(&"Ship"); p.panning_strength = 1.0; p.stream = load("res://audio/loops/%s.wav" % n); p.volume_db = -80.0; p.play(randf() * 1.5); p.stream_paused = true; return p
func _put(p: AudioStreamPlayer3D, w: Vector3) -> void:
	var q: Vector3 = Sim.cam_transform.affine_inverse() * w; q.y *= 0.5; q = q.normalized() * 4.0 if q.length() > 0.5 else Vector3(0, 0, -4)
	if p.position.distance_squared_to(q) > 0.002: p.position = q
func _play(n: String, w: Vector3, db: float, pitch := 1.0, bus := &"Giant") -> void:
	var v := _voice[0]
	for p in _voice:
		if not p.playing: v = p; break
	v.bus = bus; v.stream = _files[n]; v.volume_db = db; v.pitch_scale = pitch; _put(v, w); v.play(); if M._fight: M._fight._say(n)

func _to(v: float, want: float, up: float, down: float, d: float) -> float: return want + (v - want) * exp(-d / (up if want > v else down))
func _db(x: float, amount: float) -> float: return db_to_linear(-x * amount)

## All others go back by x dB for some time: a kill, a blow
func step_back(x: float, time: float) -> void: _back_to = x; _back_t = time
func scale(b: StringName) -> float: return 1.0 if b == &"Hit" else _plain(b) * db_to_linear(-back) if b != &"Giant" and b != &"Warn" else db_to_linear(-back * alone)
func _plain(b: StringName) -> float:
	match b:
		&"Ship": return _db(6.0, shelter)
		&"Music": return _db(5.0, focus) * _db(5.0, opened) * _db(40.0, hush) * _db(60.0, cut)
		&"Sea": return _db(6.0, shelter) * _db(4.0, night) * _db(5.0, focus) * _db(4.0, opened) * _db(5.0, rest) * _db(16.0, quiet) * _db(14.0, hush) * _db(4.0, cut)
		&"Board", &"Wind": return _db(9.0, shelter) * _db(4.0, night) * _db(5.0, focus) * _db(4.0, opened) * _db(5.0, rest) * _db(18.0, quiet) * _db(14.0, hush) * _db(4.0, cut)
		&"Impact": return _db(5.0, focus) * _db(3.0, rest) * _db(14.0, quiet) * _db(12.0, hush)
		&"UI": return _db(12.0, quiet) * _db(12.0, hush)
	return 1.0

## No music of the surf game inside the story: &"" means none there
func silent() -> bool: return S != null and bool(S.get("on"))
## The voice of the giant waits, so that it does not cover the water. < 0 = no voice, only breath
func voice_wait(mood: StringName) -> float:
	_find()
	if C == null: return 0.0
	if mood == &"far" and S.id() == "shadow": return -1.0
	var w: Object = C.get("wing")
	if w == null: return 0.0
	if w._leap >= 0.0: return 2.2
	if w._t >= 0.0 and w._t < 0.3: return 99.0      # it takes the shots first: guns_over() lets the voice go
	return 0.0

## The guns are silent and the last shot has hit
func guns_over() -> bool:
	var w: Object = C.get("watch") if C else null; var g: Object = C.get("wing") if C else null
	if w == null or g == null or g._t > 4.3 or g._t < 0.0: return true
	return w._shoot > 2.95 and w._shots.is_empty() and _t - _hit_at > 0.35
var _hit_at := -9.0
## A shot hits the giant: n = 1, 2, 3 ... Each one a step higher
func giant_struck(place: Vector3, n: int) -> void: _hit_at = _t; _play("b_struck_%d" % clampi(n, 1, 6), place, 8.0, 1.0, &"Hit"); step_back(8.0, 0.2)
## Teeth of steel in the ship: sign (2 s before), strike, touch
func ship_tooth(place: Vector3, how: StringName) -> void:
	match how:
		&"sign": _play("t_sign_1", place, 1.0, 1.0, &"Hit"); step_back(4.0, 1.6)
		&"strike": _play("t_strike_%d" % (1 + randi() % 2), place, 1.5, randf_range(0.94, 1.05), &"Hit"); step_back(5.0, 0.25)
		&"touch": _play("t_touch_%d" % (1 + randi() % 2), place, 2.0, randf_range(0.95, 1.05), &"Hit")
## The lock: sign, shot, giant, open
func ship_lock(place: Vector3, how: StringName) -> void:
	match how:
		&"sign": _play("l_sign_1", place, 3.0, 1.0, &"Hit"); step_back(4.0, 1.8)
		&"shot": _play("f_strong_2", place, 3.0, 0.85, &"Hit")
		&"giant": _play("b_struck_1", place, 2.0, 0.85, &"Hit")
		&"open": _play("l_open_1", place, 2.0, 1.0, &"Hit"); step_back(9.0, 0.5)

func _find() -> void:
	if S == null: S = get_tree().get_first_node_in_group(&"story")
	C = S.get("C") if S else null

func update(d: float, stop: bool) -> void:
	for p in _voice: if p.stream_paused != (stop and M._gate <= 0.0): p.stream_paused = stop and M._gate <= 0.0
	if stop: _hounds(null, d); return
	_t += d; _find(); var id: String = S.id() if S and C else ""; var st: float = S.t if S else 0.0
	if id != _cue: _cue = id; _breaths = 0
	_back_t -= d; var A: Node = M._fight.A if M._fight else null; var eve := false
	if A:
		for e in A.enemies: if e.kind == &"hound" and e.state == &"end" and e.st > e.LIFT - 1.0 and e.st < e.LIFT + 0.35: eve = true      # it hangs in the crest: all is quiet, then the blow
	alone = 1.0 if eve else 0.0; var goal := 10.0 if eve else (_back_to if _back_t > 0.0 else 0.0); back = _to(back, goal, 0.02 if not eve else 0.22, 0.16, d)
	_silence(id, st, d); _giant(d); _hounds(C.get("watch") if C else null, d); _drama(d)

# ---- First light: the shadow
func _silence(id: String, st: float, d: float) -> void:
	var want := {"silence": 0.75, "shadow": 1.0, "quiet": 1.0 if st < 5.0 else 0.45, "end": 0.45}.get(id, 0.0) as float if S and int(S.get("number")) == 1 else 0.0
	quiet = _to(quiet, want, 0.9, 1.8, d)
	if id == "shadow":
		if _breaths == 0 and st > 1.4: _breaths = 1; _play("b_breath_1", Sim.rider.pos + Vector3(0, -8, -34).rotated(Vector3.UP, 0.4), -5.0)
		elif _breaths == 1 and st > 9.0: _breaths = 2; _play("b_breath_2", Sim.rider.pos + Vector3(0, -8, -6), -3.5, 0.94)

# ---- the giant leaves the sea and falls into it (story/wing.gd)
func _giant(d: float) -> void:
	var w: Object = C.get("wing") if C else null; var air := false
	if w:
		var body: Node3D = w.body; var up: bool = w._t >= 0.0
		if up and not _rose: _play("b_rise_1", body.global_position, -7.0)
		_rose = up; var leaps: bool = w._leap >= 0.0; var broke: bool = leaps and w._broke; var fell: bool = leaps and w._fell
		if broke and not _broke: _play("b_rise_2", body.global_position, -3.0, 0.85)
		if fell and not _fell: _play("b_fall_1", body.global_position, -2.0); _steel_in = 0.55
		air = leaps and w._leap > 2.6 and not fell; _broke = broke; _fell = fell
	if _steel_in > 0.0:
		_steel_in -= d
		if _steel_in <= 0.0: _play("b_steel_1", w.body.global_position if w else Vector3.ZERO, -4.0)
	hush = _to(hush, 1.0 if air else 0.0, 0.35, 0.3, d)

# ---- the two Hounds of the night (story/watch.gd): engines, the hum of the lamp that comes near, a sign when the light has him, a tone that climbs while they become sure
func _hounds(w: Object, d: float) -> void:
	var here: bool = w != null and w.amount > 0.02 and w.boats.size() == 2
	night = _to(night, 1.0 if here and w._shoot < 0.0 else 0.0, 1.2, 1.5, d)
	for i in 2:
		var b: Array = _boats[i]; var e := 0.0; var l := 0.0
		if here:
			var boat: Node3D = w.boats[i]; var on: float = boat.searchlight; var off: float = w._aim[i].distance_to(Sim.rider.pos + Vector3.UP); e = 0.95 * smoothstep(0.0, 1.0, w.amount); l = on * (0.17 + 1.15 / (1.0 + pow(off / 4.5, 2.0)))
			_put(b[0], boat.global_position); _put(b[1], boat.global_position)
			if on > 0.35 and not b[4]: b[4] = true; _play("h_light_1", boat.global_position, -5.0 - i, 1.0 - 0.07 * i, &"Ship")
			elif on < 0.2: b[4] = false
		b[2] = _to(b[2], e, 0.8, 1.2, d); b[3] = _to(b[3], l, 0.08, 0.2, d); _level(b[0], b[2], 0.98 + 0.08 * i); _level(b[1], b[3], 1.0 - 0.055 * i)
	# the sign of the next light: low ones have a low lamp, high ones a high lamp. In the tube the last light goes over the closed lip
	var s: int = int(w.get("sign_now")) if here and w.get("sign_now") != null else 0
	if s != _sign and s > 0: _play("n_sign_1", w.boats[1 if s == 2 or s == 4 else 0].global_position, 2.0, [1.0, 0.8, 1.22, 0.8, 1.22, 1.0][clampi(s, 0, 5)], &"Hit")
	_sign = s; var safe: bool = here and w.has_method(&"hidden") and w.hidden(); shelter = _to(shelter, 1.0 if safe else 0.0, 0.5, 0.6, d)
	if safe: _over_in -= d
	else: _over_in = 0.9
	if safe and _over_in < 0.0: _over_in = 3.6; _play("n_over_1", Sim.rider.pos + Vector3(0, 5, -4), 3.0, randf_range(0.95, 1.05), &"Hit")
	var ok: int = int(w.get("passed")) if here and w.get("passed") != null else 0
	if ok > _passed: _play("f_light_back_1", Sim.rider.pos, -9.0, 1.0 + 0.06 * ok, &"Hit")      # one more light did not see him
	_passed = ok
	var lit: bool = here and w.lit > 0.0 and w._shoot < 0.0; var sure: float = w.alarm if here and w._shoot < 0.0 else 0.0
	if lit and not _was_lit and _t - _found_at > 1.3: _found_at = _t; _play("n_found_%d" % (1 + randi() % 2), w.boats[0].global_position, -1.0, 1.0, &"Ship")
	_was_lit = lit; _alarm_level = _to(_alarm_level, 0.55 * smoothstep(0.05, 0.9, sure), 0.1, 0.12, d); _level(_alarm, _alarm_level, 0.75 + 0.75 * sure)

func _level(p: Node, l: float, pitch: float) -> void:
	var on := l > 0.003
	if p.stream_paused == on: p.stream_paused = not on
	if on: p.volume_db = linear_to_db(l); p.pitch_scale = pitch * M._pitch()

# ---- calm and storm. The answer is the tension of the music, or -1 = the one that the story gave
var tension := -1.0
func _drama(d: float) -> void:
	var A: Node = M._fight.A if M._fight else null; var red: bool = M._story.chapter == &"red" and A != null and (Sim.state == &"free" or Sim.state == &"heat"); var n := 0.0; var hound: Object = null
	if red:
		for e in A.enemies:
			if e.kind == &"hound": hound = e
			elif e.state != &"pulled": n += 2.0 if e.kind == &"rider" else 1.0
	focus = _to(focus, 1.0 if red and _t < _focus_to else 0.0, 0.04, 0.35, d); var is_open: bool = hound != null and hound.state == &"open"; opened = _to(opened, 1.0 if is_open else 0.0, 0.05, 0.3, d)
	if is_open and not _was_open: _focus_to = _t + 0.6
	_was_open = is_open; var ends: bool = hound != null and hound.state == &"end"
	if not ends: _down = false
	if ends and not _down: _cut_for = 0.2      # until the blow; then 1.2 s more, although the wreck is still there
	_cut_for -= d; cut = _to(cut, 1.0 if _cut_for > 0.0 else 0.0, 0.05, 0.45, d); no_drums = _to(no_drums, 1.0 if is_open or ends else 0.0, 0.06, 0.25, d)
	if not red: tension = -1.0; rest = _to(rest, 0.0, 1.0, 1.0, d); _fight_t = 0.0; _hound_t = 0.0; return
	if hound:
		if hound.state != &"come" and A.on_wave: _hound_t += d
		tension = 0.0 if ends else RED.thin if _hound_t < 8.0 else RED[clampi(int(hound.step), 1, 3)]
	elif n > 0.0: _fight_t += d; _hound_t = 0.0; tension = minf(0.30 + 0.16 * n, lerpf(0.16, 1.0, smoothstep(2.0, 9.0, _fight_t)))
	else: _fight_t = 0.0; _hound_t = 0.0; tension = 0.0
	var calm: bool = (hound == null or ends and _down) and n <= 0.0; _calm_t = _calm_t + d if calm else 0.0; rest = _to(rest, 1.0 if _calm_t > 1.6 else 0.0, 1.3, 0.7, d)      # the last machine may fall into the sea first
## The wave has broken the Hound (fight.gd): silence for a moment, then the calm music comes back
func hound_down() -> void: _down = true; _cut_for = 1.2
var _down := false
var _calm_t := 0.0
var _focus_to := -1.0
var _was_open := false
