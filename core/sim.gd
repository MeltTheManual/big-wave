extends Node
## SIM - the one source of truth for the whole game: waves, rider, camera, score, events.
## All other modules read it and never write to it. Two ways to run:
##   native   the C++ core (class SurfCore, native/) with real input. The normal game.
##   mock     a recorded ride (core/mock/auto.json, drive.json), for exact, repeatable pictures (--ride=auto)
## Order in each frame: Sim._process (priority -100) steps the game and writes the global shader parameters, then all others run.
## Command line (after "--"): --ride=auto|drive  recorded ride    --mode=free|heat  start a ride at once    --bot=1  the autopilot plays    --seed=7    --start=12  seconds to play before the first picture
##   --keys=1:+W,8:+D,8.5:-D,20:+J,20.3:-J  play these keys (W S A D, J = jump) at these game times instead of the real ones    --events=1  print all events with their game time
##   --fall=17.5  he falls at this game time, by the normal rules, whatever he does (a bot ride or a ride with real keys). Then the ride goes on
## In a pause nothing moves: paused = true, all fields keep their values.

signal event(type: StringName, data: Dictionary)   ## dash {pos, vel, speed}, spitSoon {time}, spit {pos, vel}, tubeDanger {time}, takeoff, land, trick, wipeout, respawn, line, lineEnd, tubeIn, tubeOut, lipHit, lens, pump, score, combo, bank, special, tooLow, state, pause, wipeHit {pos, vel, speed, power 0..1, white 0..1} = he hits the water in a fall, surface {pos, vel} = he comes up
signal state_changed(state: StringName)            ## demo, free, heat, over

const SUN_DIR := Vector3(-0.550738, 0.420564, -0.720967)   ## direction to the sun, also used by the light of the world module
const NWAVES := 8
const HEAT := 120.0                                        ## seconds of a heat

class Rider:
	var pos := Vector3.ZERO            ## board centre at the water line, world
	var vel := Vector3.ZERO
	var basis := Basis.IDENTITY        ## of the BOARD: +z = nose, +y = deck up, +x = left side when he looks to the nose. Holds roll, spin and flip
	var mode := &"ride"                ## ride, air, tube, wipeout
	var mode_time := 0.0
	var rest := Vector2.ZERO           ## rest coordinate (x, zr)
	var speed := 0.0                   ## m/s through the water
	var steer := 0.0                   ## -1..1, + = right
	var lean := 0.0                    ## rad, + = right
	var carve := 0.0                   ## 0..1 rail pressure
	var slip := 0.0
	var crouch := 0.4
	var pump := 0.0
	var stall := 0.0
	var sit := 1.0                     ## 1 = he sits on the board (rest), 0 = he stands
	var draft := 0.05                  ## depth of the hull in the water, m
	var wobble := 0.0                  ## 0..1 balance trouble
	var alert := 0.0                   ## 0 = calm sea, 1 = a real wave is near
	var air := {}                      ## time, height, vy, spin, flip, land_in
	var trick := {}                    ## {} or id, name, t 0..1, dir, spin, flip
	var tube := {}                     ## inside 0..1, roof, depth, time; level 0 (mouth) .. 1 (deepest), spit = seconds until the wave spits him out (-1 = not yet), danger 0..1 = the warning (1.8 s with assist, else 1 s) before the white water takes him; it stays until he is out of the deep part or falls
	var line := {}                     ## {} or side (+1 / -1 along x), time, height 0..1: he rides along a wave
	var dash := 0.0                    ## 0..1: how strong the dash is at this moment (0.6 s, soft start and end)
	var safe := 0.0                    ## seconds in which nothing can make him fall (2 s after Sim.rescue)
	var fall := {}                     ## {} or in a wipeout: time, hit = seconds since he hit the water (-1 = he still flies), depth in m under the water, white 0..1 white water around him, spin 0..TAU = rad that he has rolled over (forward, about the axis across his speed) since the hit, vel (Vector3, m/s), reason: too deep, lip, whitewater, balance, trick (too late), sideways, angle, impact, hit
	var water_pos := Vector3.ZERO      ## the surface under him: position, normal, velocity of the water, b = breaking phase, H, ahead, y01, foam, lip, sky
	var water_normal := Vector3.UP
	var water_vel := Vector3.ZERO
	var b := 0.0
	var H := 0.0
	var ahead := 1000.0
	var y01 := 0.0
	var foam := 0.0
	var lip := 0.0
	var sky := 1.0

