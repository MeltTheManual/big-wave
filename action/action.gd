extends Node3D
## ACTION - the fight: his glove, TIDE, lights, the machines. (docs/GAME_DESIGN.md). It only reads Sim. It is loaded with --action=1 (or --action=test).
## For other modules: the signals and the fields below, explained in docs/gauntlet/action_data.md. Start: a free ride or a heat; behind the title nothing happens.
signal event(type: StringName, data: Dictionary)
signal say(text: String, tone: StringName, seconds: float, later: bool)
signal tip(text: String)
signal combo_event(name: String, points: int, mult: float)
signal result(d: Dictionary)
const T := preload("tune.gd")
const Shapes := preload("shapes.gd")
const Shots := preload("shots.gd")
const Director := preload("director.gd")
const Marks := preload("marks.gd")
var tide := T.TIDE_START
var lights := T.LIGHTS
var enemies: Array = []
var wrecks: Array = []                 ## beaten machines that still fall
var target = null                      ## the machine that the next shot goes to
var director := Director.new()
var shots: Shots
var marks: Marks
# the frame that moves with him
var anchor := Vector3.ZERO             ## a point that follows him softly (y = 0)
var anchor_v := Vector3.ZERO
var ahead := Vector3.RIGHT             ## along his way
var shore := Vector3.BACK              ## to the open side: away from the wave
var right := Vector3.RIGHT             ## to the right in the picture
var chest := Vector3.ZERO
var chest_rel := Vector3.ZERO
var chest_vel := Vector3.ZERO          ## in the frame
var on_wave := false
var wave_time := 0.0
var hidden_in_wave := false            ## in the tube
var falling := false
var deep := false                      ## so deep in the tube that nobody sees him
var offer := 0.0                       ## seconds that the lip still reaches out: go up now = into the tube
var tube_comes := 0.0                  ## he has chosen it: seconds until the roof is over him
var _offer_wait := 0.0
# what he does
var dash_t := 0.0
var dry := false
var dash_ready := 1.0
var dash_on := 0.0
var surge_ready := false
var surge_on := 0.0
var light_next := 0.0
var spray_window := 0.0
var spray_perfect := false
var spray_blocked := 0.0
var tube_depth := 0.0
var tube_danger := 0.0
var spit_in := -1.0
var firing := false
var muzzle := 0.0
var aspect := 16.0 / 9.0
var dash_wait := 0.0                   ## 1 = just used, 0 = ready (for ui)
var spray_t := 0.0                     ## over 0 for 0.4 s after a spray that hit something
var fighting := false
var mercy := 0.0                       ## 0..1 after the second and third fall in one fight: longer pauses, slower balls, one attack at a time
var fight_falls := 0
var easy := false                      ## set by ui: slower balls, a longer spray window, each second hit counts
var _spared := false
var hush := 0.0                        ## a great moment: no words for so long
var safe_t := 0.0
var hold_fire := false                 ## input: by the keys, or by the test players
var press_dash := false
var turn_key := 0.0                    ## the turn key as it is down: -1, 0, 1
var auto := false                      ## a test player holds the glove
var rng := RandomNumberGenerator.new()
var glow_mat: ShaderMaterial
var stats := {"shots": 0, "hits": 0, "closed": 0, "hurt": [], "falls": 0, "kills": {}, "style": 0, "backs": 0, "tube": 0.0, "tube_paid": 0.0, "empty": 0.0, "empty_long": 0.0, "wave_s": 0.0, "low_lights": 5, "perfect": 0, "early": 0, "blast": 0, "surge": 0}
var points := 0                        ## points of the fight, also when the core cannot take them yet
var starts: Array = []                 ## when each group began and how high the wave was, for the tests
var recent: Array = []                 ## the last events as text, for the judge
var _cleared := 0.0
var _tick := 0
var _side := 1.0
var _off := 9.0
var _shot_t := 0.0
var _turn_t := 0.0
var _turn_side := 0.0
var _dash_gap := 0.0
var _dash_ask := 0.0
var _guard := 0.0                      ## no ram can hit him
var _surge_t := 0.0
var _surge_again := false
var _key_was := 0.0
var _calm_hands := 9.0                 ## seconds since the last turn
var _deep_t := 9.0                     ## seconds since he was deep
var _no_attack := 0.0                  ## the spit of the tube hides the view: nobody may aim
var _tube_left := 0.0                  ## until the wave opens
var _was_deep := false
var _told := false
var _in_tube := false
var _mine := true                      ## this tube is my order
var _tip := ""
var _light_t := 0.0
var _empty := 0.0
var _fresh := true
var _was_state := &""
var _fx: Node = null
var _fx_known := false
var _surfer: Node = null
var _cam: Camera3D = null
var _kick := 0.0

func _ready() -> void:
	if Shot.arg("stops") != "": var probe: Node = load("res://action/stops.gd").new(); probe.A = self; add_child(probe)
	process_priority = 5; Sim.assist = 1; rng.seed = int(Shot.arg("seed", "7")); glow_mat = Shapes.glow(); add_to_group(&"action"); director.A = self
	for a: Array in [[&"shoot", [KEY_F], MOUSE_BUTTON_LEFT, JOY_BUTTON_X], [&"dash", [KEY_SHIFT, KEY_X], MOUSE_BUTTON_RIGHT, JOY_BUTTON_B]]:
		if InputMap.has_action(a[0]): continue
		InputMap.add_action(a[0]); var b := InputEventMouseButton.new(); b.button_index = a[2]; b.device = -1; InputMap.action_add_event(a[0], b); var j := InputEventJoypadButton.new(); j.button_index = a[3]; j.device = -1; InputMap.action_add_event(a[0], j)
		for k: Key in a[1]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a[0], e)
	shots = Shots.new(); add_child(shots); shots.build(self); marks = Marks.new(); add_child(marks); marks.build(self); Sim.event.connect(_on_sim); restart()
	for i in 6: give_back(&"gull", Shapes.gull(self, glow_mat))
	for i in 3: give_back(&"rider", Shapes.jet(self, glow_mat))
	give_back(&"hound", Shapes.hound(self, glow_mat))
	if Shot.arg("player") != "" and not auto: var p: Node = (load("res://action/players.gd") as GDScript).new(); p.A = self; p.live = Shot.arg("player"); add_child(p)   # a test player with real keys, for pictures

## A new test from the first group.
func restart() -> void:
	for e in enemies + wrecks: e.remove()
	enemies.clear(); wrecks.clear(); starts.clear(); _cleared = 0.0; shots.clear(); director.start(); tide = 0.0 if asleep else T.TIDE_START; lights = 0 if asleep else T.LIGHTS; target = null; _fresh = true; dash_t = 0.0; safe_t = 0.0; falling = false; _dash_gap = 0.0; _dash_ask = 0.0; _surge_t = 0.0; _guard = 0.0; spray_blocked = 0.0; offer = 0.0; tube_comes = 0.0; surge_ready = false; _tube_left = 0.0; _new_fight(); _no_attack = 0.0; points = 0
	stats = {"shots": 0, "hits": 0, "closed": 0, "hurt": [], "falls": 0, "kills": {}, "style": 0, "backs": 0, "tube": 0.0, "tube_paid": 0.0, "empty": 0.0, "empty_long": 0.0, "wave_s": 0.0, "low_lights": T.LIGHTS, "perfect": 0, "early": 0, "blast": 0, "surge": 0}

