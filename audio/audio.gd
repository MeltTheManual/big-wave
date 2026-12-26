extends Node
## AUDIO - all sound and music. Reads Sim, writes only sound. Other modules use:
##   get_tree().call_group("audio", "play_ui", &"move")        move, select, back, start, record
##   get_tree().call_group("audio", "set_volume", &"Master", 0.8)     Master, World (all of the game), Sea, Board, Wind, Impact, UI, Music; 1 = normal level
##   get_tree().call_group("audio", "set_muted", true)
## Loops play all the time and only their level, pitch and place change, always with a time constant: no click, no jump. The names of the files are in res://audio/loops and res://audio/sfx (built by audio/src/build.py).
## Placed sounds stand in a small world of their own (never drawn) with a listener that looks to -z. So "x = right in the picture", and the game camera is not needed or changed.
const Sense := preload("res://audio/sense.gd")
const VMAX := 31.0
## name: [bus, placed, level in dB when the curve is 1]. All loops have the same loudness (-23 LUFS) in the file.
const LOOPS := {
	"sea_calm": ["Sea", false, -2.0], "laps": ["Board", false, -3.0], "wave_far": ["Sea", true, 2.0], "wave_near": ["Sea", true, 6.5], "white": ["Sea", true, 3.0], "tube": ["Impact", false, 5.0],
	"wind_light": ["Wind", false, -5.0], "wind_speed": ["Wind", false, 1.5], "board_slow": ["Board", false, -3.0], "board_fast": ["Board", false, 7.0], "carve": ["Board", true, 3.0], "under": ["Under", false, 4.0]}
## set: [number of files, level in dB]
const SETS := {"lip": [8, 0.0], "lip_far": [5, 0.0], "splash_s": [6, 0.0], "splash_m": [6, 0.0], "splash_l": [6, 0.0], "slap": [8, 0.0], "spray": [6, 0.0], "takeoff": [4, 0.0], "whoosh": [6, 0.0], "wipe": [3, 0.0], "tumble": [4, 0.0], "surface": [3, 0.0],
	"spit": [3, 0.0], "drips": [5, 0.0], "paddle": [6, 0.0], "sit": [2, 0.0], "stand": [2, 0.0], "pump": [4, 0.0], "gull": [6, 0.0], "note": [1, 0.0], "bank": [3, 0.0], "fail": [1, 0.0], "special": [1, 0.0], "ui_move": [2, 0.0], "ui_select": [1, 0.0], "ui_start": [1, 0.0], "ui_record": [1, 0.0]}
const SCALE := [0, 2, 4, 7, 9, 12, 14, 16, 19]     # C major pentatonic, the key of the music
const DIST := 4.0                                   # placed sounds stand on a circle around the listener; their level is set here and not by distance

class Loop:
	var node: Node
	var gain := 1.0
	var target := 0.0
	var level := 0.0
	var up := 0.15
	var down := 0.25
	var pitch := 1.0
	var sent := -1.0
	var sent_pitch := 1.0
	var pan := 0.0
	var sent_pan := 0.0
	var idle := 0.0
	var drift := 0.0

var sense := Sense.new()
var ready_to_play := false
var info := {}                     ## numbers for tests
var _loops := {}
var _sfx := {}
var _last := {}
var _room: SubViewport
var _voices: Array[AudioStreamPlayer3D] = []
var _ui: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _sync: AudioStreamSynchronized
var _user := {&"Master": 1.0, &"World": 1.0, &"Sea": 1.0, &"Board": 1.0, &"Wind": 1.0, &"Impact": 1.0, &"UI": 1.0, &"Music": 1.0}
var _bus := {}
var _muted := false
var _gate := 0.0
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _odd := false
var _was := &""
var _air := 0.0
var _tube := 0.0
var _under := 0.0
var _under_in := -1.0
var _wiped := false
var _since := 9.0
var _side := 0.0
var _speed := 0.0
var _carve := 0.0
var _carved := false
var _press := 1.0          # how hard the water presses on the hull, about 1; follows the small waves
var _deep := 0.0
var _foam := 0.0
var _spray_at := 0.0
var _lip_at := 1.0
var _slap_at := 1.0
var _gull_at := 6.0
var _paddle_at := 0.0
var _paddle_side := 1.0
var _hand := 0.0
var _sat := true
var _rate := 1.0
var _sim_t := 0.0
var _spin := 0.0
var _turned := 0.0
var _q := Quaternion.IDENTITY
var _duck := 1.0
var _duck_to := 1.0
var _duck_t := 0.0
var _mus_duck := 1.0
var _calm := 0.0
var _drive := 0.0
var _hot := 0.0
var _mult := 1.0
var _cue_at := 0.0
var _g := PackedFloat32Array([0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5])   # four slow random curves: goal, step, value
var _lp_world: AudioEffectLowPassFilter
var _lp_sea: AudioEffectLowPassFilter
var _reverb: AudioEffectReverb
var _cut_world := 20000.0
var _cut_sea := 20000.0
var _wet := 0.0
var _fight: Node = null            ## sounds of the action (only with --action)
var _story: Node = null            ## music of the chapters and the giant (with --action, or at the first call)
var _own := 1.0
var _scene: Node = null            ## what the sound reads from the story by itself (audio/scene.gd)
var _slow_for := 0.0
var _look_t := 0.0

