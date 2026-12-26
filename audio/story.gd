extends Node
## STORY - the music of the chapters and the voice of the giant. audio.gd makes it when the game starts with --action, or at the first call.
## All of it comes from one melody of six notes (audio/src/story.py). In the game it always ends open; only at sunrise it comes home.
##   call_group("audio", "music", &"red", 0.6)       chapter: first, red, black, last, sunrise, or &"" = the music of the surf game. tension 0..1: how many layers play; -1 = by itself: it grows with the number of machines and falls back in the calm. Call it as often as you like, all is smooth
##   call_group("audio", "giant", &"near", place)    mood: far, near, call, or none. place = world (Vector3) or null = everywhere
##   call_group("audio", "story_shot", place)        the heavy gun of a Hound at night, once for each shot: direction, distance, echo from the coast
##   call_group("audio", "ship", amount)             the Harvester, 0 far .. 1 in the mouth (and in the tunnel: fire and steel). Call it in every frame; 2 s without a call and it fades away
const LAYERS := {&"first": ["base", "more"], &"red": ["low", "strings", "drums", "horns"], &"black": ["wide", "giant"], &"last": ["base", "full"], &"sunrise": ["theme"]}
## from which tension to which a layer comes in
const FROM := {&"first": [[-1.0, 0.0], [0.15, 0.7]], &"red": [[-0.6, 0.3], [0.08, 0.38], [0.32, 0.62], [0.62, 0.92]], &"black": [[-1.0, 0.0], [0.05, 0.6]], &"last": [[-1.0, 0.0], [0.2, 0.8]], &"sunrise": [[-1.0, 0.0]]}
const RISE := 1.3                      ## seconds, a layer comes with the machines
const FALL := 2.2                      ## and falls back slowly in the calm
const VOICES := {&"far": 3, &"near": 3, &"call": 2}
const GAIN := {&"first": 1.0, &"red": 1.25, &"black": 1.12, &"last": 1.4, &"sunrise": 1.12}      ## the last ride is the loudest music of the game
const VOICE_DB := {&"far": 0.0, &"near": -3.0, &"call": -1.0}
class Deck:
	var node: AudioStreamPlayer
	var sync: AudioStreamSynchronized
	var level := 0.0
	var layers: Array[float] = []
var M: Node
var chapter := &""
var tension := 0.0
var _decks := {}
var _voice: AudioStreamPlayer3D
var _voice2: AudioStreamPlayer3D
var _hum: AudioStreamPlayer
var _hum_level := 0.0
var _hum_want := 0.0
var _hum_t := 0.0
var _spot: Variant = null
var _sounds := {}
var _last := {}
var _auto := false
var _heat := 0.0
var speak := 0.0                       ## 0..1 the giant speaks: the sea steps back

var _guns: Array[AudioStreamPlayer3D] = []
var _gun_i := 0
var _gun_files: Array[AudioStream] = []
var _steel_files: Array[AudioStream] = []
var _steel: Array[AudioStreamPlayer3D] = []
var _steel_at := 0.0
var _ship := {}                        # name -> player
var _ship_level := {"s_engine": 0.0, "s_drink": 0.0, "s_fire": 0.0}
var _amount := 0.0
var _near := 0.0                       # _amount, smooth
var _seen := 0.0                       # 0 = nobody calls ship(): no sound at all
var _inside := 0.0                     # 0..1 he is in the tunnel
var _called := -9.0
var _by_story := false
var _t := 0.0