## Behind the loading picture: all shapes are drawn once before the camera, so that no shader is built in the ride.
func warm_up() -> void:
	for q: Dictionary in _bodies[&"rider"]:      # the figure on each Rider is made and drawn now: at the first Rider of a fight it made a stop of 30 ms. surfer/fight.gd finds it and keeps it
		if not q.model.has_meta(&"guard") and ResourceLoader.exists("res://surfer/guard.tscn"): var g: Node3D = (load("res://surfer/guard.tscn") as PackedScene).instantiate(); q.model.set_meta(&"guard", g); g.sit_on(q.model); q.man.visible = false
	_find_ui(); var c: Transform3D = Sim.cam_transform; var a := body(&"gull"); var b := body(&"rider"); var h := body(&"hound"); h.root.position = c * Vector3(0, -3, -45); h.model.searchlight = 1.0; h.line[0].visible = true; h.line[0].position = c * Vector3(0, 1, -12); a.root.position = c * Vector3(-3, 0, -14); b.root.position = c * Vector3(3, 0, -14); shots.flash(c * Vector3(0, 0, -12) - anchor, 2.0, T.HELP)
	if not _their_hud: marks.warm()
	for i in 5: await get_tree().process_frame
	a.root.position = c * Vector3(-12, 2, -75); b.root.position = c * Vector3(8, 2, -90); h.root.position = c * Vector3(0, 2, -170)   # the far shapes too: they are other meshes
	for i in 5: await get_tree().process_frame
	give_back(&"gull", a); give_back(&"rider", b); h.model.searchlight = 0.0; h.line[0].visible = false; give_back(&"hound", h); shots.clear(); marks.clear_word()
	var fw := _get_fx(); if fw and fw.has_method(&"wreck_ready"): await fw.wreck_ready()

func _process(d: float) -> void:
	if not _measure: _run(d); return
	var t := Time.get_ticks_usec(); _run(d); var c := Time.get_ticks_usec() - t; _cost.append(c)
	if c > 1500: print("ACTION long step %d us at %.2f s, frame %d, %s" % [c, Sim.time, _cost.size(), recent[-1] if recent.size() else "-"])
	if Shot.arg("hide") != "": visible = false; marks.visible = false   # --perf with and without --hide=1: what the shapes cost on the card
	if _cost.size() == 1200: var s := Array(_cost); s.sort(); print("ACTION cost of _process in us: median %d, 99 %% %d, worst %d" % [s[600], s[1188], s[-1]])
var _their_hud := false
var _ui: Node = null
## The interface of the game shows words and marks. Without it (small test scenes) my own test marks do.
func _find_ui() -> void: var u := get_tree().get_first_node_in_group(&"ui"); _ui = u if u and u.has_method(&"say") and u.has_method(&"tip") else null; _their_hud = _ui != null or get_tree().get_first_node_in_group(&"fight_hud") != null
var mode := &"story"
## From ui before a start: &"free" and &"heat" have no machines. The test (--action=test) always has them.
## &"told": the story leads (docs/gauntlet/progress_action.md, "Names for STORY"): no groups, no wave orders, no tube offers, no words except for shot, spray and dash.
## Free surf and Heat: the old surf game. No help with a fall, no tube on order
func plain() -> bool: return mode == &"free" or mode == &"heat"
## How much the sea helps him. Free surf and Heat: 0, as in the surf game: W alone goes over the waves. 1 = he takes a wave by himself, 2 = in a fight: quick turns never take him off his wave
func _help() -> void:
	var help := 0 if plain() else (2 if director.fighting else 1); if Sim.assist != help: Sim.assist = help
func set_mode(m: StringName) -> void:
	if m != mode: _clear_machines(); director.stop_fight(); _new_fight()
	mode = m if Shot.arg("action") != "test" and Shot.arg("action") != "hound" else &"story"; _help()
## One group from outside. list = [[kind, how many may live when it comes, seconds after the last one came, role], ...], gap = seconds between two attacks (under 1.25: they attack in pairs). It clears all machines first, so it can be called again from a checkpoint.
func fight(list: Array, gap := 1.6) -> void: _clear_machines(); director.tell_fight(list, gap); _note("fight from the story: %d machines" % list.size()); event.emit(&"fight", {"count": list.size()})
## Machines that live or still come. 0 = the fight is over.
func fight_left() -> int: return director.left()
func stop_fight() -> void: _clear_machines(); director.stop_fight()
func _new_fight() -> void: fight_falls = 0; mercy = 0.0
func told_end() -> void: _new_fight(); _note("fight of the story is over"); event.emit(&"fight_over", {})
func _clear_machines() -> void:
	for e in enemies + wrecks: e.remove()
	enemies.clear(); wrecks.clear(); shots.clear(); target = null
var offers := false                    ## only for "told": may the lip reach out by itself?
## The glove is dark: no shot, no spray, no TIDE; a dash costs nothing; a hit takes no light.
var asleep := false: set = _set_asleep
var waking := 1.0                      ## 0..1 while it wakes up
func _set_asleep(on: bool) -> void:
	if on == asleep: return
	asleep = on; tide = 0.0 if on else tide; lights = 0 if on else lights; waking = 0.0 if on else 1.0; surge_ready = false; firing = false; target = null; event.emit(&"sleep" if on else &"awake", {})
	if not on: tide = maxf(tide, T.TIDE_START); lights = T.LIGHTS
## From dark to 40 TIDE in 1.8 s: rings of light, the five lights come one after the other.
func wake_glove() -> void: asleep = false; waking = 0.0; tide = 0.0; lights = 0; _note("the glove wakes"); event.emit(&"wake", {}); _ring_light(); shots.flash(_hand() - anchor, 5.0, T.HELP, 0.9, true)
func _wake(dt: float) -> void:
	if waking >= 1.0 or asleep: return
	var was := waking; waking = minf(1.0, waking + dt / 1.8); tide = T.TIDE_START * smoothstep(0.0, 1.0, waking); var n := int(waking * 5.0)
	if n > int(was * 5.0): lights = n; event.emit(&"light", {}); shots.flash(_hand() - anchor, 1.6 + 0.5 * n, T.HELP_HOT, 0.5, n == 5)
	if waking >= 1.0: _ring_light(); lights = T.LIGHTS
## The last living Rider stops, looks down and is pulled under in 1.5 s. No kill, no points. false = there is none.
func pull_under() -> bool:
	var best = null
	for e in enemies: if e.kind == &"rider" and not e.dead and (best == null or e.dist < best.dist): best = e
	if best == null: return false
	best.pull(); event.emit(&"pulled", {"pos": best.world(), "id": best.id}); _note("a rider is pulled under"); return true
var _over := 0.0                       ## seconds since all machines are gone
var _measure := Shot.arg("perf") != ""
var _cost := PackedInt32Array()

func _run(_d: float) -> void:
	var live: bool = (Sim.state == &"free" or Sim.state == &"heat") and not Sim.paused
	if Sim.state != _was_state:
		if Sim.state == &"free" or Sim.state == &"heat": restart()
		_was_state = Sim.state
	visible = Sim.state != &"demo"; marks.visible = visible and not Sim.paused and not _their_hud; var v := get_viewport().get_visible_rect().size; if v.y > 10.0: aspect = v.x / v.y
	if not live: return
	if not auto and Shot.arg("player") == "": hold_fire = Input.is_action_pressed(&"shoot"); turn_key = signf(Input.get_axis(&"left", &"right")) if absf(Input.get_axis(&"left", &"right")) > 0.5 else 0.0; press_dash = Input.is_action_just_pressed(&"dash")
	_over = _over + _d if director.done else 0.0
	if _over > 2.0 and not auto and Input.is_action_just_pressed(&"shoot"): _note("a new test starts"); restart(); marks.clear_word()
	if _tick % 60 == 0: _find_ui()
	if _tick == 2 and Shot.arg("action") == "hound" and Shot.arg("mood") == "": get_tree().call_group(&"world", &"apply_mood", &"sunset", 0.0)   # the light of its chapter
	tick(Sim.dt); if not _their_hud: marks.update(_d)
	var now := _advice(); if now != _tip: _tip = now; tip.emit(now); if _ui: _ui.tip(now)
	muzzle = maxf(0.0, muzzle - _d * 9.0); _wear(); _glove_light()
	if _kick > 0.001 and _cam == null: _cam = get_tree().get_first_node_in_group(&"main_camera")
	if _kick > 0.001 and _cam: _cam.fov += 5.0 * _kick   # main sets the camera new in each picture, so this cannot add up