func _ready() -> void:
	add_to_group("audio"); process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 50; _rng.randomize()
	_make_buses()
	_room = SubViewport.new(); _room.own_world_3d = true; _room.size = Vector2i(2, 2); _room.render_target_update_mode = SubViewport.UPDATE_DISABLED; _room.audio_listener_enable_3d = true; _room.disable_3d = false; add_child(_room)
	var ear := Camera3D.new(); _room.add_child(ear); ear.current = true              # the engine needs a camera to place sounds; this one never draws
	for n: String in LOOPS: _loops[n] = _make_loop(n, LOOPS[n])
	for n: String in SETS:
		var list: Array[AudioStream] = []
		for i in SETS[n][0]:
			var s := load("res://audio/sfx/%s_%d.wav" % [n, i + 1]) as AudioStream
			if s: list.append(s)
		_sfx[n] = list; _last[n] = -1
	for i in 14: var p := AudioStreamPlayer3D.new(); _place(p); _room.add_child(p); _voices.append(p)
	for i in 5: var p := AudioStreamPlayer.new(); p.bus = &"UI"; add_child(p); _ui.append(p)
	_sync = AudioStreamSynchronized.new(); _sync.stream_count = 2; _sync.set_sync_stream(0, load("res://audio/music/calm.ogg")); _sync.set_sync_stream(1, load("res://audio/music/drive.ogg")); _sync.set_sync_stream_volume(0, -60.0); _sync.set_sync_stream_volume(1, -60.0)
	_music = AudioStreamPlayer.new(); _music.stream = _sync; _music.bus = &"Music"; add_child(_music); _music.play()
	Sim.event.connect(_on_event); _q = Sim.rider.basis.get_rotation_quaternion(); _sat = Sim.rider.sit > 0.5; _sim_t = Sim.time; sense.update(true); _was = Sim.state; ready_to_play = true
	if Shot.arg("action") != "" or Shot.arg("story") != "": _get_fight(); _get_story()

## The action game: audio/fight.gd and audio/story.gd. Without the modules action/ or story/ nothing of this is loaded and the surf game stays as it was.
func _get_fight() -> void:
	if _fight: return
	for n: String in ["Fight", "Warn", "Hit"]: var i := AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, n); AudioServer.set_bus_send(i, "World"); _bus[StringName(n)] = i
	_fight = (load("res://audio/fight.gd") as GDScript).new(); add_child(_fight); _fight.setup(self)
## Looks two times in a second if the fight or the story has been added (that happens behind the loading picture).
func _look_for_modules(d: float) -> void:
	_look_t -= d
	if _look_t > 0.0 or (_fight and _story): return
	_look_t = 0.5; var tr := get_tree(); var act := tr.get_node_count_in_group(&"action") > 0; var tale := tr.get_node_count_in_group(&"story") > 0
	if act: _get_fight()
	if act or tale: _get_story()

func _make_buses() -> void:
	for d: Array in [["World", "Master"], ["Sea", "World"], ["Board", "World"], ["Wind", "World"], ["Impact", "World"], ["Under", "Master"], ["Music", "Master"], ["UI", "Master"]]:
		var i := AudioServer.get_bus_index(d[0])
		if i < 0: i = AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, d[0])
		AudioServer.set_bus_send(i, d[1])
	for i in AudioServer.bus_count: _bus[StringName(AudioServer.get_bus_name(i))] = i
	for b: StringName in [&"Master", &"World", &"Sea"]:
		while AudioServer.get_bus_effect_count(_bus[b]): AudioServer.remove_bus_effect(_bus[b], 0)
	_lp_sea = AudioEffectLowPassFilter.new(); _lp_sea.cutoff_hz = 20000.0; _lp_sea.resonance = 0.5; AudioServer.add_bus_effect(_bus[&"Sea"], _lp_sea)
	_lp_world = AudioEffectLowPassFilter.new(); _lp_world.cutoff_hz = 20000.0; _lp_world.resonance = 0.5; _lp_world.db = AudioEffectFilter.FILTER_24DB; AudioServer.add_bus_effect(_bus[&"World"], _lp_world)
	_reverb = AudioEffectReverb.new(); _reverb.room_size = 0.42; _reverb.damping = 0.55; _reverb.spread = 0.9; _reverb.hipass = 0.12; _reverb.predelay_msec = 18.0; _reverb.predelay_feedback = 0.25; _reverb.dry = 1.0; _reverb.wet = 0.0; AudioServer.add_bus_effect(_bus[&"World"], _reverb)
	var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -1.6; lim.pre_gain_db = -2.2; lim.release = 0.12; AudioServer.add_bus_effect(_bus[&"Master"], lim)
	AudioServer.set_bus_effect_enabled(_bus[&"World"], 1, false)      # only the reverb sleeps. The filters stay on, fully open: to switch one on makes a click of one sample

