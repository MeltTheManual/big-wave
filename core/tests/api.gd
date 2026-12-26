extends Node
## Checks of core/sim.gd with the real C++ core and real key events, without a picture: python core/tests/run.py api
var _bad := 0
var _seen := {}
var _states: Array = []
func ok(v: bool, t: String) -> void: print("ok   " if v else "FAIL ", t); if not v: _bad += 1
func key(k: Key, down: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e); Input.flush_buffered_events()
func pad(b: JoyButton, down: bool) -> void: var e := InputEventJoypadButton.new(); e.device = 0; e.button_index = b; e.pressed = down; e.pressure = 1.0 if down else 0.0; Input.parse_input_event(e); Input.flush_buffered_events()
func axis(a: JoyAxis, v: float) -> void: var e := InputEventJoypadMotion.new(); e.device = 0; e.axis = a; e.axis_value = v; Input.parse_input_event(e); Input.flush_buffered_events()
func wait(s: float) -> void:
	var n := ceili(s * 60.0)
	for i in n: Sim._process(1.0 / 60.0)
func _ready() -> void:
	await get_tree().process_frame; Sim.set_process(false)
	if Sim.native == null: ok(false, "the native core is loaded"); get_tree().quit(1); return
	Sim.event.connect(func(t: StringName, d: Dictionary) -> void: _seen[t] = d); Sim.state_changed.connect(func(s: StringName) -> void: _states.append(s)); Sim._exact_time = true; var r := Sim.rider; Sim.records.heat = 0; Sim.native.set_record(0.0)
	ok(Sim.state == &"demo" and r.sit > 0.99, "title: he rests"); var p := r.pos; wait(3.0); ok(r.pos.distance_to(p) < 0.6, "title: he stays, moved %.2f m" % r.pos.distance_to(p))
	var c0 := Sim.cam_transform; var p1 := r.pos; key(KEY_W, true); Sim.start(&"free"); Sim._process(1.0 / 60.0); ok(Sim.cam_transform.origin.distance_to(c0.origin) < 0.02 and Sim.cam_transform.basis.z.angle_to(c0.basis.z) < 0.002 and r.pos.distance_to(p1) < 0.05 and not Sim.cam_cut and Sim.score.total == 0, "from the title without a cut: camera %.4f m, rider %.4f m in one picture" % [Sim.cam_transform.origin.distance_to(c0.origin), r.pos.distance_to(p1)]); ok(Sim.state == &"free" and _states == [&"free"] and _seen.has(&"state"), "start(): state and signals"); wait(2.0); ok(r.speed > 6.0 and r.sit < 0.05, "W held while the menu closes: he goes, %.1f m/s" % r.speed)
	key(KEY_W, false); wait(5.0); ok(r.speed < 0.05, "W up: he stops"); key(KEY_UP, true); wait(1.5); ok(r.speed > 4.0, "arrow up = go"); key(KEY_UP, false); axis(JOY_AXIS_TRIGGER_RIGHT, 1.0); wait(1.0); ok(r.speed > 5.0, "right trigger = go"); axis(JOY_AXIS_LEFT_X, 0.5); wait(0.6); var half := r.steer; axis(JOY_AXIS_LEFT_X, 1.0); wait(0.6); ok(half > 0.3 and half < 0.6 and r.steer > 0.95, "left stick steers, half way = a soft turn: %.2f, %.2f" % [half, r.steer]); axis(JOY_AXIS_LEFT_X, 0.0); axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_seen.clear(); key(KEY_SPACE, true); key(KEY_SPACE, false); Sim._process(1.0 / 60.0); wait(0.2); ok(_seen.has(&"takeoff"), "a tap of Space between two frames makes a jump"); wait(2.0); pad(JOY_BUTTON_A, true); wait(0.1); pad(JOY_BUTTON_A, false); wait(0.1); ok(r.mode == &"air" and r.air.time > 0.0, "gamepad A = jump"); wait(2.0)
	key(KEY_A, true); key(KEY_D, true); wait(0.5); ok(Sim.pause_hold > 0.4 and Sim.pause_hold < 0.8, "A + D: the ring fills, %.2f" % Sim.pause_hold); wait(0.5); ok(Sim.paused and _seen.has(&"pause"), "A + D held: pause"); key(KEY_A, false); key(KEY_D, false); var t := Sim.time; p = Sim.cam_transform.origin; wait(1.0); ok(Sim.time == t and Sim.cam_transform.origin == p, "in a pause nothing moves")
	_seen.clear(); key(KEY_SPACE, true); Sim.set_paused(false); wait(0.3); key(KEY_SPACE, false); wait(0.3); ok(not Sim.paused and not _seen.has(&"takeoff"), "Space that closed the menu does not jump")
	key(KEY_ESCAPE, true); await get_tree().process_frame; key(KEY_ESCAPE, false); await get_tree().process_frame; ok(Sim.paused, "Esc = pause"); Sim.paused = false; ok(not Sim.paused, "paused can be set directly"); Sim.notification(NOTIFICATION_APPLICATION_FOCUS_OUT); ok(Sim.paused, "loss of the focus = pause"); Sim.set_paused(false)
	Sim.start(&"heat"); Sim._process(1.0 / 60.0); ok(Sim.cam_cut, "a new ride from a running ride cuts, and all modules see it"); Sim._process(1.0 / 60.0); ok(not Sim.cam_cut, "only for one picture"); ok(Sim.state == &"heat" and Sim.time_left > 119.0, "heat: %.1f s" % Sim.time_left); key(KEY_W, true); wait(3.0); ok(absf(Sim.time_left - 117.0) < 0.1, "the clock runs"); Sim._alone = true; Sim.native.set_time_left(0.02); wait(0.5); Sim._alone = false; ok(Sim.state == &"over" and Sim.result.has("total") and Sim.result.has("best"), "the end of a heat: %s" % str(Sim.result)); key(KEY_W, false); Sim.quit_to_menu(); ok(Sim.state == &"demo", "quit_to_menu()"); Sim.set_paused(true); ok(not Sim.paused, "no pause in the menu")
	var c: PackedVector2Array = Sim.native.column(r.pos.x, r.pos.z); ok(c.size() == 1 and absf(c[0].x - Sim.native.height(r.pos.x, r.pos.z)) < 1e-4 and absf(Sim.native.sea_height(3.0, 5.0)) < 1.5 and Sim.native.heights(PackedVector2Array([Vector2(1, 2), Vector2(3, 4)])).size() == 2, "questions: height %.2f m, wind waves %.2f m" % [c[0].x, Sim.native.sea_height(3.0, 5.0)])
	for n in ["table0", "table1"]: ok(FileAccess.get_file_as_bytes("res://core/mock/%s.bin" % n) == Sim.native.call(n), "%s = the file of the recorded rides" % n)
	var sp := Sim.sea_spectrum(); ok(sp[0].size() == 768 * 256 * 16 and sp[1] == FileAccess.get_file_as_bytes("res://core/mock/sea_kw.bin"), "sea spectrum")
	# the even time step: a 75 Hz screen with time stamps that shake
	Sim._exact_time = false; Sim._screen = 1000.0 / 75.0; Sim._period = Sim._screen; Sim._times.fill(Sim._period); var rng := RandomNumberGenerator.new(); rng.seed = 5; var odd := 0; var a := 0.0; var b := 0.0; var late := 0.0
	for i in 400: var now := rng.randf_range(0.0, 0.004); var d := 1.0 / 75.0 + now - late; late = now; a += d; var s: float = Sim._pace(d); b += s; if absf(s - Sim._period / 1000.0) > 2e-4: odd += 1
	ok(odd < 4 and absf(a - b) < 0.05, "even time: %d of 400 steps differ from the screen period, game time off by %.3f s after %.0f s" % [odd, absf(a - b), a]); ok(Sim._pace(0.9) == 0.05, "a stop of 0.9 s: the game goes on 0.05 s")
	Sim._exact_time = true; Sim.native.setup(7, false, true, "free"); var ms := []
	for i in 3600: var u := Time.get_ticks_usec(); Sim._process(1.0 / 60.0); ms.append((Time.get_ticks_usec() - u) / 1000.0)
	ms.sort(); var sum := 0.0; for m: float in ms: sum += m
	ok(sum / 3600.0 < 0.6 and ms[3560] < 2.0, "whole Sim._process with the autopilot: %.3f ms on average, 99 %% %.3f ms, worst %.3f ms" % [sum / 3600.0, ms[3564], ms[-1]])
	Sim.native.setup(7, false, true, "free"); wait(4.0); Sim.native.fall(); wait(0.5); ok(r.mode == &"wipeout" and r.fall.hit >= 0.0 and r.fall.spin > 0.2 and r.fall.vel is Vector3 and r.fall.vel == r.vel, "fall on command: spin %.2f rad, vel %s" % [r.fall.get("spin", -1.0), r.fall.get("vel")]); wait(2.2); ok(r.mode == &"wipeout" and absf(r.fall.spin - TAU) < 0.6, "he has rolled over once: %.2f rad" % r.fall.get("spin", -1.0)); wait(0.5); ok(r.mode != &"wipeout" and r.fall.is_empty(), "he rides again")
	# for the action modules
	key(KEY_W, true); Sim.native.setup(7, false, false, "free"); wait(3.0); Sim.waves.calm(60.0); var eta: float = Sim.waves.request(12.0, 10.0, 1, 40.0, [[10.0, 6.0]]); ok(eta > 6.0 and eta < 18.0 and absf(Sim.waves.next_in() - eta) < 0.5, "a wave on command comes in %.1f s" % eta)
	_seen.clear(); var v0 := r.speed; ok(Sim.dash() and not Sim.dash(), "dash, only one at a time"); wait(0.3); ok(r.dash > 0.9 and r.speed > v0 * 1.4 and _seen.has(&"dash"), "dash: %.1f -> %.1f m/s" % [v0, r.speed]); wait(0.5); ok(r.dash == 0.0 and Sim.push(Vector3(8, 1, 0)), "a bump"); wait(0.1); ok(r.mode == &"ride" and r.wobble > 0.4, "he wobbles, %.2f" % r.wobble)
	var d_on := false
	for i in 1800:
		Sim._process(1.0 / 60.0); var on: bool = r.line.is_empty() and r.H > 6.0 and r.y01 > 0.2 and r.water_normal.z > 0.1
		if on != d_on: key(KEY_D, on); d_on = on
		if not r.line.is_empty() and r.line.time > 3.0: break
	ok(Sim.waves.left > 28.0 and Sim.waves.left < 33.0, "seconds left on the wave: %.1f" % Sim.waves.left); var fp: Dictionary = Sim.face_point(12.0, 0.5); ok(fp.size() == 5 and fp.pos.distance_to(r.pos) < 30.0, "a point on the face"); var head := r.pos + Vector3(0, 1.2, 0); ok(not Sim.water_between(head, Sim.cam_transform.origin) and Sim.water_between(head, r.pos + Vector3(0, 0, -70)), "water between two points")
	ok(Sim.knock(Vector3(0, 2, 8)) and Sim.rescue(3.0) and not Sim.knock(Vector3.ZERO), "a real fall"); wait(2.8); ok(r.mode == &"wipeout", "he is in the water"); wait(0.4); ok(r.mode != &"wipeout" and r.safe > 1.5 and not r.line.is_empty() and not Sim.knock(Vector3.UP), "rescued on the same wave, protected %.1f s" % r.safe); key(KEY_W, false)
	Sim.assist = 1; ok(Sim.assist == 1, "assist on"); Sim.assist = 0; var t0 := Sim.time; Sim.hit_stop(0.1); wait(0.1); ok(Sim.time - t0 < 0.03, "hit stop: 0.10 s are %.3f s of the game" % (Sim.time - t0)); t0 = Sim.time; wait(0.1); ok(Sim.time - t0 > 0.09, "and then it goes on")
	print("%d FAILED" % _bad if _bad else "all passed"); get_tree().quit(1 if _bad else 0)