## One short text on the screen. tone: help, hurt, plain, big
func tell(t: String, tone: StringName, sec: float, later := false) -> void:
	if t == "" or asleep or hush > 0.0 or (mode == &"told" and tone == &"big"): return
	say.emit(t, tone, sec, later)
	if _ui: _ui.say(t, {&"help": &"good", &"hurt": &"danger", &"big": &"news"}.get(tone, &"plain"), sec)
	else: marks.word(t, tone, sec, later)

# ---------------------------------------------------------------- one step
func tick(dt: float) -> void:
	_help()
	_tick += 1; hush = maxf(0.0, hush - dt); _frame(dt); _glove(dt); _call_turn(); if mode == &"story" or mode == &"told": director.update(dt)
	for i in range(enemies.size() - 1, -1, -1):
		var e = enemies[i]; e.look(dt, _tick); e.update(dt); if not e.dead: continue
		enemies.remove_at(i); if e.gone: e.remove()
		else: wrecks.append(e)
	for i in range(wrecks.size() - 1, -1, -1): if wrecks[i].fall(dt): wrecks[i].remove(); wrecks.remove_at(i)
	_pick(); _fire(dt); shots.update(dt); shots.aims(enemies); _kick = lerpf(_kick, 1.0 if dash_t > 0.12 else 0.0, 1.0 - exp(-dt * 7.0))

func _frame(dt: float) -> void:
	var r = Sim.rider; var v := Vector3(r.vel.x, 0, r.vel.z); var p := Vector3(r.pos.x, 0, r.pos.z)
	if _fresh or anchor.distance_to(p) > 30.0: _fresh = false; anchor = p; anchor_v = v; chest_vel = Vector3.ZERO; chest_rel = r.pos + Vector3.UP - anchor
	anchor_v += (v - anchor_v) * (1.0 - exp(-dt * 3.5)); anchor += anchor_v * dt; anchor += (p - anchor) * (1.0 - exp(-dt * 2.5))
	falling = r.mode == &"wipeout"; hidden_in_wave = r.mode == &"tube"
	if not r.line.is_empty(): _side = r.line.side; _off = 0.0
	else: _off += dt
	on_wave = not falling and _off < (4.0 if r.mode == &"air" else 1.6); wave_time = wave_time + dt if on_wave else 0.0; if on_wave: stats.wave_s += dt
	ahead = Vector3(_side, 0, 0); shore = Vector3.BACK; right = Sim.cam_transform.basis.x; chest = r.pos + r.basis.y * 0.95; var c := chest - anchor; chest_vel = chest_vel.lerp((c - chest_rel) / maxf(dt, 0.001), 1.0 - exp(-dt * 14.0)); chest_rel = c

## The bodies are made while the game loads (to build one costs 10 ms) and used again.
var _bodies := {&"gull": [], &"rider": [], &"hound": []}
func body(kind: StringName) -> Dictionary:
	var list: Array = _bodies[kind]; var b: Dictionary = list.pop_back() if list.size() else (Shapes.gull(self, glow_mat) if kind == &"gull" else (Shapes.hound(self, glow_mat) if kind == &"hound" else Shapes.jet(self, glow_mat)))
	b.root.visible = true; b.model.visible = true; b.glow.visible = true; b.model.broken = 0.0; b.model.warning = 0.0; return b   # a used body is whole again
func give_back(kind: StringName, b: Dictionary) -> void: b.root.visible = false; _bodies[kind].append(b)

func place(a: float, s: float, h: float) -> Vector3: return ahead * a + shore * s + Vector3.UP * h
## All water levels at a place of the frame, top first: (height, rest z)
func levels(rel: Vector3) -> PackedVector2Array:
	if Sim.native == null: return PackedVector2Array([Vector2(0, 0)])
	return Sim.native.column(anchor.x + rel.x, anchor.z + rel.z)
func water(rel: Vector3) -> float: return Sim.native.height(anchor.x + rel.x, anchor.z + rel.z) if Sim.native else 0.0
## Is there no water between two places?
func clear(a: Vector3, b: Vector3) -> bool: return not Sim.water_between(a, b)
## Place in the picture: x, y -1..1 (y up), z = metres before the camera.
func project(p: Vector3) -> Vector3:
	var q: Vector3 = Sim.cam_transform.affine_inverse() * p; var f := tan(deg_to_rad(Sim.cam_fov_deg) * 0.5); var z := maxf(-q.z, 0.01); return Vector3(q.x / (z * f * aspect), q.y / (z * f), -q.z)

# ---------------------------------------------------------------- the glove
func pay(x: float) -> void: if not asleep and waking >= 1.0: tide = clampf(tide + x, 0.0, T.TIDE_MAX)
func _glove(dt: float) -> void:
	var r = Sim.rider; safe_t -= dt; _guard -= dt; _no_attack -= dt; spray_blocked = maxf(0.0, spray_blocked - dt); _wake(dt)
	if hidden_in_wave:
		var q := lerpf(T.PAY_TUBE, T.PAY_DEEP, tube_depth); var was := tide; pay(q * dt); stats.tube += dt; _learned.tube += dt; stats.tube_paid += tide - was; light_next += dt / T.LIGHT_BACK
		if light_next >= 1.0: light_next = 0.0; if lights < T.LIGHTS and not asleep and waking >= 1.0: lights += 1; _note("light back"); event.emit(&"light", {}); _ring_light()
	else: light_next = 0.0
	if r.mode == &"ride" and not r.line.is_empty(): pay(lerpf(T.PAY_LOW, T.PAY_HIGH_HOUND if _hound() else T.PAY_HIGH, smoothstep(0.44, T.HIGH + 0.08, float(r.line.height))) * dt)   # the higher, the richer
	_flat_t = 0.0 if on_wave and Sim.rider.H >= T.REAL else _flat_t + dt
	_line_t = maxf(0.0, _line_t - dt)
	_low_t = _low_t + dt if on_wave and tide < T.TIDE_LOW and not hidden_in_wave and not asleep and waking >= 1.0 else 0.0
	_tube(dt); _turn(dt); _dash(dt)
	if on_wave and tide < T.SHOT_COST: _empty += dt; stats.empty += dt; stats.empty_long = maxf(stats.empty_long, _empty)
	elif tide > 8.0 or not on_wave: _empty = 0.0
	stats.low_lights = mini(stats.low_lights, lights); var full := tide >= T.TIDE_MAX - 0.01
	if full and not surge_ready: event.emit(&"surge_ready", {}); _note("SURGE ready: the next dash takes all TIDE"); if _learned.surge < 2: tell("Surge ready:  Shift", &"help", 1.6, true)
	surge_ready = full or (surge_ready and tide > 97.0)