func setup(m: Node) -> void:
	M = m; name = "Story"; process_mode = Node.PROCESS_MODE_ALWAYS
	for c: StringName in LAYERS:
		var d := Deck.new(); d.sync = AudioStreamSynchronized.new(); d.sync.stream_count = LAYERS[c].size(); d.node = AudioStreamPlayer.new(); d.node.bus = &"Music"; d.node.volume_db = -80.0; d.node.stream = d.sync; add_child(d.node); _decks[c] = d
		for i in LAYERS[c].size(): d.sync.set_sync_stream(i, load("res://audio/music/%s_%s.ogg" % [c, LAYERS[c][i]])); d.sync.set_sync_stream_volume(i, -60.0); d.layers.append(0.0)
	for v: StringName in VOICES:
		var a: Array[AudioStream] = []
		for i in VOICES[v]: a.append(load("res://audio/sfx/g_%s_%d.wav" % [v, i + 1]))
		_sounds[v] = a; _last[v] = -1
	_voice = _mouth(); _voice2 = _mouth()
	for i in 6: _guns.append(_mouth()); _guns[i].bus = &"Ship"; _guns[i].panning_strength = 0.8
	for i in 3: _steel.append(_mouth()); _steel[i].bus = &"Ship"
	for i in 3: _gun_files.append(load("res://audio/sfx/s_gun_%d.wav" % (i + 1)))
	for i in 5: _steel_files.append(load("res://audio/sfx/s_steel_%d.wav" % (i + 1)))
	for n: String in _ship_level: var p := AudioStreamPlayer.new(); p.bus = &"Ship"; p.volume_db = -80.0; p.stream = load("res://audio/loops/%s.wav" % n); add_child(p); p.play(randf() * 10.0); p.stream_paused = true; _ship[n] = p
	_hum = AudioStreamPlayer.new(); _hum.bus = &"Giant"; _hum.volume_db = -80.0; _hum.stream = load("res://audio/loops/g_hum.wav"); add_child(_hum); _hum.play(); _hum.stream_paused = true

func _mouth() -> AudioStreamPlayer3D: var p := AudioStreamPlayer3D.new(); M._place(p); p.panning_strength = 0.55; p.bus = &"Giant"; M._room.add_child(p); return p

func music(c: StringName, t: float) -> void:
	_auto = t < 0.0
	if not _auto: tension = clampf(t, 0.0, 1.0)
	if c == chapter: return
	chapter = c
	if not _decks.has(c): return
	var d: Deck = _decks[c]
	if d.level > 0.02: return                  # it is still there: it only comes back
	d.node.stream_paused = false; d.node.play()
	for i in d.layers.size(): d.layers[i] = _want(c, i)

func giant(mood: StringName, place: Variant = null) -> void:
	var wait: float = M._scene.voice_wait(mood) if M._scene else 0.0
	if wait < 0.0: return
	if wait > 0.0: _late = [mood, place, wait]; return
	_giant_now(mood, place)
var _late: Array = []                  # a voice that waits for the water
func _giant_now(mood: StringName, place: Variant, less := 0.0) -> void:
	_spot = place if place is Vector3 else null
	if not VOICES.has(mood): _hum_want = 0.0; _hum_t = 0.0; return
	_hum_want = {&"far": 0.35, &"near": 0.8, &"call": 1.0}[mood]; _hum_t = 14.0
	var a: Array = _sounds[mood]; var i := randi() % a.size()
	if i == _last[mood]: i = (i + 1) % a.size()
	_last[mood] = i; var p := _voice if not _voice.playing else _voice2; p.stream = a[i]; p.volume_db = VOICE_DB[mood] + less; p.pitch_scale = 1.0; _aim(p); p.play()

func story_shot(place: Vector3) -> void:
	var p := _guns[_gun_i]; _gun_i = (_gun_i + 1) % _guns.size(); var d := place.distance_to(Sim.cam_transform.origin); p.stream = _gun_files[_gun_i % _gun_files.size()]; p.volume_db = -2.5 + 0.8 * linear_to_db(minf(1.0, 30.0 / maxf(d, 1.0))) + randf_range(-1.0, 0.5); p.pitch_scale = randf_range(0.92, 1.04); _put(p, place); p.play()

func ship(amount: float) -> void: _amount = clampf(amount, 0.0, 1.0); _called = _t; _by_story = true