## Waves on command, for the director of the action. If nobody calls it the sea is as always. Waves always come in from the sea; the order only says how high the next ones grow.
class Waves:
	var native: Object = null
	var left := 0.0                    ## seconds left on the wave that he rides, 0 = he rides none
	## The next good wave in about `seconds` (waves come each 8 s, so up to 4 s earlier or later; not under 6 s). height 6.5..14 m. side +1 / -1 along x: where the long open face will be (seen from him, looking out to sea: +1 = right, key D), 0 = as it comes.
	## length = seconds of the ride, 0 = as always (26). tubes = [[at, seconds], ...]: up to 4 tubes at these seconds of the ride; [] = no tube; null = the tube comes and goes by itself. Answer: seconds until the wave reaches him if he goes on as now, -1 = no.
	func request(seconds: float, height := 9.0, side := 0, length := 0.0, tubes: Variant = null) -> float:
		if native == null: return -1.0
		var t := PackedFloat64Array()
		if tubes != null: for q in tubes: t.append(float(q[0])); t.append(float(q[1]))
		return native.wave_request(seconds, height, side, length, t, tubes != null)
	## Only low swell for the next seconds. The wave that he rides, and one that is nearer than 5 s, run on. A request after this call still brings its wave.
	func calm(seconds: float) -> void: if native: native.wave_calm(seconds)
	## The wave that he rides closes over him now (about 5 s) and opens after `seconds` inside. False = he rides none.
	func tube(seconds: float) -> bool: return native != null and native.wave_tube(seconds)
	## The wave that he rides stays good for at least `seconds` more: call it while the fight goes on. False = he rides none, or it dies already (the last 6 s)
	func keep(seconds: float) -> bool: return native != null and native.has_method(&"wave_keep") and native.wave_keep(seconds)
	## Seconds until the next good wave (over 6 m) reaches him, -1 = none in sight
	func next_in() -> float: return native.wave_next() if native else -1.0

var waves := Waves.new()
var rider := Rider.new()
var state := &"demo"                   ## demo (behind the title: he rests), free, heat, over (after a heat)
var paused := false: set = _set_paused
var time := 0.0
var dt := 1.0 / 60.0                   ## game time of this frame. In slow motion it is smaller than the real time
var cam_transform := Transform3D.IDENTITY
var cam_fov_deg := 60.0
var cam_cut := false                   ## true in the frame of a hard cut: clear all histories
var wave_a := PackedFloat32Array()     ## 8 x 4
var wave_b := PackedFloat32Array()
var quiet := 1.0
var quiet_x := 0.0
var zone := 0.0
var hull := {"rest": Vector2.ZERO, "dir": Vector2(0, 1), "y": 0.0, "sx": 0.0, "sz": 0.0, "on": 1.0, "water": Vector3.ZERO}
var score := {"total": 0, "pot": 0, "mult": 1.0, "special": 0.0, "timer": 0.0, "hold": 5.0, "special_on": 0.0, "live": 0}   ## pot x mult = points at risk, timer = seconds until they are safe, special_on = seconds left, live = points of the tube he is in
var time_left := HEAT                  ## seconds of the heat
var time_scale := 1.0                  ## slow motion at the top of the best jumps: 0.45 .. 1
var result := {}                       ## after a heat: total, record, prev, new_record, jumps, clean, rough, wipeouts, tricks, tube, tube_best, air_best, combo_best, best_name, best_points
var records := {"heat": 0}             ## best score, kept in Shot.save_file("records")
var pause_hold := 0.0                  ## 0..1: A and D are held together, at 1 the game stops
var native: Object = null              ## SurfCore. Questions for all: height(x, z), heights(places), surface(x, zr), column(x, z), sea_height(x, z). null in a recorded ride
var table0: ImageTexture
var table1: ImageTexture