func _place(p: AudioStreamPlayer3D) -> void:
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED; p.attenuation_filter_cutoff_hz = 20500.0; p.attenuation_filter_db = 0.0; p.max_distance = 0.0; p.panning_strength = 1.0; p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED; p.max_db = 6.0; p.position = Vector3(0, 0, -DIST)

func _make_loop(n: String, d: Array) -> Loop:
	var l := Loop.new(); var s := load("res://audio/loops/%s.wav" % n) as AudioStream; l.gain = db_to_linear(d[2]); l.drift = _rng.randf() * TAU
	if d[1]: var p := AudioStreamPlayer3D.new(); _place(p); l.node = p
	else: l.node = AudioStreamPlayer.new()
	l.node.bus = d[0]; l.node.stream = s; l.node.volume_db = -80.0; (_room if d[1] else self).add_child(l.node)
	if s: l.node.play(_rng.randf() * s.get_length() * 0.95); l.node.stream_paused = true
	return l

# ---- public
func set_volume(bus: StringName, v: float) -> void: _user[bus] = clampf(v, 0.0, 1.0)
func set_muted(on: bool) -> void: _muted = on
## chapter: first, red, black, last, sunrise, &"" = music of the surf game. tension 0..1
func music(chapter: StringName, tension := 0.0) -> void: _get_story().music(chapter, tension)
## mood: far, near, call, none. place = world or null = everywhere
func giant(mood: StringName, place: Variant = null) -> void: _get_story().giant(mood, place)
## the heavy gun of a Hound at night, once for each shot
func story_shot(place: Vector3) -> void: _get_story().story_shot(place)
## the Harvester: 0 far .. 1 in the mouth and in the tunnel. Call it in every frame
func ship(amount: float) -> void: _get_story().ship(amount)
## shot n (1, 2, 3 ...) hits the giant
func giant_struck(place: Vector3, n: int) -> void: _get_story(); _scene.giant_struck(place, n)
## steel in the tunnel: how = sign, strike, touch
func ship_tooth(place: Vector3, how: StringName) -> void: _get_story(); _scene.ship_tooth(place, how)
## the lock at its end: how = sign, shot, giant, open
func ship_lock(place: Vector3, how: StringName) -> void: _get_story(); _scene.ship_lock(place, how)
func _get_story() -> Node:
	if _story: return _story
	var i := AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, "Giant"); AudioServer.set_bus_send(i, "World"); _bus[&"Giant"] = i
	i = AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, "Ship"); AudioServer.set_bus_send(i, "World"); _bus[&"Ship"] = i
	_story = (load("res://audio/story.gd") as GDScript).new(); add_child(_story); _story.setup(self); _scene = (load("res://audio/scene.gd") as GDScript).new(); add_child(_scene); _scene.setup(self); return _story
func play_ui(n: StringName) -> void:
	match n:
		&"move": _cue("ui_move", -13.0, 1.0, true)
		&"select": _cue("ui_select", -10.0)
		&"back": _cue("ui_select", -12.0, 0.75)
		&"start": _cue("ui_start", -7.0)
		&"record": _cue("ui_record", -6.0)

# ---- frame
func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01); _t += real; var r := Sim.rider; var stop := Sim.paused or get_tree().paused
	_gate = move_toward(_gate, 0.0 if stop else 1.0, real / (0.35 if stop else 0.6)); _slow_motion(real)
	for i in 4: _wander(i, real)
	if not stop:
		_odd = not _odd
		if _odd: sense.update()                      # every second frame is enough, all curves are smoothed
		_state(r, real)
		if _odd: sense.peak = 0.0
	if Sim.state != _was:
		if Sim.state == &"over": _cue("bank", -12.0)
		_was = Sim.state
	_look_for_modules(real)
	if _fight: _fight.update(real, stop)
	if _scene: _scene.update(real, stop)
	if _story: _story.update(real, stop)
	_mix(r, real); _music_mix(r, real, stop); _buses(real)
	for n: String in _loops: _push(_loops[n], real)

