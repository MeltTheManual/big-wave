extends Node
## FIGHT - the sounds of the action. audio.gd makes it only when the game starts with --action, so the surf game stays as it is.
## Family: what helps is water and glass (clear, warm), what hurts is metal and engine (dark, rough). It reads the node in group "action": its signal `event` and its lists enemies, wrecks and shots.balls.
## The warning of a machine always wins: it has own voices that nobody can take, and all other sounds step back while it runs.
const SETS := {"shot": 8, "strong": 6, "dry": 4, "eye": 6, "armour": 6, "back": 3, "dash": 3, "fan": 3, "light_back": 3, "full": 1, "low": 1, "clear": 1, "done": 1, "warn": 1, "gullshot": 4, "ballpass": 4, "hurt": 4, "lost": 1, "gullbreak": 4, "riderbreak": 3, "fed": 2, "wave": 1, "jetpass": 3, "horn": 1}
## the Hound, files h_*
const HOUND := {"gun": 5, "shellhit": 5, "light": 1, "siren": 1, "aimlow": 1, "aimhigh": 1, "aimall": 1, "open": 1, "close": 1, "hit": 5, "wound": 2, "bang": 4, "end": 1}
const AIM := 1.85                      ## seconds of the aim tones: they end when the first shell leaves
const NEAR := 9.0                      ## up to this distance a machine is at full level, m
const DIST := 4.0
class Voice:                           ## a loop that belongs to one machine or one ball
	var node: AudioStreamPlayer3D
	var owner: Object = null
	var level := 0.0
	var gain := 1.0
	var pitch := 1.0
var A: Node = null                     ## the action
var M: Node                            ## audio.gd
var logging := false                   ## for tests: what sounded
var log: Array[String] = []
var _sfx := {}
var _last := {}
var _shots: Array[AudioStreamPlayer3D] = []     # his glove: three voices, one after the other
var _one: Array[AudioStreamPlayer3D] = []       # single sounds
var _alarm: Array[AudioStreamPlayer3D] = []     # warnings only
var _alarm_of: Array = []                       # [machine, its state]
var _rotor: Array[Voice] = []
var _low: Array[Voice] = []
var _high: Array[Voice] = []
var _ball: Array[Voice] = []
var _known := {}                       # machine -> its last state
var _wrecks := {}                      # beaten machine -> kind; when it is gone it has reached the water
var _passed := {}                      # ball -> true when its rush past him has sounded
var _inv := Transform3D.IDENTITY
var _t := 0.0
var _n := 0
var _shot_i := 0
var _alert := 0.0                      # 0..1 a warning runs
var _fight := 0.0                      # 0..1 machines are near
var _tide := 40.0
var _low_armed := true
var _full_armed := true
var _low_at := 0.0
var _hit_at := 0.0
var _kill_at := -9.0
var _hot := false
var _row := 0
var _eye_at := -9.0
var _guns: Array[AudioStreamPlayer3D] = []      # the row of the Hound: five voices, or it would take the others
var _gun_i := 0
var _boat: Voice
var _core: Voice                       # the open engine
var _steel_at := -9.0                  # last hit on closed steel
var _steel_row := -9.0
var _lit := false                      # its searchlight
var _lights := 0
var _shells := {}                      # shell that flies -> its last place
var _splash_at := 0.0

func setup(m: Node) -> void:
	M = m; name = "Fight"; process_mode = Node.PROCESS_MODE_ALWAYS
	for n: String in SETS:
		var list: Array[AudioStream] = []
		for i in SETS[n]:
			var s := load("res://audio/sfx/f_%s_%d.wav" % [n, i + 1]) as AudioStream
			if s: list.append(s)
		_sfx[n] = list; _last[n] = -1
	for n: String in HOUND:
		var list: Array[AudioStream] = []
		for i in HOUND[n]: list.append(load("res://audio/sfx/h_%s_%d.wav" % [n, i + 1]))
		_sfx["h_" + n] = list; _last["h_" + n] = -1
	for i in 5: _guns.append(_player(&"Fight"))
	_boat = _voice("h_engine", 3.0); _core = _voice("h_core", 5.0)
	for i in 3: _shots.append(_player(&"Fight"))
	for i in 10: _one.append(_player(&"Fight"))
	for i in 3: _alarm.append(_player(&"Warn")); _alarm_of.append(null)
	for i in 6: _rotor.append(_voice("rotor", -3.5))
	for i in 3: _low.append(_voice("jetlow", 0.0)); _high.append(_voice("jethigh", 1.5))
	for i in 5: _ball.append(_voice("ball", 0.0))