## The spray is an answer: the key must go down in the last moment before the ball arrives. A turn into the empty air makes only water, and for a moment there is no spray at all. So a blind zigzag never throws anything back.
func _turn(dt: float) -> void:
	var r = Sim.rider; var need: float = 0.8 if easy else (T.SPRAY_LEARN if director.n == 0 else T.SPRAY_WINDOW); var soon := shots.arrives(); spray_window = clampf(1.0 - (need - soon) / need, 0.01, 1.0) if soon < need and spray_blocked <= 0.0 else 0.0; spray_perfect = spray_window > 0.0 and soon < T.SPRAY_PERFECT
	var pressed := turn_key != 0.0 and turn_key != _key_was; _key_was = turn_key; var calm := _calm_hands; _calm_hands = 0.0 if pressed else _calm_hands + dt
	if not pressed or not on_wave or (r.mode != &"ride" and r.mode != &"tube") or r.speed < 7.0: return   # also in the tube: a ball down the opening can be thrown back
	if calm > T.TURN_GAP and not r.line.is_empty(): pay(T.PAY_TURN * (1.0 if float(r.line.height) > 0.45 else 0.34))
	var close = null
	for e in enemies: if e.kind == &"gull" and e.state == &"dive" and e.dist < T.SPRAY_GULL and e.in_view: close = e
	var fast := soon < T.SPRAY_PERFECT
	if asleep: _blade(0.3); return
	if spray_blocked <= 0.0 and (soon < need or close):
		var n := shots.throw_back(need, fast); spray_t = 0.4; _blade(1.0 if fast else 0.75); event.emit(&"spray", {"perfect": fast and n > 0}); if close: close.hurt(99.0, &"spray")
		if n:
			stats.backs += n; _learned.back += n; pay(T.PAY_BALL * n * (3.0 if fast else 1.0)); event.emit(&"ball_back", {"n": n, "perfect": fast}); _note("ball thrown back" + (", PERFECT" if fast else ""))
			if fast: stats.perfect += 1; tell("Perfect", &"help", 0.9); add("Perfect spray", 250, 0.6); stop(0.06)
			else: tell("Thrown back", &"help", 0.8); add("Spray", 80, 0.15)
		return
	var was := spray_blocked; spray_blocked = T.SPRAY_BLOCK
	if soon < 1.1: stats.early += 1; event.emit(&"spray_early" if was <= 0.0 else &"spray_blocked", {}); _note("turn too early, no spray"); tell("Too early", &"plain", 0.6)
	if calm > T.TURN_GAP: _blade(0.3)

## Dash and surge. An early press waits a moment and comes by itself; if it cannot come, he hears and reads why.
func _dash(dt: float) -> void:
	var was := dash_t; dash_t = maxf(0.0, dash_t - dt); _surge_t = maxf(0.0, _surge_t - dt); _dash_ask -= dt; if _dash_gap > 0.0: _dash_gap -= dt; if _dash_gap <= 0.0: event.emit(&"dash_ready", {})
	if _surge_again and _surge_t < T.SURGE_TIME - 0.63: if Sim.dash() or _surge_t < 0.3: _surge_again = false
	if press_dash and not falling:
		if tide < T.DASH_COST and not asleep: _note("dash not possible, TIDE too low"); event.emit(&"dash_wait", {"why": "tide"}); tell("No TIDE for a dash", &"plain", 0.7); marks.shake_bar()
		elif _dash_gap <= 0.0: _dash_ask = 0.05
		elif _dash_gap < T.DASH_HOLD: _dash_ask = T.DASH_HOLD + 0.05
		else: _note("dash not ready"); event.emit(&"dash_wait", {"why": "gap"}); if dash_t <= 0.0: tell("Dash not ready", &"plain", 0.6)
	press_dash = false
	if _dash_ask > 0.0 and _dash_gap <= 0.0 and (tide >= T.DASH_COST or asleep) and not falling and Sim.dash(): _start_dash()
	for e in enemies:   # a ram that he has answered in time can never hit him, however long it takes
		if e.kind == &"rider" and e.answered():
			_guard = maxf(_guard, 0.1); if dash_t <= 0.0 and e.dist < 4.6 and not e.heavy: e.hurt(99.0, &"dash")
	if dash_t > 0.0 or _surge_t > 0.0:
		var reach: float = T.SURGE_REACH if _surge_t > 0.0 else 4.2; var n := shots.throw_back(0.25, false) if _surge_t <= 0.0 else 0; if n: stats.backs += n; add("Dash through", 80, 0.15)
		for e in enemies:
			if e.dist > reach + 0.8 or e.dead: continue
			if _surge_t > 0.0: e.hurt(99.0, &"surge")
			elif e.kind == &"gull": if e.dist < 5.0: e.hurt(99.0, &"dash")
			elif e.state != &"over":
				if e.horn() and not e.heavy: e.hurt(99.0, &"dash")     # only the moment of the ram breaks it
				elif e._shove <= 0.0: e.shoved((e.rel - chest_rel).normalized()); tell("Too heavy: lead it under the lip" if e.heavy else "Pushed away", &"help", 1.0); _note("rider pushed away, not broken"); event.emit(&"shoved", {})
	if was > 0.0 and dash_t <= 0.0 and _surge_t <= 0.0: _dash_fx(false)
	dash_ready = clampf(1.0 - _dash_gap / T.DASH_GAP, 0.0, 1.0); dash_wait = 1.0 - dash_ready; spray_t = maxf(0.0, spray_t - dt); fighting = director.fighting; dash_on = dash_t / T.DASH_TIME; surge_on = _surge_t / T.SURGE_TIME

func _start_dash() -> void:
	_dash_ask = 0.0; _learned.dash += 1; _dash_fx(true); _guard = T.DASH_GUARD; dash_t = T.DASH_TIME; _dash_gap = T.DASH_GAP
	for e in enemies: if e.kind == &"rider" and e.horn(): e.answer()   # he took the challenge: it comes at once, so they meet inside of the dash
	if not surge_ready: tide = maxf(0.0, tide - (0.0 if asleep else T.DASH_COST)); _note("dash"); event.emit(&"dash", {}); return
	tide = 0.0; surge_ready = false; _surge_t = T.SURGE_TIME; dash_t = T.SURGE_TIME; _dash_gap = T.SURGE_TIME + 0.4; _guard = T.SURGE_TIME + 0.3; _surge_again = true; stats.surge += 1; _learned.surge += 1; _note("SURGE"); event.emit(&"surge", {}); tell("Surge", &"help", 1.2); stop(0.5, 0.4)
	var n := shots.throw_back(9.0, true, true); stats.backs += n; shots.flash(chest_rel, 26.0, T.HELP, 0.7, true); add("Surge", 200, 0.5)
	for e in enemies: if e.kind == &"gull" and e.dist < T.SURGE_WAVE: e.shaken((e.rel - chest_rel).normalized())

## Out of the tube while the wave spits: who was deep is shot out, and the blast clears the way before him.
func _spit(d: Dictionary) -> void:
	_no_attack = 1.1
	if not bool(d.get("spit", true)) or not _was_deep or asleep: return
	_was_deep = false
	stats.blast += 1; _note("BLAST"); event.emit(&"blast", {}); tell("Blast", &"help", 1.3); add("Blast", 400, 1.0); Sim.dash(); _guard = 0.8; safe_t = maxf(safe_t, 0.8); shots.throw_back(9.0, true, true); _blade(1.0, ahead); shots.flash(chest_rel + ahead * 6.0, 15.0, T.HELP_HOT, 0.45); stop(0.10)
	for e in enemies: if e.kind != &"rider" and (e.rel - chest_rel).dot(ahead) > 0.0 and e.dist < T.BLAST_REACH: e.hurt(99.0, &"blast")