const _MODES: Array[StringName] = [&"ride", &"air", &"tube", &"wipeout"]
const _STATES: Array[StringName] = [&"demo", &"free", &"heat", &"over"]
const _TRICKS := [["spin360", "Air 360"], ["spin720", "Air 720"], ["rodeo", "Rodeo Flip"], ["tailgrab", "Tail Grab"], ["superman", "Superman"], ["holdout", "Hold-Out"], ["kickflip", "Kickflip"], ["layback", "Layback Air"], ["stalefish", "Stalefish"], ["method", "Method Air"]]
const _BITS := {&"go": 1, &"back": 2, &"left": 4, &"right": 8, &"jump": 16}
var _frames: Array = []
var _events: Array = []
var _i := 0
var _clock := 0.0
var _ev := 0
var _wimg: Image
var _wtex: ImageTexture
var _pa := PackedFloat32Array()
var _pb := PackedFloat32Array()
var _pt := 0.0
var _taps := 0                         # keys that went down since the last frame: a short tap between two frames counts
var _cut_next := false                 # start() may cut between two frames: all modules must see it in the next one
var _jump_wait := false                # Space that chose a menu entry does not jump
var _script_keys: Array = []
var _scripted := false                 # the keys come from the command line or the autopilot
var _alone := false                    # pictures and tests in the background: a window without the focus must not pause, and no record is saved
var _air := {}
var _trick := {}
var _tube := {}
var _line := {}
var _fall := {}
var _tell := false
var _fall_at := -1.0                   # --fall: seconds, -1 = never
var _none := {}

func _ready() -> void:
	process_priority = -100; _make_actions(); _tell = Shot.arg("events") != ""
	var ride := Shot.arg("ride", "")
	if ride == "" and ClassDB.class_exists(&"SurfCore"): native = ClassDB.instantiate(&"SurfCore"); waves.native = native; _start_native()
	table0 = _table("table0"); table1 = _table("table1")
	_wimg = Image.create_empty(NWAVES, 4, false, Image.FORMAT_RGBAF); _wtex = ImageTexture.create_from_image(_wimg)
	RenderingServer.global_shader_parameter_set(&"g_table0", table0); RenderingServer.global_shader_parameter_set(&"g_table1", table1); RenderingServer.global_shader_parameter_set(&"g_waves", _wtex)
	RenderingServer.global_shader_parameter_set(&"g_sun_dir", Vector4(SUN_DIR.x, SUN_DIR.y, SUN_DIR.z, 0.0))
	if native == null: load_mock(ride if ride != "" else "auto"); seek(float(Shot.arg("start", "0")))
	_apply(0.0)

# ---------------------------------------------------------------- for the ui module
## Starts a ride: heat (120 s for points) or free. Also &"demo" = he rests behind the title. From the title he starts where he sits, without a cut; from a pause or the results the camera cuts (cam_cut). Keys that are down when it starts count at once, only Space must be free first.
func start(mode: StringName) -> void:
	if native == null: return
	_jump_wait = true; result = {}; native.start(String(mode)); _read_state(); _cut_next = cam_cut; _send_events()

# ---------------------------------------------------------------- for the action modules
## 0.6 s about 60 % faster in the direction of the board, on the water, on the wave, in the tube and in the air. Event `dash`, state rider.dash. False = not now (he falls, or one is on). The cost (TIDE) is the affair of the caller.
func dash() -> bool: return native != null and native.dash()
## A bump (a ram, an explosion), m/s, up to 12: he is pushed and wobbles, and stays on the board
func push(velocity: Vector3) -> bool: return native != null and native.push(velocity)
## A real fall, thrown to `dir` (m/s, up to 14). False = he is protected or falls already
func knock(dir: Vector3) -> bool: return native != null and native.knock(dir)
## Call it when he falls: back on the board after `seconds` (1 to 8), on the same wave if that is still good, or before the next one, then 2 s of protection (rider.safe). One camera cut. Without this call a fall lasts 2.8 s as always
func rescue(seconds: float) -> bool: return native != null and native.rescue(seconds)
## 0 = free surf: W alone goes over each wave. 1 = story and action: with W and no key he takes a wave over 5.5 m by himself to its open side, and after a ride he comes round to the open sea in about 2 s.
## 2 = as 1, for a fight: quick presses to the wave (the spray) never take him over the top. With 1 two quick presses high on the face do.
## In both cases a turn key up to 1.5 s too early, held, or up to 0.8 s too late takes the wave.
var assist := 0:
	set(n): assist = n; if native: native.set_assist(n)