func _player(bus: StringName) -> AudioStreamPlayer3D: var p := AudioStreamPlayer3D.new(); M._place(p); p.bus = bus; M._room.add_child(p); return p
func _voice(n: String, db: float) -> Voice:
	var v := Voice.new(); v.node = _player(&"Fight"); v.node.stream = load("res://audio/loops/%s.wav" % (n if n.begins_with("h_") else "f_" + n)); v.gain = db_to_linear(db); v.node.volume_db = -80.0; v.node.play(randf() * 2.0); v.node.stream_paused = true; return v

## How much a bus steps back for the fight: the sea a little all the time, everything except the warning while a warning runs.
func scale(b: StringName) -> float:
	match b:
		&"Sea", &"Board": return lerpf(1.0, 0.72, _fight) * lerpf(1.0, 0.72, _alert)
		&"Wind": return lerpf(1.0, 0.6, _fight) * lerpf(1.0, 0.6, _alert)
		&"Impact": return lerpf(1.0, 0.8, _alert)
		&"World": return lerpf(1.0, 0.94, _fight)      # so many sounds at once: the whole fight 1.5 dB lower keeps the loudness of the surf game
		&"Fight": return 0.84 * lerpf(1.0, 0.62, _alert)
		&"Music": return lerpf(1.0, 0.95, _fight) * lerpf(1.0, 0.28, _alert)
	return 1.0

func update(d: float, stop: bool) -> void:
	_t += d
	if A == null:
		A = get_tree().get_first_node_in_group(&"action")
		if A == null: return
		A.connect(&"event", _on_event); _tide = A.tide
	if stop: _quiet(d); _known.clear(); return      # after the pause a warning goes on where it was
	var live: bool = Sim.state == &"free" or Sim.state == &"heat"; _inv = Sim.cam_transform.affine_inverse(); var some: bool = live and not A.enemies.is_empty() and A.on_wave
	_fight += ((1.0 if some else 0.0) - _fight) * (1.0 - exp(-d / (0.6 if some else 1.6)))
	if live: _machines(d); _balls(d); _warnings(); _falls(); _glove()
	else: _quiet(d)
	var warns := false
	for i in _alarm.size(): warns = warns or _alarm_of[i] != null
	_alert += ((1.0 if warns else 0.0) - _alert) * (1.0 - exp(-d / (0.02 if warns else 0.22)))

func _quiet(d: float) -> void:
	for l: Array[Voice] in [_rotor, _low, _high, _ball]:
		for v in l: v.owner = null; _drive(v, 0.0, v.pitch, Vector3.ZERO, d)
	for i in _alarm.size(): _end_alarm(i)

func _say(n: String) -> void: if logging: log.append(n)

# ---- place
## Direction as the player sees it. Behind him counts as behind (the engine makes both ears even), so a sound from there is a little lower in level.
func _put(p: AudioStreamPlayer3D, world: Vector3) -> void:
	var q := _inv * world; q.y *= 0.5
	if q.length() < 0.5: q = Vector3(0, 0, -1)
	q = q.normalized() * DIST
	if p.position.distance_squared_to(q) > 0.002: p.position = q
func _far(world: Vector3) -> float: var d := world.distance_to(A.chest); return minf(1.0, pow(NEAR / maxf(d, 0.1), 0.9)) * (0.75 if (_inv * world).z > 4.0 else 1.0)

func _drive(v: Voice, want: float, pitch: float, world: Vector3, d: float) -> void:
	v.level += (want - v.level) * (1.0 - exp(-d / 0.09)); v.pitch += (pitch - v.pitch) * (1.0 - exp(-d / 0.10))
	if v.level < 0.002 and want < 0.002:
		if not v.node.stream_paused: v.level = 0.0; v.node.volume_db = -80.0; v.node.stream_paused = true
		return
	if v.node.stream_paused: v.node.stream_paused = false
	v.node.volume_db = linear_to_db(maxf(v.level * v.gain, 0.0001))
	var p: float = v.pitch * M._pitch()
	if absf(v.node.pitch_scale - p) > 0.002: v.node.pitch_scale = p
	if world != Vector3.ZERO: _put(v.node, world)