## Points into the combo of the surf game. mult 0 = a hit breaks it.
func add(what: String, n: int, mult: float) -> void:
	points += n; combo_event.emit(what, n, mult)
	if mult > 0.0 and Sim.has_method(&"add_points"): Sim.call(&"add_points", what, float(n), mult)
	if mult <= 0.0 and Sim.has_method(&"break_combo"): Sim.call(&"break_combo")

## The Hound will shell the whole face: the lip reaches out now, a little longer than usual.
var _asked := false
func offer_tube() -> void:
	if hidden_in_wave or tube_comes > 0.0 or Sim.waves.left < 12.0: return
	_asked = true; offer = T.OFFER + 0.8; event.emit(&"tube_offer", {}); _note("the lip reaches out"); tell("Tube:  %s = up to the lip" % up_key(), &"help", T.OFFER)
## A column of water, high as a house: a dense stem, a crown of long jets, and rain that stays in the air.
func column(p: Vector3, v: Vector3) -> void:
	var f := _get_fx(); if f == null: return
	var w := Vector3(v.x, 0, v.z) * 1.06   # it goes with him, so that it stands in the picture
	for i in 16: f.jet(p + Vector3(0.7 * rng.randfn(), 0, 0.7 * rng.randfn()), Vector3(0.10 * rng.randfn(), 1.0, 0.10 * rng.randfn()).normalized(), 25.0 - 0.9 * i, w, 2.4, 0.11, 5.0, 0.25, w, 1.0, 0.28, 0.45, 0.9, 0.025 * i)
	for i in 18: var a := TAU * i / 18.0 + 0.3 * rng.randf(); f.jet(p, Vector3(cos(a) * 0.6, 1.0, sin(a) * 0.6).normalized(), 15.0 + 6.0 * rng.randf(), w, 1.9, 0.18, 3.4, 0.12, w, 1.0, 0.40, 0.6, 0.8, 0.06 * rng.randf())
	for i in 8: f.jet(p + Vector3.UP * 4.0, Vector3(0.5 * rng.randfn(), 1.0, 0.5 * rng.randfn()).normalized(), 9.0, w, 2.6, 0.40, 2.2, 0.2, w, 0.8, 0.5, 1.0, 1.4, 0.2 * rng.randf(), 2)
func sparks(p: Vector3, v: Vector3, k: float) -> void: var f := _get_fx(); if f and f.has_method(&"sparks"): f.sparks(p, v, k)
func said_hound(n: int) -> void: _note(["", "", "HOUND step 2", "HOUND step 3", "HOUND broken, the wave takes it"][n]); event.emit(&"hound_hurt", {"step": n}); tell(["", "", "It burns", "It burns more", "The wave takes it"][n], &"help", 2.6 if n == 4 else 1.6); add("Hound hit" if n < 4 else "Hound down", 500 if n < 4 else 3000, 0.5 if n < 4 else 2.0)
func killed_hound(e, _how: StringName) -> void: stats.kills["hound by wave"] = 1; stats.style += 1; lights = T.LIGHTS; _note("kill: hound")

## The tube is his choice. Now and then the lip reaches out for three seconds. If he rides up to it, the wave closes over him; if he stays low, he passes before it.
func _tube(dt: float) -> void:
	var r = Sim.rider; var dep: float = float(r.tube.get("depth", 0.0)) if hidden_in_wave else 0.0; deep = dep > T.DEEP; tube_depth = clampf((dep - T.DEEP_FROM) / (T.DEEP_BLAST - T.DEEP_FROM), 0.0, 1.0); tube_danger = clampf(float(r.tube.get("danger", 0.0)), 0.0, 1.0) if hidden_in_wave else 0.0; _warn_deep(dt); _deep_t = 0.0 if dep > T.DEEP_BLAST else _deep_t + dt; tube_comes = maxf(0.0, tube_comes - dt)
	if hidden_in_wave:
		if not _in_tube: _in_tube = true; _mine = _tube_left > 0.0; event.emit(&"tube_in", {}); _was_deep = false
		_tube_left -= dt; spit_in = maxf(0.0, _tube_left) if _mine else -1.0; if not _mine: _was_deep = _deep_t < 2.0   # an order of the story: nobody knows when it opens
		if _tube_left <= 0.0 and _tube_left > -0.6 and dep > T.DEEP_BLAST: _was_deep = true
		_asked = false
		if tube_depth >= 1.0 and not _told: _told = true; event.emit(&"blast_ready", {})
		tube_comes = 0.0; offer = 0.0; _offer_wait = _gap_of_offers(); return
	spit_in = -1.0; _tube_left -= dt; _told = false; _in_tube = false
	if not on_wave: offer = 0.0; _offer_wait = T.OFFER_FIRST
	elif plain() or (mode == &"told" and not offers and not _asked): offer = 0.0
	elif r.line.is_empty(): pass   # in the air: the offer waits
	elif offer > 0.0:
		offer -= dt
		if float(r.line.height) > T.OFFER_UP and Sim.waves.tube(T.TUBE): offer = 0.0; tube_comes = 5.0; _tube_left = 5.0 + T.TUBE - 1.6; _offer_wait = _gap_of_offers() + 6.0; _note("he goes for the tube"); tell("Into the tube", &"help", 1.4); event.emit(&"tube_taken", {})
		elif offer <= 0.0: offer = 0.0; _offer_wait = _gap_of_offers(); _asked = false; _note("he passed before the tube")
	else:
		_offer_wait = minf(_offer_wait, _gap_of_offers()) - dt; if _offer_wait <= 0.0 and _gap_of_offers() < 90.0 and _tube_left <= 0.0 and can_tube() and r.mode == &"ride": offer = T.OFFER; _note("the lip reaches out: up = tube, low = past it"); tell("Tube:  %s = up to the lip" % up_key(), &"help", T.OFFER - 0.2); event.emit(&"tube_offer", {})
## A heavy Rider can only be broken by the lip: then the offer comes often.
func _gap_of_offers() -> float:
	for e in enemies:
		if e.kind == &"hound": return 99.0   # it asks for the tube itself
		if e.kind == &"rider" and e.heavy: return 3.0
	return T.OFFER_GAP
func up_key() -> String: return "A" if _side > 0.0 else "D"

## The enemy that is about to shoot, then the one nearest to the middle of the picture. A little faithful to the last one, so the mark does not jump.
func _pick() -> void:
	var best = null; var score := -1e9
	for e in enemies:
		if e.dead or asleep or e.state == &"pulled" or e.state == &"end" or not e.in_view or not e.free_line or e.dist > T.SHOT_RANGE: continue
		var s: float = 3.0 * float(e.open()) + e.warning() - Vector2(e.ndc.x, e.ndc.y * 0.6).length() - e.dist * 0.012 + (0.45 if e == target else 0.0)
		if s > score: score = s; best = e
	target = best

func _fire(dt: float) -> void:
	_shot_t -= dt; dry = tide < T.SHOT_COST; firing = hold_fire and target != null and not falling and not asleep
	if asleep or not hold_fire or _shot_t > 0.0 or target == null or falling: return
	_shot_t = T.SHOT_GAP; muzzle = 1.0 if not dry else 0.4; stats.shots += 1; shots.shoot(_hand() - anchor, target, T.POWER_DRY if dry else (T.POWER_STRONG if tide >= T.STRONG else 1.0)); event.emit(&"shot", {}); if not dry: tide -= T.SHOT_COST
	elif stats.shots % 5 == 0: event.emit(&"dry", {})