## Pictures in slow motion: all sounds of the world become a little lower and slower. The game time against the real time tells how slow it is.
func _slow_motion(real: float) -> void:
	var step := Sim.time - _sim_t; _sim_t = Sim.time; var q := clampf(step / maxf(real, 0.0005), 0.3, 1.0) if step >= 0.0 and real < 0.045 else 1.0
	if Sim.paused: q = 1.0
	if _fight:                                                   # a hit stop is shorter than 0.15 s: the sea must not wobble for it
		_slow_for = _slow_for + real if q < 0.9 else 0.0
		if _slow_for < 0.16: q = 1.0
	_rate += ((1.0 if q > 0.9 else q) - _rate) * (1.0 - exp(-real / 0.18))

## Slow random curves (gusts). Not a sine, so it does not sound like a machine.
func _wander(i: int, d: float) -> void:
	var o := i * 3; var hz: float = [0.12, 0.35, 1.6, 0.05][i]
	if _rng.randf() < d * hz: _g[o] = _rng.randf()
	var k := 1.0 - exp(-d * hz * 4.0); _g[o + 1] += (_g[o] - _g[o + 1]) * k; _g[o + 2] += (_g[o + 1] - _g[o + 2]) * k

func _state(r: Object, d: float) -> void:
	var mode: StringName = r.mode; var ex := func(tau: float) -> float: return 1.0 - exp(-d / tau)
	if _wiped and mode != &"wipeout": _come_up()
	if _under_in >= 0.0:
		_under_in -= d
		if _under_in < 0.0: _under = 1.0; _shot("tumble", -5.0, 0.0, 0.9, &"Under"); _under_in = -1.0
	if _under > 0.5 and _rng.randf() < d * 1.6: _shot("tumble", -10.0, _rng.randf_range(-0.5, 0.5), _rng.randf_range(0.75, 1.1), &"Under")
	_since += d; var air := mode == &"air"; _air += ((1.0 if air else 0.0) - _air) * ex.call(0.28 if air else 0.06); var ins: float = 0.0 if mode == &"wipeout" else r.tube.get("inside", 0.0); _tube += (ins - _tube) * ex.call(0.3 if ins > _tube else 0.16)
	_speed += (clampf(r.speed / VMAX, 0.0, 1.0) - _speed) * ex.call(0.12); var lean: float = r.lean if absf(r.lean) > 0.03 else r.steer; _side += (clampf(-lean * 2.5, -1.0, 1.0) - _side) * ex.call(0.1); _foam += (clampf(r.foam, 0.0, 1.0) - _foam) * ex.call(0.12)
	var touch: bool = mode == &"ride" or mode == &"tube"; var cv: float = clampf(r.carve, 0.0, 1.0) if touch else 0.0; _carve += (cv - _carve) * ex.call(0.05 if cv > _carve else 0.18)
	# a turn begins to bite: one burst of spray
	_spray_at -= d
	if cv > 0.45 and not _carved and _spray_at < 0.0: _carved = true; _spray_at = _rng.randf_range(0.5, 0.9); _shot("spray", linear_to_db(0.25 + 0.6 * _speed) - 5.0, 0.6 * _side, _rng.randf_range(0.9, 1.12), &"Board")
	elif cv < 0.3: _carved = false
	# small waves: the hull sinks in and comes up again, so the rush of the water is never even. A quick dip is a slap
	var deep: float = r.draft if touch else 0.0; var fall := (deep - _deep) / d; _deep = deep; _press += (clampf(0.55 + deep * 13.0, 0.5, 1.7) - _press) * ex.call(0.07)
	if touch and fall > 0.45 and r.speed > 6.0 and _slap_at < 1.2: _slap_at = _rng.randf_range(1.35, 2.6); _shot("slap", -17.0 + 8.0 * _speed + _rng.randf_range(-3.0, 2.0), _rng.randf_range(-0.25, 0.25), _rng.randf_range(0.82, 1.1), &"Board")
	_slap_at -= d * (0.25 + 2.2 * _speed + 1.6 * r.wobble) * (1.0 - _tube * 0.4)
	if _slap_at < 0.0:
		_slap_at = _rng.randf_range(0.35, 1.7)
		if touch and r.speed > 2.0: _shot("slap", -19.0 + 9.0 * _speed + _rng.randf_range(-6.0, 2.0), _rng.randf_range(-0.35, 0.35), _rng.randf_range(0.85, 1.15), &"Board")
	# lips that land, near and far
	if sense.peak > 0.12: _lip(sense.peak * 1.3, true)
	_lip_at -= d * (0.35 + 1.1 * sense.near)
	if _lip_at < 0.0: _lip_at = _rng.randf_range(0.5, 1.6); _lip(sense.near * _rng.randf_range(0.45, 1.1), false)
	# body on the board
	var sat: bool = r.sit > 0.5
	if sat != _sat and touch: _sat = sat; _shot("sit" if sat else "stand", -11.0, 0.0, _rng.randf_range(0.94, 1.06), &"Board")
	_paddle(r, touch, d); _rotation(r, air, d)
	_gull_at -= d * (1.0 - 0.8 * clampf(sense.near + _speed, 0.0, 1.0))
	if _gull_at < 0.0:
		_gull_at = _rng.randf_range(9.0, 30.0)
		if _under < 0.5 and _tube < 0.2: _shot("gull", _rng.randf_range(-27.0, -19.0), _rng.randf_range(-0.9, 0.9), _rng.randf_range(0.93, 1.06), &"Sea")