func _own(list: Array[Voice], o: Object) -> Voice:
	var free: Voice = null
	for v in list:
		if v.owner == o: return v
		if v.owner == null and v.level < 0.02 and free == null: free = v
	if free: free.owner = o; free.level = 0.0; free.node.pitch_scale = 1.0; free.pitch = 1.0
	return free

# ---- machines: rotors and engines, with a little change of pitch when they come or go
func _machines(d: float) -> void:
	for l: Array[Voice] in [_rotor, _low, _high]:
		for v in l: if v.owner and not A.enemies.has(v.owner): v.owner = null
	for e in A.enemies:
		var w: Vector3 = e.world(); var to: Vector3 = A.chest - w; var come: float = e.vel.dot(to.normalized()); var dop := 343.0 / (343.0 - clampf(come * 2.0, -60.0, 60.0)); var g := _far(w)
		if e.kind == &"gull":
			var v := _own(_rotor, e); if v: _drive(v, g * (0.75 + 0.25 * float(e.state == &"dive")), (0.92 + clampf(e.vel.length() / 60.0, 0.0, 0.3) + clampf(e.acc.length() / 260.0, 0.0, 0.14) + 0.05 * (int(e.id) % 4)) * dop, w, d)
		elif e.kind == &"hound": _hound(e, w, g, dop, d)
		else:
			var push: float = 1.0 if e.state == &"ram" else 0.85 if e.state == &"warn" else 0.55 + 0.3 * sin(e.st * 11.0) if e.state == &"show" else clampf(0.15 + e.acc.length() / 50.0 + e.vel.length() / 60.0, 0.15, 0.7)
			var rev: float = (0.95 + 0.75 * push) * dop * (1.0 + 0.05 * (int(e.id) % 3)); var a := _own(_low, e); var b := _own(_high, e)
			if a: _drive(a, g * (1.0 - 0.7 * push), rev, w, d)
			if b: _drive(b, g * push, 0.62 * rev, w, d)
	for l: Array[Voice] in [_rotor, _low, _high]:
		for v in l: if v.owner == null: _drive(v, 0.0, v.pitch, Vector3.ZERO, d)
	if _boat.owner and not A.enemies.has(_boat.owner): _boat.owner = null
	if _core.owner and (not A.enemies.has(_core.owner) or not _core.owner.open()): _core.owner = null
	if _core.owner == null: _drive(_core, 0.0, _core.pitch, Vector3.ZERO, d)
	if _boat.owner == null: _drive(_boat, 0.0, _boat.pitch * 0.995, Vector3.ZERO, d)

## The gunboat: heavy engine, louder when its doors are open, dying at the end. Its light makes a switch and a hum.
func _hound(e: Object, w: Vector3, g: float, dop: float, d: float) -> void:
	_boat.owner = e; var dying: bool = e.state == &"end"; var go := clampf(e.vel.length() / 25.0, 0.0, 1.0); var k: float = 1.45 if e.open() else 1.0
	_drive(_boat, minf(1.6, 2.0 * g * k) * (clampf(1.0 - e.st / 3.0, 0.1, 1.0) if dying else 1.0), (0.92 + 0.22 * go + 0.10 * float(e.open()) + 0.04 * int(e.step)) * dop * (clampf(1.0 - e.st * 0.16, 0.45, 1.0) if dying else 1.0), w, d)
	if e.open(): _core.owner = e; _drive(_core, clampf(2.1 * g, 0.7, 1.4), 1.0, w, d)
	var lamp: float = e.parts.model.searchlight if e.parts.has("model") else 0.0
	if lamp > 0.35 and not _lit: _lit = true; _lights += 1; _play("h_light", w, (0.0 if _lights == 1 else -7.0) + 0.5 * linear_to_db(g))
	elif lamp < 0.25: _lit = false