## The mouth of the glove, or the right hand.
func _hand() -> Vector3:
	if _glove_node and is_instance_valid(_glove_node) and _glove_node.mark.has("muzzle"): var p: Vector3 = _glove_node.mark.muzzle.global_position; if p.distance_to(chest) < 2.5: return p
	if _surfer == null: _surfer = get_tree().get_first_node_in_group(&"surfer")
	var h: Variant = _surfer.get(&"hand_r") if _surfer else null
	return h if h is Vector3 and h.distance_to(chest) < 2.5 else chest + ahead * 0.5 + Vector3.UP * 0.2
var _glove_node = null
var _glove_try := 0
## The glove on his right forearm (machines/README.md). When the surfer module has its own, that one is used.
func _wear() -> void:
	if _glove_node or _glove_try > 3 or _surfer == null: return
	_glove_try += 1; _glove_node = get_tree().get_first_node_in_group(&"tide_glove"); if _glove_node: return
	var sk: Skeleton3D = _surfer.get(&"skel"); if sk == null or sk.find_bone("foreR") < 0: return
	var b := BoneAttachment3D.new(); b.bone_name = "foreR"; sk.add_child(b); var g: Node3D = (load("res://machines/glove.tscn") as PackedScene).instantiate(); b.add_child(g); g.transform = TideGlove.ON_ARM; _glove_node = g
func _glove_light() -> void:
	var g = _glove_node; if g == null or not is_instance_valid(g): return
	g.lights = 0.0 if asleep else float(lights); g.tide = tide / T.TIDE_MAX; g.awake = 0.0 if asleep else smoothstep(0.0, 0.5, waking); if muzzle > 0.95: g.shot = 1.0
	if _surfer.get(&"skel") and not _surfer.has_method(&"glove"): g.follow(_surfer.skel)

# ---------------------------------------------------------------- hits
func hit(e, power: float, how: StringName) -> void: 
	var open: bool = e.open() or how != &"shot"; stats.hits += 1; stats.closed += int(not open); event.emit(&"hit", {"kind": e.kind, "open": open}); _hit_fx(e, open); e.hurt(power * e.worn() * (e.plates() if e.heavy else 1.0) * (1.0 if open else (T.ARMOUR_STRONG if power > 1.0 else T.ARMOUR)), how)
	if open: _learned.shot += 1
	else: e.flash = 0.35

func killed(e, how: StringName) -> void:
	var air: bool = Sim.rider.mode == &"air" and how == &"shot"; if air: how = &"air"
	var big: bool = e.kind == &"rider"; var style := how != &"shot"; var k := "%s by %s" % [e.kind, how]; stats.kills[k] = int(stats.kills.get(k, 0)) + 1; _note("kill: " + k); event.emit(&"kill", {"kind": e.kind, "how": how, "pos": e.world(), "style": style})
	if style: stats.style += 1; pay(T.PAY_STYLE); var w: String = {&"spray": "Washed away", &"dash": "Straight through", &"wave": "Fed to the wave", &"air": "From the air", &"surge": "Swept away", &"blast": "Blown away"}.get(how, ""); tell(w, &"help", 1.2); add(w, 600 if big else 400, 1.0)
	else: add("Gull down" if not big else "Rider down", 250 if big else 100, 0.1)
	shots.flash(e.rel, 7.0 if big else 4.5, T.HELP_HOT if style else Color(1.0, 0.8, 0.5), 0.3); var f := _get_fx(); if f and f.has_method(&"sparks"): f.sparks(e.world(), e.vel * 0.3 + anchor_v, 1.0)
	e.start_fall(how); stop(0.12 if big else 0.04)
func _hit_fx(e, open: bool) -> void:
	var f := _get_fx(); if f == null or not f.has_method(&"tide_hit"): return
	var p: Vector3 = e.world(); var n: Vector3 = (chest - p).normalized(); f.tide_hit(p + n * 0.5, n, open); if not open: f.sparks(p + n * 0.6, n * 5.0 + anchor_v, 0.4)

## An attack reaches him. true = it is used up. No hits in the air, in the tube, in a dash or just after a hit.
func touch(by) -> bool:
	if falling or not on_wave or Sim.rider.safe > 0.0 or _surge_t > 0.0 or ("kind" in by and _guard > 0.0): return false
	if hidden_in_wave and ("kind" in by or deep or (by.from and by.from.kind == &"hound")): return false   # in the tube only a ball that comes down the opening can find him
	if dash_t > 0.0: return by is Object and "tail" in by
	if Sim.rider.mode == &"air" or safe_t > 0.0: return false
	var jet: bool = "kind" in by; var seen: float = by.seen; safe_t = T.SAFE_AFTER_HIT; _spared = easy and not _spared; lights -= 0 if _spared or asleep else 1; add("Hit", 0, 0.0); stats.hurt.append({"by": "rider" if jet else "gull", "seen": snappedf(seen, 0.01), "t": snappedf(director.clear_time, 0.1), "wave": director.n + 1})
	_note("HIT by " + ("rider" if jet else ("shell of the hound" if by.from and by.from.kind == &"hound" else "ball of a gull")) + (" (seen %.2f s, state %s, role %s)" % [seen, by.state if jet else "-", by.role if jet else (by.from.role if by.from else "")] if Shot.arg("notes") != "" else "")); event.emit(&"hurt", {"by": "rider" if jet else "gull", "lights": lights}); marks.hurt(); splash(chest, 0.8); stop(0.08)
	if lights > 0 or asleep: var d: Vector3 = by.vel.normalized(); d.y = 0.0; Sim.push(d * (7.0 if jet else 3.0))
	if lights <= 0 and not asleep: lights = 0; stats.falls += 1; fight_falls += 1; mercy = clampf(fight_falls * 0.5, 0.0, 1.0); _note("no light left: he falls"); event.emit(&"lost", {}); tell("No light left", &"hurt", 2.0); _fall(by, jet)
	return true

func _fall(by, jet: bool) -> void: var d: Vector3 = by.vel; d.y = 0.0; Sim.knock(d.normalized() * (10.0 if jet else 6.0) + Vector3.UP * 4.0); Sim.rescue(3.0)
## The Rider on the wall does not let him pass
func pressed_down(e) -> void: Sim.push(shore * 7.0); tell("The way up is closed", &"hurt", 0.9); splash(chest, 0.6); _note("a rider presses him down"); event.emit(&"blocked", {"id": e.id})

func throw_ball(e, to: Vector3) -> void: shots.throw_ball(e, to); shots.flash(e.rel, 3.0, T.HURT, 0.2)
## The rank: what cost most is the one line of reason.
func rank() -> Dictionary:
	var kills := 0; for k: String in stats.kills: kills += int(stats.kills[k])
	var h: int = stats.hurt.size(); var sec: float = director.clear_time; var share: float = float(stats.style) / maxf(kills, 1.0); var why := {"%d hit%s taken" % [h, "" if h == 1 else "s"]: 9.0 * h, "%d fall%s" % [stats.falls, "" if stats.falls == 1 else "s"]: 18.0 * stats.falls, "only %d of %d with style" % [stats.style, kills]: 45.0 * maxf(0.0, 0.6 - share), "%d seconds, too slow" % int(sec): clampf((sec - T.PAR) * 0.5, 0.0, 25.0)}
	var lost := 0.0; var most := 0.0; var line := "no hit, all style"
	for w: String in why: lost += why[w]; if why[w] > most: most = why[w]; line = w
	return {"rank": "S" if lost <= 10.0 else ("A" if lost <= 25.0 else ("B" if lost <= 42.0 else "C")), "reason": line, "lost": lost, "seconds": sec, "hits": h, "falls": stats.falls, "style": stats.style, "kills": kills, "perfect": stats.perfect, "points": points}