func _paddle(r: Object, touch: bool, d: float) -> void:
	_paddle_at -= d; var s := get_tree().get_first_node_in_group("surfer"); var hand := -1.0
	if s and "hand_water" in s: hand = s.get("hand_water")
	if hand >= 0.0:
		if hand > 0.5 and _hand <= 0.5 and _paddle_at < 0.0 and touch: _paddle_at = 0.25; _paddle_side = -_paddle_side; _shot("paddle", -13.0, 0.35 * _paddle_side, _rng.randf_range(0.92, 1.1), &"Board")
		_hand = hand
	elif touch and r.sit > 0.5 and r.speed > 0.4 and _paddle_at < 0.0: _paddle_at = _rng.randf_range(0.75, 1.05); _paddle_side = -_paddle_side; _shot("paddle", -13.0, 0.35 * _paddle_side, _rng.randf_range(0.92, 1.1), &"Board")

## One soft swing for each half turn of the board in the air.
func _rotation(r: Object, air: bool, d: float) -> void:
	var q: Quaternion = r.basis.get_rotation_quaternion(); var w := q.angle_to(_q) / d; _q = q
	if not air: _spin = 0.0; _turned = 2.0; return
	_spin += (minf(w, 20.0) - _spin) * (1.0 - exp(-d / 0.05))
	if _spin > 1.5: _turned += minf(_spin, 7.5) * d
	if _turned > PI: _turned -= PI; _shot("whoosh", linear_to_db(0.25 + 0.75 * clampf(_spin / 9.0, 0.0, 1.0)) - 9.0, _rng.randf_range(-0.4, 0.4), 0.85 + 0.3 * clampf(_spin / 12.0, 0.0, 1.0), &"Impact")

func _mix(r: Object, d: float) -> void:
	var dry := 1.0 - _under; var touch := 1.0 if (r.mode == &"ride" or r.mode == &"tube") else 0.0; var n := pow(sense.near, 1.5) * 1.25; var g0 := _g[2]; var g1 := _g[5]; var g2 := _g[8]; var sp := _speed; var far := clampf(0.18 + 0.75 * sense.far + 0.15 * r.alert, 0.0, 1.0)
	_duck_t -= d
	if _duck_t < 0.0: _duck_to = 1.0
	_duck += (_duck_to - _duck) * (1.0 - exp(-d / (0.015 if _duck_to < _duck else 0.14))); var dk := _duck
	_aim("sea_calm", (0.55 + 0.35 * g0) * dk * (1.0 - 0.45 * _air) * (1.0 - 0.75 * _tube) * (1.0 - 0.35 * sp), 0.4, 0.4)
	_aim("wave_far", far * (0.7 + 0.45 * g0) * dk * (1.0 + 0.25 * _air), 0.5, 0.5, 0.94 + 0.08 * g0, 0.55 * sense.far_pan * (1.0 - _tube))
	_aim("wave_near", n * (0.8 + 0.4 * g1) * dk * (1.0 - 0.35 * _air) * (1.0 - 0.35 * _tube), 0.12, 0.3, lerpf(1.1, 0.88, clampf(sense.height / 12.0, 0.0, 1.0)) + 0.04 * g2, 0.85 * sense.pan * (1.0 - 0.9 * _tube))
	_aim("white", clampf(0.9 * sense.wash + 0.45 * _foam * touch, 0.0, 1.2) * (0.75 + 0.4 * g1) * dk * (1.0 - 0.5 * _air), 0.18, 0.4, 0.96 + 0.08 * g1, 0.6 * sense.wash_pan * (1.0 - _tube))
	_aim("tube", _tube * (0.85 + 0.25 * g2), 0.25, 0.18, 0.96 + 0.08 * g1)
	_aim("wind_light", (0.35 + 0.65 * g0) * (1.0 - 0.6 * sp) * (1.0 - 0.8 * _tube) * dry, 0.4, 0.4, 0.95 + 0.1 * g1)
	_aim("wind_speed", pow(sp, 1.7) * 1.7 * (0.72 + 0.35 * g1 + 0.2 * g2) * (1.0 - 0.6 * _tube) * (1.0 - 0.25 * _air) * dry * (0.4 if _wiped else 1.0), 0.15, 0.25, 0.78 + 0.42 * sp + 0.05 * g2 + 0.12 * _air)
	# the board: silent at once when it leaves the water (a short tail of drops) and back at once at the landing
	var in_up := 0.006 if _since < 0.12 else 0.08; var out := 0.22 if touch < 0.5 else 0.14
	_aim("board_slow", touch * dry * smoothstep(0.02, 0.2, sp) * (1.0 - 0.75 * smoothstep(0.25, 0.6, sp)), in_up, out, 0.85 + 0.5 * sp)
	_aim("board_fast", touch * dry * pow(smoothstep(0.1, 0.85, sp), 0.9) * (0.8 + 0.3 * g2) * (0.45 + 0.55 * _press) * (1.0 + 0.3 * _foam), in_up, out, 0.80 + 0.4 * sp + 0.05 * _press)
	_aim("carve", touch * dry * pow(_carve, 1.2) * (0.25 + 0.95 * sp), 0.05, 0.2, 0.86 + 0.25 * _carve + 0.1 * sp, 0.6 * _side)
	_aim("laps", touch * dry * (1.0 - smoothstep(0.03, 0.16, sp)) * (0.75 + 0.4 * g1), 0.5, 0.35, 0.96 + 0.08 * g0)
	_aim("under", _under, 0.05, 0.1, 0.9 + 0.15 * g1)