func _balls(d: float) -> void:
	var list: Array = A.shots.balls; var o: Vector3 = A.anchor
	for v in _ball: if v.owner and not v.owner.on: v.owner = null
	for x in _shells.keys():                    # a shell has reached the water
		if x.on: continue
		var p: Vector3 = o + _shells[x]; _shells.erase(x)
		if _t > _splash_at and p.distance_to(A.chest) < 26.0: _splash_at = _t + 0.07; _play("h_shellhit", p, -7.0 + 0.8 * linear_to_db(_far(p)), randf_range(0.88, 1.12))
	for x in list:
		if not x.on: _passed.erase(x); continue
		var w: Vector3 = o + x.rel; var gap: Vector3 = A.chest_rel - x.rel; var near := gap.length(); var come: float = x.vel.dot(gap.normalized()); var v := _own(_ball, x)
		var heavy: bool = x.from != null and x.from.kind == &"hound"
		if heavy: _shells[x] = x.rel
		if v: _drive(v, (0.6 if heavy else 1.0) * minf(1.0, pow(6.0 / maxf(near, 0.5), 1.1)), 343.0 / (343.0 - clampf(come * 3.0, -70.0, 70.0)) * (0.9 + 0.25 * clampf(1.0 - near / 25.0, 0.0, 1.0)), w, d)
		if not _passed.has(x) and come > 0.0 and near < 5.5 or not _passed.has(x) and come <= 0.0 and near < 8.0: _passed[x] = true; _play("ballpass", w, (-11.0 if heavy else -5.0) - 0.5 * near, randf_range(1.15, 1.3) if heavy else randf_range(0.92, 1.1))
	for v in _ball: if v.owner == null: _drive(v, 0.0, v.pitch, Vector3.ZERO, d)

# ---- warnings
func _warnings() -> void:
	for e in A.enemies:
		var s: StringName = e.state; var was: StringName = _known.get(e, &"")
		if s == was: continue
		_known[e] = s
		if s == &"warn":
			if e.kind == &"hound": _start_alarm(e, {-1: "h_aimlow", 1: "h_aimhigh"}.get(int(e.row), "h_aimall"), maxf(0.0, AIM - float(e._warn()) + e.st))      # the end of the tone is the first shell
			else: _start_alarm(e, "warn" if e.kind == &"gull" else "horn", clampf(e.st, 0.0, 0.95))
		if was == &"warn" and e.kind == &"gull" and e.st < 0.1 and e._open > 0.0: _play("gullshot", e.world(), -3.0 + linear_to_db(_far(e.world())), randf_range(0.94, 1.06))
	for i in _alarm.size():
		if _alarm_of[i] == null: continue
		var e: Object = _alarm_of[i]
		if e.dead or not (e.state == &"warn" or e.kind == &"gull" and e.st < 0.08) or not _alarm[i].playing: _end_alarm(i)
		else: _put(_alarm[i], e.world())
	for i in _alarm.size():                     # an ended alarm goes out in 30 ms, not with a step
		var p := _alarm[i]
		if _alarm_of[i] == null and p.playing: p.volume_db -= 6.0; if p.volume_db < -50.0: p.stop()
	if _known.size() > 24:
		for e in _known.keys(): if not A.enemies.has(e): _known.erase(e)

func _start_alarm(e: Object, n: String, from := 0.0) -> void:
	var k := -1
	for i in _alarm.size(): if _alarm_of[i] == null and (k < 0 or not _alarm[i].playing): k = i
	if k < 0: return
	var p := _alarm[k]; _alarm_of[k] = e; p.stream = _sfx[n][0]; var two := false
	for i in _alarm.size(): two = two or i != k and _alarm_of[i] != null
	_put(p, e.world()); p.volume_db = (-0.5 if n == "horn" else -1.0) - 0.05 * minf(e.dist, 30.0); p.pitch_scale = 1.0; p.play(from); _say(n)   # a second warning at the same time is told apart by its place; the length must stay exact
func _end_alarm(i: int) -> void: _alarm_of[i] = null

func _falls() -> void:
	for e in A.wrecks: if not _wrecks.has(e): _wrecks[e] = e.kind
	for e in _wrecks.keys():
		if A.wrecks.has(e): continue
		if _wrecks[e] == &"hound": _wrecks.erase(e); continue
		var big: bool = _wrecks[e] == &"rider"; var w: Vector3 = e.world(); _wrecks.erase(e); _other("splash_l" if big else "splash_m", w, -1.0 if big else -4.0, randf_range(0.8, 0.9) if big else randf_range(0.95, 1.1))