## true = he never falls because he is too deep in the tube: the wave pushes him softly out of the deep part. For the last ride of the story
var tube_safe := false:
	set(on): tube_safe = on; if native and native.has_method(&"set_tube_safe"): native.set_tube_safe(on)
## The clock of the core (sea, man, camera, time) runs at `scale` for `seconds` real seconds (0.04 to 0.12, 0.5 at most). Sim.dt and Sim.time stay right; the other modules keep their own clock
func hit_stop(seconds: float, scale := 0.15) -> void: if native: native.hit_stop(seconds, scale)
## A point on the face of his wave, along_m metres ahead of him (- = behind), height 0 (foot) to 1 (crest): {pos, normal, velocity (of the water), b, H}. Without a ride: the next wave before him. {} = no wave
func face_point(along_m: float, height: float) -> Dictionary: return native.face_point(along_m, height) if native else {}
## True = water (face, crest, lip, roof of the tube) is between two points. The last 0.5 m at each end does not count
func water_between(a: Vector3, b: Vector3) -> bool: return native != null and native.water_between(a, b)

func set_paused(on: bool) -> void: paused = on
func quit_to_menu() -> void: start(&"demo")
## 0 = no shake of the camera after falls and hard landings, 1 = normal
func set_shake(amount: float) -> void: if native: native.set_shake(amount)
## The sea spectrum for the FFT: [h0, kw], RGBA32F, 768 x 256 (three tiles side by side)
func sea_spectrum() -> Array[PackedByteArray]:
	if native: return [native.sea_h0(), native.sea_kw()]
	return [FileAccess.get_file_as_bytes("res://core/mock/sea_h0.bin"), FileAccess.get_file_as_bytes("res://core/mock/sea_kw.bin")]

func _set_paused(on: bool) -> void:
	if on == paused: return
	if native == null: paused = on; return
	native.set_paused(on); if not on: _jump_wait = true; _pace_skip()
	paused = native.is_paused(); _send_events()

# ---------------------------------------------------------------- input
func _make_actions() -> void:
	var keys := {&"go": [KEY_W, KEY_UP], &"back": [KEY_S, KEY_DOWN], &"left": [KEY_A, KEY_LEFT], &"right": [KEY_D, KEY_RIGHT], &"jump": [KEY_SPACE], &"pause": [KEY_ESCAPE]}
	var axes := {&"go": [JOY_AXIS_TRIGGER_RIGHT, 1.0], &"back": [JOY_AXIS_TRIGGER_LEFT, 1.0], &"left": [JOY_AXIS_LEFT_X, -1.0], &"right": [JOY_AXIS_LEFT_X, 1.0]}; var buttons := {&"jump": JOY_BUTTON_A, &"pause": JOY_BUTTON_START}
	for a: StringName in keys:
		if InputMap.has_action(a): continue
		InputMap.add_action(a, 0.2)
		for k: Key in keys[a]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
		if axes.has(a): var m := InputEventJoypadMotion.new(); m.device = -1; m.axis = axes[a][0]; m.axis_value = axes[a][1]; InputMap.action_add_event(a, m)
		if buttons.has(a): var b := InputEventJoypadButton.new(); b.device = -1; b.button_index = buttons[a]; InputMap.action_add_event(a, b)

func _input(e: InputEvent) -> void:
	if e is InputEventMouse or native == null: return
	for a: StringName in _BITS: if e.is_action_pressed(a): _taps |= _BITS[a]