func _aim(n: String, v: float, up: float, down: float, pitch := 1.0, pan := 0.0) -> void: var l: Loop = _loops[n]; l.target = maxf(v, 0.0); l.up = up; l.down = down; l.pitch = pitch; l.pan = clampf(pan, -1.0, 1.0)

func _push(l: Loop, d: float) -> void:
	l.level += (l.target - l.level) * (1.0 - exp(-d / (l.up if l.target > l.level else l.down)))
	if l.level < 0.0008 and l.target < 0.0008:
		l.idle += d
		if l.idle > 0.4 and not l.node.stream_paused: l.level = 0.0; l.sent = 0.0; l.node.volume_db = -80.0; l.node.stream_paused = true
		return
	if l.idle > 0.0: l.idle = 0.0; l.node.stream_paused = false
	elif l.node.stream_paused: l.node.stream_paused = false
	if absf(l.level - l.sent) > 0.004 * l.level: l.sent = l.level; l.node.volume_db = linear_to_db(l.level * l.gain)
	var p := l.pitch * _pitch(); l.sent_pitch += (p - l.sent_pitch) * (1.0 - exp(-d / 0.15))
	if absf(l.node.pitch_scale - l.sent_pitch) > 0.0015: l.node.pitch_scale = l.sent_pitch
	if l.node is AudioStreamPlayer3D:
		l.sent_pan += (l.pan - l.sent_pan) * (1.0 - exp(-d / 0.15)); var x := l.sent_pan * DIST
		if absf(l.node.position.x - x) > 0.01: l.node.position = Vector3(x, 0.0, -sqrt(maxf(DIST * DIST - x * x, 0.01)))

func _pitch() -> float: return lerpf(0.72, 1.0, smoothstep(0.35, 1.0, _rate))

func _music_mix(r: Object, d: float, stop: bool) -> void:
	var k := func(tau: float) -> float: return 1.0 - exp(-d / tau)
	var title := Sim.state == &"demo" or Sim.state == &"over"; var hot := 0.0
	if not title:
		if Sim.state == &"heat": hot = 0.65
		if r.alert > 0.75 or r.mode == &"tube": hot = 1.0
	_hot += (hot - _hot) * k.call(2.2 if hot > _hot else 4.0)
	var calm := 1.0 if title else lerpf(0.42, 0.2, clampf(_speed * 1.5, 0.0, 1.0)); calm *= 1.0 - 0.2 * _hot; _calm += (calm - _calm) * k.call(1.8); _drive = 0.30 * _hot
	var md := (0.55 if _duck_to < 1.0 else 1.0) * (1.0 - 0.75 * _under) * (1.0 - (0.0 if _story and _story.chapter == &"last" else 0.3) * _tube); _mus_duck += (md - _mus_duck) * k.call(0.06 if md < _mus_duck else 0.5)
	if _story: _own = move_toward(_own, 1.0 - _story.active(), d / 2.5)       # the music of a chapter takes the place of the surf music
	_sync.set_sync_stream_volume(0, linear_to_db(maxf(_calm * _mus_duck * _own, 0.0001))); _sync.set_sync_stream_volume(1, linear_to_db(maxf(_drive * _mus_duck * _own, 0.0001)))
	if stop and _gate <= 0.0:
		if not _music.stream_paused: _music.stream_paused = true
	elif _music.stream_paused: _music.stream_paused = false