func finish() -> void:
	var d := rank(); _note("rank %s: %s (lost %d)" % [d.rank, d.reason, int(d.lost)]); result.emit(d)
	if _ui and _ui.has_method(&"rank_card"): _ui.rank_card(d.rank, d.reason, d.points)
	else: marks.finished(d)

func said(what: StringName, e) -> void:
	match what:
		&"wave": get_tree().call_group(&"audio", &"music", &"red", -1.0); starts.append("%.0f s, %.0f m, %.0f s after the last" % [director.clear_time, Sim.rider.H, director.clear_time - _cleared]); tell("Wave %d   %s" % [director.n + 1, director.groups[director.n].name], &"big", 2.2, true); _note("wave %d starts" % (director.n + 1))
		&"clear": _new_fight(); _cleared = director.clear_time; lights = mini(T.LIGHTS, lights + 1); _note("a light back"); tell("Clear", &"help", 1.6, true); _note("wave %d clear" % director.n)
		&"done": get_tree().call_group(&"audio", &"music", &"", 0.0); finish(); _note("all clear after %.0f s" % director.clear_time)
		&"ram": _note("rider rams")
		&"miss": _note("rider missed him")
	event.emit(what, {"group": director.n + 1})

## The moment to turn is short, so this text is big and comes at once.
var _called := false
func _call_turn() -> void:
	var r = Sim.rider; var there: bool = not on_wave and _off > 4.5 and not falling and r.mode == &"ride" and r.H > 6.0 and r.water_normal.z > 0.05 and r.y01 > 0.03 and r.y01 < 0.8 and r.basis.z.z < 0.3
	if there and not _called: tell("Turn now   A or D", &"big", 0.9)
	_called = there

## High enough and long enough for a tube
func can_tube() -> bool: return on_wave and Sim.rider.H >= T.TUBE_WAVE and Sim.waves.left > T.TUBE_ROOM
## He rides a wave that is worth a fight. A short low place in it does not count.
func good_wave() -> bool: return on_wave and _flat_t < 0.8
var _flat_t := 9.0
func _hound() -> bool:
	for e in enemies: if e.kind == &"hound" and e.state != &"end": return true
	return false
## The engine of the Hound opens: an empty glove takes some heat from it, so that each opening is worth one good burst.
func burst() -> void:
	if tide < T.BURST and not asleep: tide = T.BURST; _note("the open engine fills the glove a little"); event.emit(&"burst", {}); _ring_light()

## A lesson comes at most `times` times, each time for `sec` seconds. Then only the signs speak.
var _lessons := {}                     ## key -> [how often, last step, seconds of this time]
var _low_t := 0.0
func lesson(key: String, text: String, times := 2, sec := 4.0) -> String:
	var q: Array = _lessons.get(key, [0, -99, 0.0])
	if _tick - int(q[1]) > 30: q[0] += 1; q[2] = 0.0; if q[0] <= times: _note("lesson: " + text)
	q[1] = _tick; q[2] += Sim.dt; _lessons[key] = q; return text if q[0] <= times and q[2] < sec else ""
## The line about TIDE stays for 3.5 s when it has begun: the next text pushed it away before he could read it. At most two times in a chapter.
var _line_t := 0.0
var _line_n := {}
func _low_line(may := true) -> String:
	var text := "Ride high to fill the TIDE"; if not may: _line_t = 0.0; return ""
	if _line_t > 0.0: return text
	if _low_t < T.LOW_WAIT: return ""
	var st := get_tree().get_first_node_in_group(&"story"); var n: int = int(st.get(&"number")) if st else 0; if int(_line_n.get(n, 0)) >= 2: return ""
	_line_n[n] = int(_line_n.get(n, 0)) + 1; _line_t = 3.5; _note("lesson: " + text); return text
## Too near to the white water in the tube: this comes in each mode, also while the glove sleeps. Only while he holds the key to the wave.
var _deep_said := 0.0
func _warn_deep(dt: float) -> void:
	_deep_said -= dt; if not hidden_in_wave or falling or tube_danger < 0.05 or Sim.get(&"tube_safe") == true: return
	if _deep_said > 0.0: return
	if turn_key != (1.0 if up_key() == "D" else -1.0): return      # he has let go: that saves him
	_deep_said = 1.6; var t := "Too deep: let go"      # measured (test_deep.gd): only who holds on falls
	_note(t); say.emit(t, &"hurt", 1.4, false); if _ui: _ui.say(t, &"danger", 1.4)

func _on_sim(type: StringName, d: Dictionary) -> void:
	match type:
		&"tubeOut": _spit(d)
		&"land":
			var n: int = d.get("tricks", []).size(); if n: var p: float = (18.0 if d.get("quality", "") == "clean" else 12.0) + 5.0 * (n - 1); p = minf(p, 25.0); pay(p); tell("+%d TIDE" % int(p), &"help", 0.9); _note("trick +%d TIDE" % int(p))
		&"respawn": lights = T.LIGHTS if lights <= 0 and not asleep else lights
		&"wipeout": _note("wipeout"); if (lights > 0 or asleep) and not plain(): Sim.rescue(3.0)

## One quiet line: what he should do now. Each lesson goes away when he has done it.
func _advice_fight() -> String:
	for e in enemies: if e.kind == &"hound": var low1: String = _low_line(e.row <= 0) if e.state != &"end" else ""; return low1 if low1 != "" else e.tip()   # never "high" while its shells fall high
	for e in enemies: if e.kind == &"rider" and e.horn() and _learned.dash < 3: return "Dash now:  Shift" if tide >= T.DASH_COST else "It rams:  jump"
	if shots.arrives() < 90.0 and _learned.back < 2 and Sim.rider.mode != &"air": return "Turn when the ball is near:  A or D"      # one text: a second one, "now", came to the screen after the ball
	var low := _low_line(); if low != "": return low
	if target and _learned.shot < 3: return "Shoot when the eye opens:  left mouse or F" if target.open() or _learned.shot == 0 else ""
	return ""
func _advice() -> String:
	var r = Sim.rider; if falling or director.done or asleep: return ""
	if mode == &"told": return _advice_fight() if on_wave else ""
	if not on_wave:
		if r.speed < 4.0 or r.mode == &"air": return ""
		if r.basis.z.z < 0.0 and Sim.waves.next_in() > 0.0 and Sim.waves.next_in() < 3.5: return "A wave! Turn A or D on its face"
		return "Turn round, out to sea: the next wave comes" if r.basis.z.z > 0.2 and _off > 3.0 else ""
	for e in enemies: if e.kind == &"hound": var low1: String = _low_line(e.row <= 0) if e.state != &"end" else ""; return low1 if low1 != "" else e.tip()   # never "high" while its shells fall high
	for e in enemies: if e.kind == &"rider" and e.horn() and _learned.dash < 3: return "Dash now:  Shift" if tide >= T.DASH_COST else "It rams:  jump"
	if offer > 0.0:
		for e in enemies: if e.kind == &"rider" and e.heavy: return "Go up to the lip: the Rider follows, and the wave eats it"
		return "Stay low to pass it"
	if shots.arrives() < 90.0 and _learned.back < 2 and Sim.rider.mode != &"air": return "Turn when the ball is near:  A or D"      # one text: a second one, "now", came to the screen after the ball
	if hidden_in_wave: return "%s = deeper: more power, more danger. Deep at the end = Blast" % up_key() if _learned.tube < 12.0 and tube_depth < 1.0 else ""
	for e in enemies: if e.kind == &"rider" and e.heavy and e.state != &"come": return "Too heavy for shots. Lead it under the lip"
	var low := _low_line(); if low != "": return low
	if target and _learned.shot < 3: return "Shoot when the eye opens:  left mouse or F" if target.open() or _learned.shot == 0 else ""
	return ""