## The ship: far away only its heart, near him the water that it drinks, inside fire and steel.
func _harvester(d: float, hold: bool) -> void:
	if not _by_story: _look()                    # nobody has called ship() yet: the place in the last ride tells it
	var there := _t - _called < 2.0 or _by_story and _ship_here()      # while the ship is there it never dies away, also when nobody calls
	if not there: _amount = 0.0
	_near += (_amount - _near) * (1.0 - exp(-d / 0.5)); _inside = move_toward(_inside, 1.0 if _amount > 0.96 else 0.0, d / (1.6 if _amount > 0.96 else 2.5)); _seen = move_toward(_seen, 1.0 if there else 0.0, d / 2.0); var a := _near; var fire := smoothstep(0.0, 1.0, _inside)
	_loop("s_engine", 1.5 * _seen * pow(0.05 + 0.95 * a, 0.65) * (1.0 - 0.25 * fire), 0.94 + 0.10 * a, d, hold)
	_loop("s_drink", 1.8 * smoothstep(0.12, 0.95, a) * a * (1.0 - 0.55 * fire), 0.92 + 0.12 * a, d, hold)
	_loop("s_fire", 2.0 * fire, 1.0, d, hold)
	for p in _steel: if p.stream_paused != hold: p.stream_paused = hold
	for p in _guns: if p.stream_paused != hold: p.stream_paused = hold
	_steel_at -= d * (0.25 * smoothstep(0.55, 0.9, a) + fire)
	if _steel_at < 0.0 and not hold: _steel_at = randf_range(0.8, 2.2); var p := _steel[randi() % 3]; if not p.playing: p.stream = _steel_files[randi() % 5]; p.volume_db = lerpf(-9.0, -1.0, fire) + randf_range(-3.0, 0.0); p.pitch_scale = randf_range(0.8, 1.12); var x := randf_range(-3.4, 3.4); p.position = Vector3(x, 0.0, -sqrt(16.0 - x * x)); p.play()

func _loop(n: String, want: float, pitch: float, d: float, hold: bool) -> void:
	var p: AudioStreamPlayer = _ship[n]; var l: float = _ship_level[n]; l += (want - l) * (1.0 - exp(-d / 0.25)); _ship_level[n] = l; var on := (l > 0.002 or want > 0.002) and not hold
	if p.stream_paused == on: p.stream_paused = not on
	if on: p.volume_db = linear_to_db(maxf(l, 0.0001)); p.pitch_scale = pitch * M._pitch()

func _ship_here() -> bool:
	var s := get_tree().get_first_node_in_group(&"story"); var c: Object = s.get("C") if s else null; var ride: Object = c.get("ride") if c else null
	return ride != null and ride.get("phase") in [&"wake", &"line"]
func _look() -> void:
	var s := get_tree().get_first_node_in_group(&"story"); var c: Object = s.get("C") if s else null; var ride: Object = c.get("ride") if c else null
	if ride == null or ride.get("phase") == null: return
	var q := 0.0; var m: float = ride.get("d")
	match ride.get("phase"):
		&"far": q = 0.10
		&"wake": q = 0.22
		&"line": q = lerpf(0.18, 1.0, pow(smoothstep(-260.0, 0.0, m), 1.6)) if m < 0.0 else 1.0 - smoothstep(128.0, 150.0, m)
		&"free": q = 0.16 * (1.0 - smoothstep(4.0, 20.0, float(ride.get("_t"))))
	_amount = q; _called = _t

func _put(p: AudioStreamPlayer3D, w: Vector3) -> void: var q: Vector3 = Sim.cam_transform.affine_inverse() * w; q = q.normalized() * 4.0 if q.length() > 0.5 else Vector3(0, 0, -4); p.position = q

func _aim(p: AudioStreamPlayer3D) -> void:
	var q := Vector3(0, 0, -1)
	if _spot != null: q = Sim.cam_transform.affine_inverse() * (_spot as Vector3)
	q = (q.normalized() if q.length() > 0.5 else Vector3(0, 0, -1)) * 4.0
	if p.position.distance_squared_to(q) > 0.002: p.position = q