func _buses(d: float) -> void:
	var w := lerpf(lerpf(20000.0, 11000.0, _air), 420.0, _under); _cut_world = exp(lerpf(log(_cut_world), log(w), 1.0 - exp(-d / (0.04 if _under > 0.5 else 0.12)))); _filter(_lp_world, _cut_world)
	var s := lerpf(20000.0, 1500.0, _tube); _cut_sea = exp(lerpf(log(_cut_sea), log(s), 1.0 - exp(-d / 0.12))); _filter(_lp_sea, _cut_sea)
	_wet += (0.34 * _tube - _wet) * (1.0 - exp(-d / 0.2)); var on := _wet > 0.0015; var i: int = _bus[&"World"]
	if on != AudioServer.is_bus_effect_enabled(i, 1): AudioServer.set_bus_effect_enabled(i, 1, on)
	if on and absf(_reverb.wet - _wet) > 0.001: _reverb.wet = _wet
	for b: StringName in _user:
		var v: float = pow(_user[b], 1.7)
		if b == &"Master": v *= 0.0 if _muted else 1.0
		if b == &"World" or b == &"Music": v *= _gate * _gate * (3.0 - 2.0 * _gate)
		if b == &"World" and Sim.state == &"demo": v *= 0.6
		if _fight: v *= _fight.scale(b)
		if _story: v *= _story.scale(b)
		if _scene: v *= _scene.scale(b)
		_bus_level(b, v, d)
	if _fight: _bus_level(&"Fight", _fight.scale(&"Fight") * (_story.scale(&"Fight") if _story else 1.0) * (_scene.scale(&"Fight") if _scene else 1.0), d)
	if _story: _bus_level(&"Ship", _story.scale(&"Ship") * (_fight.scale(&"Fight") / 0.84 if _fight else 1.0) * (_scene.scale(&"Ship") if _scene else 1.0), d)
	if _scene: _bus_level(&"Giant", _scene.scale(&"Giant"), d); _bus_level(&"Warn", _scene.scale(&"Warn"), d)
	_bus_level(&"Under", pow(_user[&"World"], 1.7) * _gate, d)

var _bus_now := {}
func _bus_level(b: StringName, v: float, d: float) -> void:
	var now: float = _bus_now.get(b, 0.0); now += (v - now) * (1.0 - exp(-d / 0.05))
	if absf(now - v) < 0.0005: now = v
	if now == _bus_now.get(b, -1.0): return
	_bus_now[b] = now; AudioServer.set_bus_volume_db(_bus[b], linear_to_db(maxf(now, 0.00001)))

func _filter(e: AudioEffectFilter, hz: float) -> void:
	if absf(e.cutoff_hz - hz) > hz * 0.004: e.cutoff_hz = hz

# ---- single sounds
func _pick(n: String) -> AudioStream:
	var a: Array = _sfx[n]
	if a.is_empty(): return null
	var i := _rng.randi() % a.size()
	if i == _last[n] and a.size() > 1: i = (i + 1 + _rng.randi() % (a.size() - 1)) % a.size()   # never the same twice
	_last[n] = i; return a[i]

func _shot(n: String, level_db: float, pan := 0.0, pitch := 1.0, bus := &"Impact") -> void:
	if level_db < -45.0 or not ready_to_play: return
	var s := _pick(n); if not s: return
	var v: AudioStreamPlayer3D = null; var old := -1.0
	for p in _voices:
		if not p.playing: v = p; break
	if not v:
		for p in _voices:                                        # all busy: the quietest one gives its place
			var q := p.get_playback_position() * 10.0 - p.volume_db
			if q > old: old = q; v = p
	var x := clampf(pan, -1.0, 1.0) * DIST; v.position = Vector3(x, 0.0, -sqrt(maxf(DIST * DIST - x * x, 0.01))); v.stream = s; v.bus = bus; v.volume_db = level_db + SETS[n][1]; v.pitch_scale = pitch * (1.0 if bus == &"Under" else _pitch()); v.play()

func _cue(n: String, level_db: float, pitch := 1.0, vary := false) -> void:
	var s := _pick(n); if not s: return
	var v := _ui[0]
	for p in _ui:
		if not p.playing: v = p; break
	v.stream = s; v.volume_db = level_db; v.pitch_scale = pitch * (_rng.randf_range(0.97, 1.03) if vary else 1.0); v.play()

