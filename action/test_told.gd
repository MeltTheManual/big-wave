extends "players.gd"
## TEST TOLD - the calls that the story uses, without a picture: python tools/run.py --timeout=25 godot --headless --quit-after 5 res://action/test_told.tscn
var bad := 0
func ok(what: String, yes: bool) -> void: print("  %s  %s" % ["ok   " if yes else "WRONG", what]); bad += int(not yes)
func go(sec: float, who := "both", until := Callable()) -> void:
	var t0: float = Sim.time
	while Sim.time - t0 < sec and not (until.is_valid() and until.call()): _sea(); _think(who, 1.0 / 60.0); Sim.native.step(1.0 / 60.0, keys, 0.0); Sim._read_state(); Sim._send_events(); A.tick(Sim.dt)
## The part of story/sea.gd: a good wave when he has none
var _next := 0.0
func _sea() -> void:
	if Sim.time > _next and not A.on_wave: _next = Sim.time + 3.0; var t: float = Sim.waves.next_in(); if t < 0.0 or t > 8.0: Sim.waves.request(6.0, 9.0, 1, 75.0, [])
func _ready() -> void:
	Sim.set_process(false); Sim._alone = true; Sim.native.setup(7, false, false, "free"); Sim.native.take_events(); Sim._read_state(); _r.seed = 5; A = (load("res://action/action.tscn") as PackedScene).instantiate(); A.auto = true; add_child(A); A.set_process(false); var said: Array = []; var ev := {}
	A.say.connect(func(t: String, _k: StringName, _s: float, _l: bool) -> void: said.append(t)); A.event.connect(func(t: StringName, _d: Dictionary) -> void: ev[t] = int(ev.get(t, 0)) + 1)
	A.set_mode(&"told"); A.asleep = true; Sim.waves.request(6.0, 9.0, 1, 75.0, []); go(14.0)
	ok("told: no machine comes by itself, fight_left 0", A.fight_left() == 0 and A.enemies.is_empty()); ok("asleep: TIDE stays 0", A.tide == 0.0); A.press_dash = true; A.tick(1.0 / 60.0); ok("asleep: a dash works without price", A.dash_on > 0.9 and A.tide == 0.0); ok("asleep: no words", said.is_empty())
	A.restart(); ok("asleep: restart() fills nothing (TIDE %.0f, lights %d)" % [A.tide, A.lights], A.tide == 0.0 and A.lights == 0); A.wake_glove(); go(2.2); ok("wake_glove: TIDE %.0f, lights %d" % [A.tide, A.lights], A.tide >= 40.0 and A.lights == 5 and ev.get(&"wake", 0) == 1)
	A.fight([["gull", 9, 0.0, "low"], ["gull", 9, 0.6, "high"], ["rider", 1, 0.8, "ram"]], 1.3); ok("fight(): fight_left %d" % A.fight_left(), A.fight_left() == 3); go(1.5); A.fight([["gull", 9, 0.0, "low"], ["gull", 9, 0.6, "high"], ["rider", 1, 0.8, "ram"]], 1.3); ok("fight() again from a checkpoint clears the machines", A.enemies.is_empty() and A.fight_left() == 3)
	go(60.0, "both", func() -> bool: return A.fight_left() == 0); go(0.1); print("    after %.0f s, on wave %s, left %s" % [A.stats.wave_s, A.on_wave, A.enemies.map(func(e) -> String: return "%s %s life %.1f" % [e.kind, e.state, e.life])]); ok("the fight ends (%d kills, %d hits), fighting %s" % [A.stats.kills.size(), A.stats.hurt.size(), A.director.fighting], A.fight_left() == 0 and ev.get(&"fight_over", 0) == 1)
	ok("no big words, no result: %s" % [said], not said.any(func(t: String) -> bool: return t.begins_with("Wave") or t == "Clear" or t.begins_with("Tube")) and not ev.has(&"wave") and not ev.has(&"done")); ok("no tube offer", ev.get(&"tube_offer", 0) == 0)
	Sim.waves.request(6.0, 9.0, 1, 75.0, []); go(30.0, "lazy", func() -> bool: return A.on_wave and Sim.rider.H > 6.0 and Sim.waves.left > 20.0); A.fight([["rider", 9, 0.0, "ram"]], 6.0); go(8.0, "none_w", func() -> bool: return A.enemies.size() > 0 and A.enemies[0].state == &"hold"); var kills: int = ev.get(&"kill", 0); var had: bool = A.pull_under(); go(2.0, "none_w"); ok("pull_under: gone in 1.5 s, no kill, fight_left %d" % A.fight_left(), had and A.fight_left() == 0 and ev.get(&"kill", 0) == kills and ev.get(&"pulled_gone", 0) == 1); ok("pull_under without a Rider = false", not A.pull_under())
	var bangs := [-1.0, -1.0, 0]; A.event.connect(func(t: StringName, d: Dictionary) -> void:
		if t == &"hound_bang" and d.big and bangs[1] < 0.0: bangs[1] = Sim.time
		elif t == &"hound_bang" and not d.big and bangs[1] < 0.0: bangs[0] = Sim.time; bangs[2] += 1)
	Sim.waves.request(6.0, 10.5, 1, 75.0, []); go(30.0, "lazy", func() -> bool: return A.on_wave and Sim.rider.H > 6.0 and Sim.waves.left > 50.0); A.fight([["hound", 9, 0.0, ""]], 1.3); ok("fight() with a Hound: fight_left %d" % A.fight_left(), A.fight_left() == 1); go(90.0, "both", func() -> bool: return A.fight_left() == 0); go(0.1); ok("the Hound is beaten after %.0f s, step %s, tube offers %d" % [A.director.fight_time, ev.get(&"hound_hurt", 0), ev.get(&"tube_offer", 0)], A.fight_left() == 0 and ev.get(&"hound_hurt", 0) == 3 and ev.get(&"fight_over", 0) == 3)
	ok("the great blow of the Hound stands alone: %d small ones, then %.2f s of silence" % [bangs[2], bangs[1] - bangs[0]], bangs[2] >= 3 and bangs[1] - bangs[0] >= 0.8)
	# his wave ends while the Hound lives: no attack without a wave, it stays in the picture, the damage stays, and it goes on at once on the next one
	go(130.0, "none_w", func() -> bool: return A.on_wave and Sim.rider.H > 7.0 and Sim.waves.left > 8.0 and Sim.waves.left < 14.0); print("    the wave of the Hound has %.0f s left" % Sim.waves.left); A.fight([["hound", 9, 0.0, ""]], 1.3)
	var w := {"off": 0.0, "seen": 0.0, "bad": 0, "life": -1.0, "same": true, "back": -1.0, "wait": -1.0, "waits": [], "low": 0}
	A.event.connect(func(t: StringName, _d: Dictionary) -> void:
		if t in [&"hound_aims", &"hound_fires", &"hound_shot"] and not A.good_wave(): w.bad += 1
		if t == &"tube_offer" and (Sim.rider.H < 6.0 or not A.on_wave): w.low += 1
		if t == &"hound_aims" and w.back >= 0.0: w.waits.append(snappedf(Sim.time - w.back, 0.1)); w.back = -1.0)
	var t1: float = Sim.time; var step_: Callable = func() -> bool:
		var h = A.enemies[0] if A.enemies.size() and A.enemies[0].kind == &"hound" else null
		if h == null or h.state == &"end": return A.fight_left() == 0
		if not A.good_wave():
			w.off += Sim.dt; w.seen += Sim.dt * float(h.ndc.z > 1.0 and absf(h.ndc.x) < 1.0 and absf(h.ndc.y) < 1.0); w.same = w.same and (w.life < 0.0 or w.life == h.life); w.life = h.life
		elif w.life >= 0.0: w.life = -1.0; w.back = Sim.time
		if w.back >= 0.0 and fmod(Sim.time, 0.5) < Sim.dt: print("      back: %.1f s, %s, %.0f m, view %s, seen %.1f, wait %.1f, H %.1f, left %.0f, mode %s" % [Sim.time - w.back, h.state, h.dist, h.in_view, h.seen, h.wait, Sim.rider.H, Sim.waves.left, Sim.rider.mode])
		return false
	go(170.0, "lazy", step_); print("    Hound with a short wave: %.0f s in all, %.1f s without a wave (%.1f s of it in the picture), waits on the new wave %s, left %d" % [Sim.time - t1, w.off, w.seen, w.waits, A.fight_left()])
	ok("no row and no shell without a good wave (%d), no tube offer under 6 m (%d)" % [w.bad, w.low], w.bad == 0 and w.low == 0 and w.off > 1.0); ok("its damage stays", w.same); ok("it goes on in 3 s on the next wave", w.waits.size() > 0 and w.waits.max() < 3.0); ok("the Hound is beaten over more than one wave", A.fight_left() == 0)
	# Free surf and Heat: only W for 30 s goes over the waves. In the story the same key takes them
	var rides := {}
	for m: StringName in [&"heat", &"free", &"story"]:
		var sum := 0.0
		for sd: int in [7, 11, 23]:
			A.set_mode(m); Sim.native.setup(sd, false, false, "heat" if m == &"heat" else "free"); Sim.native.take_events(); Sim._read_state(); A.restart(); if m == &"story": A.director.done = true
			var t2: float = Sim.time
			while Sim.time - t2 < 30.0: keys = 1; Sim.native.step(1.0 / 60.0, keys, 0.0); Sim._read_state(); Sim._send_events(); A.tick(Sim.dt); sum += Sim.dt * float(not Sim.rider.line.is_empty())
		rides[m] = snappedf(sum / 3.0, 0.1); ok("%s: Sim.assist %d" % [m, Sim.assist], Sim.assist == (1 if m == &"story" else 0))
	ok("only W for 30 s, seconds along a wave: %s" % rides, rides[&"heat"] < 2.0 and rides[&"free"] < 2.0)
	# a fall there is the old fall: 2.8 s, no protection, and the lip offers nothing
	for m: StringName in [&"heat", &"free", &"story"]:
		A.set_mode(m); Sim.native.setup(7, false, false, "heat" if m == &"heat" else "free"); Sim.native.take_events(); Sim._read_state(); A.restart(); if m == &"story": A.director.done = true
		var offers0: int = ev.get(&"tube_offer", 0); Sim.waves.request(6.0, 9.0, 1, 60.0, []); var t3: float = Sim.time; var on := 0.0; var fell := -1.0; var back := -1.0; var safe := 0.0
		while Sim.time - t3 < 60.0 and back < 0.0:
			var rr = Sim.rider; keys = 1 | (8 if rr.line.is_empty() and rr.H > 4.0 else 0); on += Sim.dt * float(not rr.line.is_empty())
			if on > 12.0 and fell < 0.0: Sim.knock(Vector3(3, 4, 6))
			Sim.native.step(1.0 / 60.0, keys, 0.0); Sim._read_state(); Sim._send_events(); A.tick(Sim.dt)
			if fell < 0.0 and Sim.rider.mode == &"wipeout": fell = Sim.time
			elif fell > 0.0 and Sim.rider.mode != &"wipeout": back = Sim.time; safe = Sim.rider.safe
		var n: int = ev.get(&"tube_offer", 0) - offers0; print("    %s: %.0f s on the wave, back after %.2f s, protected %.1f s, tube offers %d" % [m, on, back - fell, safe, n])
		ok("%s: %s" % [m, "helped" if m == &"story" else "the old fall, no offer"], back > 0.0 and ((safe > 0.5 and n > 0) if m == &"story" else (safe < 0.1 and n == 0)))
	A.set_mode(&"story"); ok("back to the groups", A.mode == &"story" and not A.director.fighting); print("TOLD ", "ALL OK" if bad == 0 else "%d WRONG" % bad); get_tree().quit()
func _keys(who: String, dt: float) -> void:
	if who == "none_w": keys = 1; A.hold_fire = false; A.press_dash = false
	else: super(who, dt)