# ---- the glove
func _glove() -> void:
	var t: float = A.tide; var hot: bool = t >= 60.0
	if "asleep" in A and A.asleep or "waking" in A and A.waking < 1.0: _low_armed = false; _full_armed = false; return     # a dark glove does not complain
	if t < 20.0 and _low_armed and _t > _low_at: _low_armed = false; _low_at = _t + 4.0; _flat("low", -4.0)
	elif t > 32.0: _low_armed = true
	if t >= 99.0 and _full_armed: _full_armed = false; _flat("full", -9.0)
	elif t < 78.0: _full_armed = true
	_hot = hot; _tide = t

func _on_event(type: StringName, e: Dictionary) -> void:
	if not M.ready_to_play: return
	_say("@" + type)
	match type:
		&"shot":
			var soft := 4.0 if _core.owner else 0.0; var n := "dry" if A.dry else ("strong" if A.tide >= 58.0 else "shot"); _shot_i = (_shot_i + 1) % _shots.size(); var p := _shots[_shot_i]; _n += 1
			_put(p, A._hand()); p.stream = _pick(n); p.pitch_scale = randf_range(0.97, 1.03); p.volume_db = {"dry": -13.0, "strong": -10.0, "shot": -11.5}[n] + randf_range(-1.5, 0.5) - (0.0 if _n % 5 == 1 else 1.0) - soft; p.play()   # one in five a little louder: a stream with a pulse and not a drill
		&"hit":
			var w: Vector3 = A.target.world() if A.target and not A.target.dead else A.chest + A.ahead * 14.0
			if e.get("kind", &"") == &"hound" and e.get("open", false): _row = _row + 1 if _t - _eye_at < 0.45 else 0; _eye_at = _t; _play("h_hit", w, (3.0 if _row == 0 else 0.5) + 0.3 * linear_to_db(_far(w)), randf_range(0.98, 1.02), mini(_row, 4))
			elif e.get("open", false):                  # hits in a row climb a little: 74, 76, 79, 81
				_row = _row + 1 if _t - _eye_at < 0.45 else 0; _eye_at = _t; _play("eye", w, (-3.0 if _row == 0 else -6.0) + 0.5 * linear_to_db(_far(w)), randf_range(0.99, 1.01), [5, 0, 1, 3][mini(_row, 3)])
			else:                                          # closed: the first one says "no", the others only whisper it, at most three in a second
				var first := _t - _steel_row > 0.8; _steel_row = _t
				if first or _t - _steel_at > 0.34: _steel_at = _t; _play("armour", w, (-7.0 if first else -14.0) + 0.6 * linear_to_db(_far(w)), (0.62 if e.get("kind", &"") == &"hound" else 0.9) * randf_range(0.95, 1.05))
		&"kill":
			var w: Vector3 = e.get("pos", A.chest); var how: StringName = e.get("how", &"shot"); _kill_at = _t; var g := 0.5 * linear_to_db(_far(w))
			if e.get("kind", &"") == &"hound":
				_hit("h_end", w, 2.0, 1.0, 10.0, 0.4)
				if M._scene: M._scene.hound_down()
			elif how == &"wave": _hit("fed", w, 4.0 + g, randf_range(0.94, 1.03), 6.0, 0.6)
			elif e.get("kind", &"") == &"rider": _hit("riderbreak", w, 6.5 + g, randf_range(0.94, 1.05), 6.0, 0.28)
			else: _hit("gullbreak", w, 5.0 + g, randf_range(0.93, 1.08), 6.5, 0.28)
		&"hurt": _flat("hurt", -2.0, randf_range(0.95, 1.04)); if e.get("by", "") == "rider": _play("riderbreak", A.chest, -8.0, 0.8); M._dip(0.55, 0.3)
		&"lost": _flat("lost", -3.0)
		&"hound_comes": _play("h_siren", _boat_at(), -4.0)
		&"hound_shot": var p := _guns[_gun_i]; _gun_i = (_gun_i + 1) % _guns.size(); var w: Vector3 = e.get("pos", A.chest); _start(p, _pick("h_gun"), w, -3.0 + 0.5 * linear_to_db(_far(w)), randf_range(0.93, 1.05)); _say("h_gun")
		&"hound_opens": _play("h_open", _boat_at(), 4.0)
		&"hound_closes": _play("h_close", _boat_at(), -6.0)
		&"hound_hurt": _play("h_wound", _boat_at(), -1.0, 0.85 if int(e.get("step", 2)) == 4 else 1.0); M._dip(0.55, 0.5)
		&"hound_bang": _play("h_bang", e.get("pos", A.chest), -4.0, randf_range(0.88, 1.1))
		&"wake": _flat("full", -5.0); _flat("light_back", -4.0)
		&"surge": _flat("dash", 0.0, 0.8); _flat("full", -8.0)
		&"blast": _flat("back", -3.0, 0.75); _flat("dash", -2.0, 0.7)
		&"pulled": _play("h_shellhit", e.get("pos", A.chest), -6.0, 0.6)
		&"pulled_gone": _play("fed", e.get("pos", A.chest), -6.0, 0.9)
		&"light": _flat("light_back", 1.0, 1.0, clampi(int(A.lights) - 3, 0, 2))
		&"dash": _flat("dash", -4.0, randf_range(0.96, 1.05))
		&"spray": _flat("fan", -13.0, randf_range(0.95, 1.06))
		&"ball_back": _flat("back", -4.0, randf_range(0.98, 1.03))
		&"wave": _flat("wave", 1.0)
		&"clear": _after("clear", -6.0, 0.7)
		&"done": _after("done", -4.0, 0.9)
		&"ram", &"miss":
			for x in A.enemies: if x.kind == &"rider" and (x.state == &"ram" or x.state == &"over") and x.st < 0.3 + float(type == &"miss") * 1.6: _play("jetpass", x.world(), -4.0 if type == &"miss" else -9.0, randf_range(0.95, 1.08)); break