func _lip(k: float, big: bool) -> void:
	k = clampf(k, 0.0, 1.1) * (1.0 - 0.45 * _air) * (0.4 if _under > 0.5 else 1.0)
	if k < 0.03: return
	var pan := 0.8 * sense.pan * (1.0 - _tube) + _rng.randf_range(-0.12, 0.12)
	if k > 0.22: _shot("lip", linear_to_db(k) - (0.0 if big else 3.0), pan, _rng.randf_range(0.86, 1.08) * lerpf(1.08, 0.92, clampf(sense.height / 13.0, 0.0, 1.0)), &"Sea")
	else: _shot("lip_far", linear_to_db(k) + 2.0, pan * 0.7, _rng.randf_range(0.88, 1.08), &"Sea")

func _dip(amount: float, time: float) -> void: _duck_to = amount; _duck_t = time

func _come_up() -> void:
	_wiped = false; _under_in = -1.0; _since = 0.0
	if _under > 0.5: _under = 0.0; _shot("surface", -5.0, 0.0, 1.0, &"Impact"); _shot("drips", -11.0, 0.0, 1.0, &"Impact")

func _on_event(type: StringName, e: Dictionary) -> void:
	match type:
		&"takeoff":
			var p: float = clampf(e.get("power", 0.6), 0.1, 1.0); _since = 0.0; _shot("takeoff", linear_to_db(0.3 + 0.7 * p) - 6.0, 0.3 * _side, _rng.randf_range(0.92, 1.08), &"Impact"); _shot("drips", -15.0 + 5.0 * p, 0.0, 1.0, &"Impact")
		&"land":
			if _wiped: return
			var k := clampf(pow(maxf(e.get("impact", 5.0), 0.0) / 19.0, 0.8), 0.1, 1.0); var rough: bool = e.get("quality", "clean") == "rough"; _since = 0.0; _air = minf(_air, 0.12)
			_shot("splash_l" if k > 0.62 else "splash_m" if k > 0.33 else "splash_s", linear_to_db(lerpf(0.45, 1.0, k)) - 1.0, 0.0, _rng.randf_range(0.93, 1.06) * lerpf(1.08, 0.94, k), &"Impact"); _shot("slap", -12.0 + 8.0 * k + (4.0 if rough else 0.0), _rng.randf_range(-0.2, 0.2), _rng.randf_range(0.8, 0.95), &"Impact")
			_shot("drips", -20.0 + 10.0 * k, _rng.randf_range(-0.3, 0.3), 1.0, &"Impact"); _dip(lerpf(0.85, 0.55, k), 0.22)
		&"wipeout":
			if _wiped: return
			_wiped = true; _shot("wipe", 0.0, 0.0, _rng.randf_range(0.93, 1.05), &"Impact"); _shot("splash_l", -5.0, _rng.randf_range(-0.4, 0.4), 0.85, &"Impact"); _under_in = 0.42; _dip(0.5, 0.35); _mult = 1.0; _cue("fail", -13.0)
		&"respawn": _come_up(); sense.update(true)
		&"lipHit": _shot("splash_m", linear_to_db(0.3 + 0.4 * float(e.get("power", 0.6))) - 3.0, 0.3 * _side, _rng.randf_range(0.95, 1.1), &"Impact")
		&"pump": _shot("pump", linear_to_db(clampf(e.get("power", 0.5), 0.05, 1.0)) - 12.0, 0.0, _rng.randf_range(0.93, 1.1), &"Board")
		&"tubeOut": if e.get("spit", true): _shot("spit", -3.0, 0.0, _rng.randf_range(0.93, 1.06), &"Impact"); _shot("drips", -10.0, 0.0, 1.0, &"Impact")
		&"lens": _shot("drips", linear_to_db(clampf(e.get("amount", 0.5), 0.05, 1.0)) - 13.0, _rng.randf_range(-0.4, 0.4), 1.0, &"Impact")
		&"trick": _shot("whoosh", -15.0, 0.0, 1.15, &"Impact")
		&"combo": _mult = maxf(e.get("mult", 1.0), 1.0)
		&"score":
			if _t > _cue_at: _cue_at = _t + 0.4; var i := clampi(roundi(_mult) - 1, 0, 6); _notes([i, i + 2], -17.0)
		&"bank":
			if e.get("points", 0) > 0: _cue("bank", -13.0, 1.0); _mult = 1.0
		&"special": if e.get("on", false): _cue("special", -11.0)

## Small notes of a wooden bar instrument in the key of the music. They wait a moment, so the landing does not hide them.
func _notes(steps: Array, level_db: float) -> void:
	await get_tree().create_timer(0.14, true, false, true).timeout
	for i: int in steps: _cue("note", level_db, pow(2.0, SCALE[clampi(i, 0, SCALE.size() - 1)] / 12.0)); await get_tree().create_timer(0.085, true, false, true).timeout