## Esc or Start stops the game. The ui module opens its menu and starts the game again.
func _unhandled_input(e: InputEvent) -> void:
	if native and not _scripted and not paused and (state == &"heat" or state == &"free") and e.is_action_pressed(&"pause"): set_paused(true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and native and not _alone and (state == &"heat" or state == &"free"): set_paused(true)

func _keys() -> int:
	var k := 0
	if _scripted:
		while _script_keys.size() and _script_keys[0][0] <= time + 1e-6:
			var s: Array = _script_keys.pop_front(); if s[2]: _i |= s[1]; _taps |= s[1]
			else: _i &= ~int(s[1])
		k = _i
	else:
		for a: StringName in _BITS: if Input.is_action_pressed(a): k |= _BITS[a]
	if _jump_wait: _taps &= ~16; if k & 16: k &= ~16
	else: _jump_wait = false
	if _taps & 16: k |= 32
	k |= _taps; _taps = 0; return k

# ---------------------------------------------------------------- time
# The screen shows pictures at a fixed rate, but the time stamps shake a little. The game time moves by whole screen periods, so the camera moves evenly. The small rest is kept and paid back, so game time never runs away from real time.
var _times := PackedFloat64Array()
var _n := 0
var _screen := 1000.0 / 60.0           # one period of the screen, ms
var _period := 1000.0 / 60.0           # usual time between two pictures: one or more screen periods. 0 = the pictures do not follow the screen (V-Sync is off): then the real time counts
var _debt := 0.0
var _exact_time := false
var _last_delta := 0.0

func _pace_start() -> void: _pace_screen(); _period = _screen; _times.resize(48); _times.fill(_period)
func _pace_screen() -> void: var hz := DisplayServer.screen_get_refresh_rate(DisplayServer.window_get_current_screen()); if hz > 20.0: _screen = 1000.0 / hz
func _pace_skip() -> void: _debt = 0.0
func _pace(delta: float) -> float:
	if _exact_time: return clampf(delta, 1.0 / 300.0, 0.05)
	var same := delta == _last_delta or _n < 3; _last_delta = delta   # two times that are equal in each bit come from --fixed-fps (or from the smoothing of the engine): nothing to repair, and a ride is the same each time
	if same: _n += 1; _times[_n % 48] = delta * 1000.0; _debt = 0.0; return clampf(delta, 1.0 / 300.0, 0.05)
	var real := delta * 1000.0; _times[_n % 48] = real; _n += 1
	if _n % 24 == 0:
		if _n % 480 == 0: _pace_screen()
		var s := _times.duplicate(); s.sort(); var m := (s[18] + s[24] + s[29]) / 3.0; var k := roundf(m / _screen); _period = k * _screen if k >= 1.0 and absf(m - k * _screen) < 0.08 * _screen else 0.0
	var step := real; var n := maxf(1.0, roundf((real + _debt) / _period)) if _period > 0.0 else 0.0
	if n > 0.0 and real < 60.0 and absf(real + _debt - n * _period) < _period * 0.4: step = n * _period; _debt = clampf(_debt + real - step, -_period, _period)
	else: _debt = 0.0
	return clampf(step / 1000.0, 1.0 / 300.0, 0.05)   # a long stop never makes the game jump

# ---------------------------------------------------------------- frames
func _process(delta: float) -> void:
	if native:
		var x := 0.0 if _scripted else Input.get_axis(&"left", &"right")
		var moved: bool = native.step(_pace(delta), _keys(), 0.0 if absf(x) > 0.99 else x)
		if _fall_at >= 0.0 and time >= _fall_at - 1e-6 and moved: _fall_at = -1.0; native.fall()
		if moved: _apply(1.0); cam_cut = cam_cut or _cut_next; _cut_next = false
		else: _set_paused_flags()
		_send_events(); return
	if paused: return
	dt = clampf(delta, 0.001, 0.05); _apply(dt)

func _apply(d: float) -> void:
	if native: _read_state(); _publish(); return
	_pa = wave_a; _pb = wave_b; _pt = time
	if _frames.size(): _apply_mock(d)
	if _pa.size() == 0: _pa = wave_a; _pb = wave_b; _pt = time
	_publish()

func _start_native() -> void:
	_pace_start(); var c := ConfigFile.new(); var kept := Shot.save_file("records"); if kept != "" and c.load(kept) == OK: records.heat = int(c.get_value("best", "heat", 0))
	native.set_record(float(records.heat)); var mode := Shot.arg("mode", "demo"); var bot := Shot.arg("bot") != ""; if bot and mode == "demo": mode = "free"
	for p in Shot.arg("keys").split(",", false): var q := p.split(":"); _script_keys.append([float(q[0]), {"W": 1, "S": 2, "A": 4, "D": 8, "J": 16}[q[1].substr(1).to_upper()], q[1][0] == "+"])
	_fall_at = float(Shot.arg("fall", "-1"))
	_scripted = bot or _script_keys.size() > 0; _alone = _scripted or Shot.arg("shot") != "" or Shot.arg("perf") != "" or _fall_at >= 0.0; native.setup(int(Shot.arg("seed", "7")), false, bot, mode); _read_state()
	for i in int(float(Shot.arg("start", "0")) * 60.0):
		native.step(1.0 / 60.0, _keys(), 0.0); time += 1.0 / 60.0
		if _fall_at >= 0.0 and time >= _fall_at: _fall_at = -1.0; native.fall()
	native.take_events(); _read_state()

## The numbers of the core. The list is in native/src/state.cpp.
func _read_state() -> void:
	var s: PackedFloat64Array = native.state(); var r := rider; _pt = time; time = s[0]; dt = s[161]; time_scale = s[147]
	r.mode = _MODES[int(s[1])]; r.pos = Vector3(s[2], s[3], s[4]); r.vel = Vector3(s[5], s[6], s[7]); r.basis = Basis(Quaternion(s[8], s[9], s[10], s[11]).normalized()); r.rest = Vector2(s[12], s[13])
	r.mode_time = s[14]; r.speed = s[15]; r.steer = s[16]; r.lean = s[17]; r.carve = s[18]; r.slip = s[19]; r.crouch = s[20]; r.pump = s[21]; r.stall = s[22]; r.sit = s[23]; r.draft = s[24]; r.wobble = s[25]; r.alert = s[26]
	_air.time = s[27]; _air.height = s[28]; _air.vy = s[29]; _air.spin = s[30]; _air.flip = s[31]; _air.land_in = s[32]; r.air = _air
	if s[33] >= 0.0: var t: Array = _TRICKS[int(s[33])]; _trick.id = t[0]; _trick.name = t[1]; _trick.t = s[34]; _trick.dir = s[157]; _trick.spin = s[158]; _trick.flip = s[159]; r.trick = _trick
	else: r.trick = _none
	_tube.inside = s[35]; _tube.roof = s[36]; _tube.depth = s[37]; _tube.time = s[38]
	if s.size() > 177: _tube.level = s[175]; _tube.spit = s[176]; _tube.danger = s[177]
	r.tube = _tube
	if s[39] != 0.0: _line.side = s[39]; _line.time = s[40]; _line.height = s[41]; r.line = _line
	else: r.line = _none
	if s[1] == 3.0: _fall.time = s[170]; _fall.hit = s[167]; _fall.depth = s[168]; _fall.white = s[169]; _fall.spin = s[171]; _fall.vel = r.vel; r.fall = _fall
	else: r.fall = _none
	r.dash = s[172]; r.safe = s[173]; waves.left = s[174]
	r.water_pos = Vector3(s[42], s[43], s[44]); r.water_normal = Vector3(s[45], s[46], s[47]); r.water_vel = Vector3(s[48], s[49], s[50]); r.b = s[51]; r.H = s[52]; r.ahead = s[53]; r.y01 = s[54]; r.foam = s[55]; r.lip = s[56]; r.sky = s[57]
	cam_transform = Transform3D(Basis.looking_at(Vector3(s[61], s[62], s[63]), Vector3(s[64], s[65], s[66])), Vector3(s[58], s[59], s[60])); cam_fov_deg = rad_to_deg(s[67]); cam_cut = s[68] > 0.5
	wave_a = native.waves_a(); wave_b = native.waves_b(); quiet = s[133]; quiet_x = s[134]; zone = s[135]
	hull.rest = Vector2(s[136], s[137]); hull.dir = Vector2(s[138], s[139]); hull.y = s[140]; hull.sx = s[141]; hull.sz = s[142]; hull.on = s[143]; hull.water = Vector3(s[144], s[145], s[146])
	score.total = int(s[148]); score.pot = int(s[149]); score.mult = s[150]; score.special = s[151]; score.timer = s[152]; score.live = int(s[153]); score.special_on = s[162]; time_left = s[154]; _set_paused_flags(s)

func _set_paused_flags(s: PackedFloat64Array = native.state()) -> void:
	pause_hold = s[155]; if (s[156] > 0.5) != paused: paused = s[156] > 0.5
	var now := _STATES[int(s[160])]
	if now != state:
		state = now
		if now == &"over":
			result = native.result(); result.best = {"name": result.best_name, "points": result.best_points}
			if result.new_record and not _alone: records.heat = result.record; var c := ConfigFile.new(); c.set_value("best", "heat", records.heat); var kept := Shot.save_file("records"); if kept != "": c.save(kept)
		state_changed.emit(state)

func _send_events() -> void:
	for e: Dictionary in native.take_events():
		if _tell: print("EVENT %.2f %s %s" % [e.t, e.type, e.get("reason", e.get("why", e.get("name", "")))])
		if e.type == "wipeout": _fall.reason = e.get("reason", "")
		event.emit(StringName(e.type), e)

func load_mock(ride: String) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://core/mock/%s.json" % ride)); _frames = d.frames; _events = d.events; _i = 0; _clock = 0.0; _ev = 0; state = &"free"

func seek(t: float) -> void:
	_clock = t; _i = clampi(int(t * 60.0), 0, _frames.size() - 1); _ev = 0
	while _ev < _events.size() and _events[_ev].f <= _i: _ev += 1

func _apply_mock(d: float) -> void:
	_clock += d; var i := int(_clock * 60.0 + 0.001)
	if i >= _frames.size(): seek(0.0); i = 0
	_i = i; var f: Dictionary = _frames[i]; var r := rider; time = f.t
	r.pos = _v3(f.pos); r.vel = _v3(f.vel); r.basis = Basis(Quaternion(f.q[0], f.q[1], f.q[2], f.q[3]).normalized()); r.mode = StringName(f.mode); r.mode_time = f.mt; r.rest = Vector2(f.rest[0], f.rest[1])
	for k in ["speed", "steer", "lean", "carve", "slip", "crouch", "pump", "stall", "sit", "draft", "wobble", "alert"]: r.set(k, f[k])
	r.air = f.air; r.trick = f.trick if f.trick else {}; r.tube = f.tube; r.line = f.line if f.line else {}
	var s: Dictionary = f.surf; r.water_pos = _v3(s.pos); r.water_normal = _v3(s.n); r.water_vel = _v3(s.vel); r.b = s.b; r.H = s.H; r.ahead = s.ahead; r.y01 = s.y01; r.foam = s.foam; r.lip = s.lip; r.sky = s.sky
	var c: Dictionary = f.cam; cam_transform = Transform3D(Basis.looking_at(_v3(c.fwd), _v3(c.up)), _v3(c.pos)); cam_fov_deg = rad_to_deg(c.fov); cam_cut = c.cut
	wave_a = PackedFloat32Array(f.A); wave_b = PackedFloat32Array(f.B); quiet = f.quiet; quiet_x = f.quiet_x; zone = f.zone; score = f.score
	var h: Dictionary = f.hull; hull = {"rest": Vector2(h.rest[0], h.rest[1]), "dir": Vector2(h.dir[0], h.dir[1]), "y": h.y, "sx": h.sx, "sz": h.sz, "on": h.on, "water": _v3(h.water)}
	while _ev < _events.size() and _events[_ev].f <= i: event.emit(StringName(_events[_ev].type), _events[_ev]); _ev += 1

func _publish() -> void:
	if wave_a.size() < 32: return
	var bytes: PackedByteArray
	if native: bytes = native.wave_rows()
	else: bytes = wave_a.to_byte_array(); bytes.append_array(wave_b.to_byte_array()); bytes.append_array(_pa.to_byte_array()); bytes.append_array(_pb.to_byte_array())
	_wimg.set_data(NWAVES, 4, false, Image.FORMAT_RGBAF, bytes); _wtex.update(_wimg); var rs := RenderingServer
	rs.global_shader_parameter_set(&"g_time", Vector4(time, _pt, dt, fposmod(time, 240.0))); rs.global_shader_parameter_set(&"g_quiet", Vector4(quiet, quiet_x, zone, 0.0))
	rs.global_shader_parameter_set(&"g_rider", Vector4(rider.pos.x, rider.pos.y, rider.pos.z, rider.speed)); rs.global_shader_parameter_set(&"g_hull", Vector4(hull.rest.x, hull.rest.y, hull.dir.x, hull.dir.y)); rs.global_shader_parameter_set(&"g_hull2", Vector4(hull.y, hull.sx, hull.sz, hull.on))

func _v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
## 512 x 192 numbers of the wave profile, from the core, or from the files of the recorded rides.
func _table(n: String) -> ImageTexture:
	var b: PackedByteArray = (native.table0() if n == "table0" else native.table1()) if native else FileAccess.get_file_as_bytes("res://core/mock/%s.bin" % n)
	return ImageTexture.create_from_image(Image.create_from_data(512, 192, false, Image.FORMAT_RGBAF, b))