var _learned := {"dash": 0, "shot": 0, "back": 0, "surge": 0, "tube": 0.0}

func _note(t: String) -> void:
	if Shot.arg("player") != "" or Shot.arg("notes") != "": print("ACTION %.2f %s   tide %.0f lights %d" % [Sim.time, t, tide, lights])
	recent.append("%.1f %s" % [Sim.time, t]); if recent.size() > 24: recent.pop_front()

# ---------------------------------------------------------------- water and time
## Hit stop: sea, man, camera and the fight stand almost still for a moment.
func stop(sec: float, k := 0.15) -> void: if not auto: Sim.hit_stop(sec, k)

func _get_fx() -> Node:
	if not _fx_known: _fx_known = true; for c in get_parent().get_children(): if c.has_method(&"crown") and c.has_method(&"jet"): _fx = c
	return _fx
func splash(p: Vector3, k: float, high := false) -> void:
	var f := _get_fx(); if f == null: return
	var w := Vector3(anchor_v.x, 0, anchor_v.z) * 0.55; if not high or p.y < 3.0: f.crown(p, Vector3.UP, ahead, w, 7.0 * k, 0.5)
	for i in int(3 + 5 * k): var a := TAU * rng.randf(); var el := 0.3 + 1.0 * rng.randf(); f.jet(p, Vector3(cos(a) * cos(el), sin(el), sin(a) * cos(el)), (6.0 + 7.0 * rng.randf()) * sqrt(k), w, 0.9, 0.26, 1.3 * k, 0.05, w, 0.9)
## The wake of a jet ski
func wake(p: Vector3, b: Basis, way: Vector3, k: float) -> void:
	var f := _get_fx(); if f: var s := signf(rng.randf() - 0.5); f.jet(p, (-b.z * 0.7 + Vector3.UP * 0.75 + b.x * s * 0.5).normalized(), 5.0 + 4.0 * k * rng.randf(), way * 0.45, 0.7, 0.3, 0.9 * k, 0.05, way * 0.6, 0.6)
## The fan of a hard turn, to the open side
func _blade(power: float, to := Vector3.ZERO) -> void: var f := _get_fx(); if f and f.has_method(&"spray_blade"): f.spray_blade(power, to if to != Vector3.ZERO else (shore * 0.8 + ahead * 0.6).normalized())
func _dash_fx(on: bool) -> void: var f := _get_fx(); if f and f.has_method(&"dash"): f.dash(on)
func _ring_light() -> void: var f := _get_fx(); if f and f.has_method(&"ring_light"): f.ring_light(_hand())
func smoke(p: Vector3, v: Vector3, k: float) -> void: var f := _get_fx(); if f and f.has_method(&"smoke"): f.smoke(p, v, k)
func splash_big(p: Vector3, v: Vector3, size: float) -> void: var f := _get_fx(); if f and f.has_method(&"splash_big"): f.splash_big(p, v, size)

# ---------------------------------------------------------------- for the judge (main/check.gd)
func report() -> Dictionary:
	var list: Array = []
	for e in enemies:
		if e.dead: continue
		var where := "in the picture" if e.in_view else ("behind water" if absf(e.ndc.x) < 0.96 and e.ndc.z > 1.0 else ("off the picture, right" if e.ndc.x * signf(e.ndc.z) > 0.0 else "off the picture, left"))
		list.append({"kind": String(e.kind), "distance_m": snappedf(e.dist, 1.0), "where": where, "picture_x": snappedf(clampf(e.ndc.x, -9, 9), 0.01), "picture_y": snappedf(clampf(e.ndc.y, -9, 9), 0.01), "state": {&"come": "comes", &"hold": "flies beside you", &"warn": "WARNING, attacks in %.1f s" % maxf(0.0, (T.GULL_WARN if e.kind == &"gull" else (e._warn() if e.kind == &"hound" else T.JET_WARN)) - e.st), &"look": "looks for him with its light", &"wait": "will shell the WHOLE face: tube or jump", &"fire": "FIRES A ROW", &"open": "its engine is OPEN", &"end": "is broken, the wave takes it", &"show": "gets ready to ram" if e.kind != &"rider" or e.role != &"block" else "sits high on the wall, gets ready to ram", &"ram": "RAMS NOW", &"over": "missed, turns", &"pulled": "something pulls it under", &"dive": "dives close past you", &"circle": "waits far away"}.get(e.state, String(e.state)), "life": "%d of %d" % [ceili(e.life), ceili(e.most)], "eye": "OPEN, full damage" if e.open() else "closed, a third of the damage", "is_target": e == target})
		if e.kind == &"hound": list[-1]["shells"] = {-1: "fall LOW: go up", 1: "fall HIGH: go down", 2: "fall EVERYWHERE: tube or jump", 0: "no"}[e.row]; list[-1]["step"] = e.step
	var o := {"tide": snappedf(tide, 1.0), "lights": lights, "wave": mini(director.n + 1, 3), "phase": "all clear" if director.done else ("fight" if director.fighting else "calm"), "heads": "along the wave" if on_wave else ("to the shore, turn round" if Sim.rider.basis.z.z > 0.3 else "out to sea"), "next_good_wave_in_s": snappedf(Sim.waves.next_in(), 0.1), "turn_now": _called, "tube": "in it, deep" if deep else ("in it" if hidden_in_wave else ("closes over him in %.1f s" % tube_comes if tube_comes > 0.0 else ("offered for %.1f s: ride up (%s) to go in" % [offer, up_key()] if offer > 0.0 else "no"))), "height_on_face": snappedf(float(Sim.rider.line.get("height", 0.0)), 0.01), "up_key": up_key(), "machines_left": 0 if director.done else director.left(), "on_wave_for_fight": on_wave, "enemies": list, "balls_flying": shots.balls_now(), "seconds": snappedf(director.clear_time, 0.1), "hits_taken": stats.hurt.size(), "style_kills": stats.style, "dash": "SURGE ready" if surge_ready else ("ready" if dash_ready >= 1.0 and tide >= T.DASH_COST else ("no TIDE" if tide < T.DASH_COST else "ready in %.1f s" % _dash_gap)), "ball_arrives_in_s": snappedf(shots.arrives(), 0.01) if shots.arrives() < 9.0 else -1.0, "spray": "blocked %.1f s" % spray_blocked if spray_blocked > 0.0 else ("PERFECT now" if spray_perfect else ("NOW" if spray_window > 0.0 else "no ball near")), "tube_depth": snappedf(tube_depth, 0.01), "tube_danger": snappedf(tube_danger, 0.01), "wave_opens_in_s": snappedf(spit_in, 0.1), "advice": _tip, "mode": String(mode), "glove_asleep": asleep, "combo": {"points_at_risk": Sim.score.pot, "multiplier": Sim.score.mult, "fight_points": points}, "rank": rank().rank if director.done else "-", "reason": rank().reason if director.done else "", "action_events": recent.duplicate()}
	recent.clear(); return o