## After the last machine has broken: first the bang, then the glass.
func _after(n: String, db: float, wait: float) -> void: await get_tree().create_timer(wait, true, false, true).timeout; _flat(n, db)

func _boat_at() -> Vector3:
	for e in A.enemies: if e.kind == &"hound": return e.world()
	return A.chest + A.ahead * 25.0

func _pick(n: String, at := -1) -> AudioStream:
	var a: Array = _sfx[n]; if at >= 0: return a[mini(at, a.size() - 1)]
	var i := randi() % a.size(); if i == _last[n] and a.size() > 1: i = (i + 1 + randi() % (a.size() - 1)) % a.size()
	_last[n] = i; return a[i]
func _free() -> AudioStreamPlayer3D:
	var best := _one[0]; var score := -1e9
	for p in _one:
		if not p.playing: return p
		var q := p.get_playback_position() * 12.0 - p.volume_db; if q > score: score = q; best = p
	return best
func _play(n: String, w: Vector3, db: float, pitch := 1.0, at := -1) -> void: _start(_free(), _pick(n, at), w, db, pitch); _say(n)
func _other(n: String, w: Vector3, db: float, pitch := 1.0) -> void: _start(_free(), M._pick(n), w, db + 0.7 * linear_to_db(_far(w)), pitch); _say(n)
## Big hits go to a bus of their own: all the others step back for them
func _hit(n: String, w: Vector3, db: float, pitch: float, less: float, time: float) -> void:
	var p := _free(); _start(p, _pick(n), w, db, pitch); p.bus = &"Hit"; _say(n)
	if M._scene: M._scene.step_back(less, time)
func _start(p: AudioStreamPlayer3D, s: AudioStream, w: Vector3, db: float, pitch: float) -> void: p.bus = &"Fight"; _put(p, w); p.stream = s; p.volume_db = db; p.pitch_scale = pitch; p.play()
## At himself, in the middle of the picture.
func _flat(n: String, db: float, pitch := 1.0, at := -1) -> void: var p := _free(); p.bus = &"Fight"; p.position = Vector3(0, 0, -DIST); p.stream = _pick(n, at); p.volume_db = db; p.pitch_scale = pitch; p.play(); _say(n)