func _want(c: StringName, i: int) -> float: var f: Array = FROM[c][i]; return smoothstep(f[0], f[1], tension)
func active() -> float: return 1.0 if _decks.has(chapter) or chapter == &"none" or M._scene and M._scene.silent() else 0.0
## How much a bus steps back when the giant speaks.
func scale(b: StringName) -> float:
	match b:
		&"Music": return lerpf(1.0, 0.5, speak) * lerpf(1.0, 0.72, _inside)      # in the tunnel fire and steel need room
		&"Sea", &"Wind", &"Board": return lerpf(1.0, 0.5, speak) * (0.8 if chapter == &"last" else 1.0) * lerpf(1.0, 0.75, _inside)
		&"Fight", &"Ship": return lerpf(1.0, 0.55, speak)
	return 1.0
## Tension of a fight: a Gull counts one, a Rider two, the Hound four; five are the most.
func _machines() -> float:
	var A: Node = M._fight.A if M._fight else null
	if A == null or not A.on_wave: return 0.0
	var n := 0.0
	for e in A.enemies: n += {&"rider": 2.0, &"hound": 4.0}.get(e.kind, 1.0)
	return clampf(n / 5.0, 0.0, 1.0)

func update(d: float, stop: bool) -> void:
	_t += d
	if _auto: tension = _machines()
	if M._scene and M._scene.tension >= 0.0: tension = M._scene.tension      # Red tide: grows with the machines and the step of the Hound
	if _late.size() and not stop:
		_late[2] -= d
		if _late[2] <= 0.0 or _late[2] < 98.5 and M._scene and _late[2] > 50.0 and M._scene.guns_over(): var l := _late; _late = []; _giant_now(l[0], l[1], 0.0 if l[2] > 50.0 else -4.0)
	_heat += (tension - _heat) * (1.0 - exp(-d / 1.2)); var no_drums: float = M._scene.no_drums if M._scene else 0.0
	for c: StringName in _decks:
		var k: Deck = _decks[c]; var want := 1.0 if c == chapter else 0.0
		if k.level < 0.001 and want == 0.0:
			if k.node.playing or k.node.stream_paused: k.node.stop(); k.node.stream_paused = false
			continue
		k.level = move_toward(k.level, want, d / (2.5 if want > k.level else 3.5)); k.node.volume_db = linear_to_db(maxf(sin(k.level * PI * 0.5) * M._mus_duck * GAIN[c] * (lerpf(1.55, 1.35, _heat) if c == &"red" else 1.0), 0.0001)); k.node.stream_paused = stop and M._gate <= 0.0
		for i in k.layers.size():
			var w := _want(c, i); k.layers[i] = lerpf(k.layers[i], w, 1.0 - exp(-d / (RISE if w > k.layers[i] else FALL))); k.sync.set_sync_stream_volume(i, linear_to_db(maxf(k.layers[i] * (1.0 - no_drums if c == &"red" and i >= 2 else 1.0), 0.001)))
	var hold: bool = stop and M._gate <= 0.0; var on := _voice.playing or _voice2.playing; speak += ((1.0 if on and not stop else 0.0) - speak) * (1.0 - exp(-d / (0.8 if on else 1.5)))
	for p: AudioStreamPlayer3D in [_voice, _voice2]:
		if p.stream_paused != hold: p.stream_paused = hold
		if p.playing and _spot != null: _aim(p)
	_harvester(d, hold)
	_hum_t -= d
	if _hum_t < 0.0: _hum_want = 0.0
	_hum_level += (_hum_want - _hum_level) * (1.0 - exp(-d / 2.2)); var h := _hum_level > 0.002 and not hold
	if _hum.stream_paused == h: _hum.stream_paused = not h
	if h: _hum.volume_db = linear_to_db(_hum_level) + 3.0
