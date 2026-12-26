extends Node
## PLAYERS - automatic players for the numbers, without a picture: --who=shoot,lazy,both,surf,none  --seeds=7,11  --limit=200. Prints one line for each ride and a table.
##   shoot  only shoots: rides low, leaves each tube, holds the fire      lazy  holds W and the fire, nothing else     both  surfs well and shoots with sense
##   surf   surfs well, never shoots                                      none  no key at all on flat water
##   zigzag A and D in turn each 0.4 s, holds the fire                     easy  a careful beginner: answers after 0.6 s, forgets half, often too early or too late
const T := preload("tune.gd")
var A
var live := ""                         # this player plays the joined game with real key events: --player=both
var _down := {}
var keys := 0
var _r := RandomNumberGenerator.new()
var _t := 0.0                          # clock of the present step of the plan
var _plan := 0
var _jump := 0.0
var _face := -1.0
var _tubes := 0
var _late := 0.0
var _open := 0.0                       # how long the target has shown its eye: he needs a quarter of a second

var _cam0 := Transform3D.IDENTITY
var _mv := 0.0
var _an := 0.0
var _fall_t := -9.0
func _process(d: float) -> void:
	if live == "" or Sim.paused: return
	_think(live, d); for k: Array in [[1, KEY_W], [4, KEY_A], [8, KEY_D], [16, KEY_SPACE]]:
		var on := (keys & int(k[0])) != 0; if on == _down.get(k[1], false): continue
		_down[k[1]] = on; var e := InputEventKey.new(); e.keycode = k[1]; e.physical_keycode = k[1]; e.pressed = on; Input.parse_input_event(e)

func _ready() -> void:
	if live != "": process_priority = 4; _jump = 9.0; _r.seed = 3; return
	for f: String in ["action", "director", "shots", "enemy", "gull", "jet", "hound", "shapes", "marks"]:
		var g := load("res://action/%s.gd" % f) as GDScript; if g == null or not g.can_instantiate(): printerr("does not load: ", f); get_tree().quit(); return
	Sim.set_process(false); Sim._alone = true; Engine.max_fps = 0; var table: Array = []
	for who in Shot.arg("who", "both,easy,zigzag,lazy,shoot,surf,none").split(","):
		var sum: Array = []
		for s in Shot.arg("seeds", "7,11").split(","):
			sum.append(_ride(who, int(s), float(Shot.arg("limit", "200"))))
			if sum[-1].is_empty(): return
		table.append([who, sum])
	print("\nplayer  clear_s  fight_s  hits(seen<1s)  falls  low  dry_longest  tube_s  style  backs(perfect) early  blast  surge  shots  g1 g2 g3  rank lost")
	for row in table:
		var a: Array = row[1]; var m := func(k: String) -> float: return a.reduce(func(v: float, x: Dictionary) -> float: return v + float(x[k]), 0.0) / a.size()
		var g := func(q: int) -> float: return a.reduce(func(v: float, x: Dictionary) -> float: return v + x.g[q], 0.0) / a.size()
		print("%-6s %7.0f %8.0f %6.1f (%d) %8.1f %4.1f %8.1f %8.0f %6.1f %6.1f (%.1f) %5.1f %5.1f %5.1f %6.0f %4.1f %.1f %.1f   %s %.0f" % [row[0], m.call("clear"), m.call("fight"), m.call("hits"), int(m.call("blind") * a.size()), m.call("falls"), m.call("low"), m.call("empty_long"), m.call("tube"), m.call("style"), m.call("backs"), m.call("perfect"), m.call("early"), m.call("blast"), m.call("surge"), m.call("shots"), g.call(0), g.call(1), g.call(2), "".join(a.map(func(x: Dictionary) -> String: return x.rank)), m.call("lost")])
	get_tree().quit()

func _ride(who: String, sd: int, limit: float) -> Dictionary:
	Sim.native.setup(sd, false, false, "free"); Sim.native.take_events(); Sim._read_state(); if A: A.free()
	A = (load("res://action/action.tscn") as PackedScene).instantiate(); A.auto = true; add_child(A); A.set_process(false)
	if A.shots == null or not A.shots.has_method(&"build") or A.marks == null: printerr("action did not load"); get_tree().quit(); return {}
	A.rng.seed = sd * 7 + 1; _r.seed = sd * 31 + 5; keys = 0; _t = 0.0; _plan = 0; _jump = 4.0; _face = -1.0; _answer.clear(); _press = 0.0; _tubes = 0
	var curve: Array = []; var waves := 0; var was := false; var tubed := {}; var next := 0.0; var t0: float = Sim.time; var cost := 0; var steps := 0; var dt := 1.0 / 60.0
	while Sim.time - t0 < limit and not A.director.done:
		_think(who, dt); Sim.native.step(dt, keys, 0.0); Sim._read_state(); Sim._send_events(); var u := Time.get_ticks_usec(); A.tick(Sim.dt); cost += Time.get_ticks_usec() - u; steps += 1
		if A.on_wave and not was: waves += 1
		if Shot.arg("trace") != "" and steps % 180 == 0: print("   %.0f %s pos %s fwd %s v %.1f H %.1f y01 %.2f ahead %.0f nz %.2f line %d keys %d left %.1f" % [Sim.time, Sim.rider.mode, Sim.rider.pos.snapped(Vector3.ONE), Sim.rider.basis.z.snapped(Vector3.ONE * 0.1), Sim.rider.speed, Sim.rider.H, Sim.rider.y01, Sim.rider.ahead, Sim.rider.water_normal.z, int(not Sim.rider.line.is_empty()), keys, Sim.waves.left])
		was = A.on_wave; if A.hidden_in_wave: tubed[waves] = true
		if Sim.time - t0 >= next: next += 8.0; curve.append(int(A.tide))
	var s: Dictionary = A.stats; var blind := 0; var by := {}
	for h in s.hurt: blind += int(h.seen < 1.0); by[h.by] = int(by.get(h.by, 0)) + 1
	print("      starts of the groups: %s   hits in each group: %s" % [A.starts, [1, 2, 3].map(func(q: int) -> int: return s.hurt.filter(func(h: Dictionary) -> bool: return h.wave == q).size())])
	print("%-5s seed %d: %s %.0f s, group %d, fight %.0f s, TIDE %s, hits %s, kills %s, waves %d (tube on %d), step %.0f us" % [who, sd, "CLEAR" if A.director.done else "open", A.director.clear_time, mini(A.director.n + 1, 3), A.director.fight_time, curve, by, s.kills, waves, tubed.size(), float(cost) / steps])
	return {"clear": A.director.clear_time, "fight": A.director.fight_time, "hits": s.hurt.size(), "blind": blind, "falls": s.falls, "low": s.low_lights, "empty": s.empty, "empty_long": s.empty_long, "tube": s.tube, "style": s.style, "g": [1, 2, 3].map(func(q: int) -> int: return s.hurt.filter(func(h: Dictionary) -> bool: return h.wave == q).size()), "perfect": s.perfect, "early": s.early, "blast": s.blast, "surge": s.surge, "rank": A.rank().rank if A.director.done else "-", "lost": A.rank().lost, "backs": s.backs, "shots": s.shots, "landed": s.hits, "closed": s.closed}

## A person. each: [seconds until he answers, how often he sees it, how exact his turn is (s), shoots]
const SKILL := {"both": [0.28, 0.9, 0.10, true], "surf": [0.28, 0.9, 0.10, false], "easy": [0.6, 0.5, 0.22, true]}
var _answer := {}                      # ball or Rider: [does he see it, when he acts]
var _press := 0.0                      # key held for the answer
var _press_key := 0
func _think(who: String, dt: float) -> void:
	_keys(who, dt); A.turn_key = float(int((keys & 8) != 0) - int((keys & 4) != 0))
func _keys(who: String, dt: float) -> void:
	var r = Sim.rider; keys = 0; A.hold_fire = false; A.press_dash = false
	if who == "none": return
	keys = 1; var line: bool = not r.line.is_empty(); _t -= dt; _jump -= dt; _late -= dt; _press -= dt; if A.falling: return
	_open = _open + dt if A.target != null and A.target.open() else 0.0
	if not line and r.mode != &"air":
		if who != "lazy" and r.H > 6.0 and r.y01 > 0.2 and r.water_normal.z > 0.1: keys |= 8
		A.hold_fire = who == "shoot" or who == "lazy" or who == "zigzag"; return
	var up := 4 if A._side > 0.0 else 8; var down := 12 - up   # to the wave, to the open side
	if who == "lazy": A.hold_fire = true; return
	if who == "fall20" and Sim.time > 20.0 and _jump > -900.0 and not r.line.is_empty(): _jump = -999.0; print("KNOCK at %.2f: %s" % [Sim.time, Sim.knock(Vector3(3, 4, 6))])      # a sure fall on a wave after 20 s
	if who == "fall20": keys |= up if not r.line.is_empty() and float(r.line.get("height", 1.0)) < 0.4 else (4 if r.line.is_empty() and r.H > 4.0 else 0); return
	if who == "tubefall":      # he holds the key to the wave in the tube until he falls; the numbers of the camera go to the log
		keys |= up if r.mode == &"tube" or (not r.line.is_empty() and float(r.line.get("height", 1.0)) < 0.4) else (4 if r.line.is_empty() and r.H > 4.0 else 0)
		var c: Transform3D = Sim.cam_transform; var q := c.basis.get_rotation_quaternion(); var mv := c.origin.distance_to(_cam0.origin); var an := rad_to_deg(q.angle_to(_cam0.basis.get_rotation_quaternion()))
		if r.mode == &"tube" or r.mode == &"wipeout" or Sim.time < _fall_t + 3.0:
			if r.mode == &"wipeout": _fall_t = Sim.time
			_mv = maxf(_mv, mv); _an = maxf(_an, an)
			if int(Sim.time * 10.0) != int((Sim.time - dt) * 10.0): print("CAM %.2f %s danger %.2f  step %.2f m  turn %.1f deg  roll %.0f  pitch %.0f  cam over water %.1f  man in picture %s  cut %s" % [Sim.time, r.mode, r.tube.get("danger", 0.0), _mv, _an, rad_to_deg(c.basis.get_euler().z), rad_to_deg(c.basis.get_euler().x), c.origin.y - A.water(c.origin - A.anchor), str(A.project(r.pos).snapped(Vector3.ONE * 0.1)), Sim.cam_cut]); _mv = 0.0; _an = 0.0
		_cam0 = c; return
	if who == "deep": keys |= up if r.mode == &"tube" or fmod(Sim.time, 4.0) < 1.3 else (down if fmod(Sim.time, 4.0) > 2.0 and fmod(Sim.time, 4.0) < 3.2 else 0); return      # first up, then down (the lesson of the story), and the mistake of a new player: up is held in the tube
	if who == "shoot": A.hold_fire = true; keys |= down; return
	if who == "zigzag": A.hold_fire = true; keys |= 4 if fmod(Sim.time, 0.8) < 0.4 else 8; return
	var S: Array = SKILL[who]; var react: float = S[0]; A.hold_fire = S[3] and (_open > react or A.tide >= T.STRONG) and A.tide > 24.0
	if r.mode == &"air":   # one trick
		if r.air.get("time", 0.0) > 0.12 and r.air.get("land_in", 0.0) > 1.0 and r.trick.is_empty() and _late <= 0.0 and who != "easy": keys |= 16; _late = 0.5
		return
	# the Hound: out of the row, into the tube, or jump
	for e in A.enemies:
		if e.kind != &"hound" or (not e.attacking() and e.state != &"wait") or e.row == 0: continue
		if e.row == 2 and not (A.offer > 0.0 or A.tube_comes > 0.0 or A.hidden_in_wave):
			if e.state == &"fire" and e.st > 0.05 and e.st < 0.45: keys |= 16
			return
		if e.st > react and e.row != 2:
			var hh: float = r.line.get("height", 0.4); if e.row < 0 and hh < 0.70: keys |= up
			elif e.row > 0 and hh > 0.30: keys |= down
			return
	# a Rider sounds its horn
	for e in A.enemies:
		if e.kind != &"rider" or not e.horn(): _answer.erase(e); continue
		if not _answer.has(e): _answer[e] = [_r.randf() < S[1], Sim.time + react * (0.8 + 0.5 * _r.randf())]
		if _answer[e][0] and Sim.time > _answer[e][1]:
			_answer[e][0] = false
			if A.tide >= T.DASH_COST: A.press_dash = true
			else: _jump = 0.0; _plan = 9
	# a ball: he waits with calm hands and turns in the right moment
	var soon: float = A.shots.arrives()
	for b in A.shots.balls:
		if not b.on: _answer.erase(b); continue
		if not _answer.has(b): _answer[b] = [_r.randf() < S[1], maxf(0.05, 0.28 + S[2] * _r.randfn()), Sim.time + react]
	if _press > 0.0: keys |= _press_key; return
	if soon < 1.4:
		for b in A.shots.balls: if b.on and _answer[b][0] and Sim.time > _answer[b][2] and A.shots._time(b) < _answer[b][1]: _answer[b][0] = false; _press = 0.28; _press_key = down if float(r.line.get("height", 0.4)) > 0.5 else up; keys |= _press_key
		if _answer.values().any(func(q: Array) -> bool: return q[0]): return
	# the tube: deeper, and deep again just before the wave opens
	if r.mode == &"tube":
		if A.target and _open > react:
			A.hold_fire = S[3]; if A.enemies.any(func(e) -> bool: return e.kind == &"gull" and e.attacking()) and not A.deep and S[1] > 0.8: keys |= up; return   # it aims into the tube: deeper
		if who != "easy" and (A.spit_in < 2.2 or (A.spit_in < 4.6 and A.spit_in > 3.6)) and A.tube_danger < 0.6: keys |= up
		return
	var heavy := false
	for e in A.enemies: heavy = heavy or e.heavy or e.kind == &"hound"
	var h: float = r.line.get("height", 0.4)
	if A.offer > 0.0 and A.offer < T.OFFER - react and (heavy or A.lights < T.LIGHTS or A.tide < 70.0 or who == "surf"): keys |= up if h < 0.66 else 0; return
	if _plan == 9 and _jump <= 0.0:
		keys |= 16; if _jump < -0.35: _plan = 0; _jump = 8.0
	elif _jump < 0.0 and A.tube_comes <= 0.0 and A.offer <= 0.0 and who != "easy":
		keys |= 16 | up; if _jump < -0.35: _jump = 9.0 + 4.0 * _r.randf()
	elif _t < 0.0: _t = 1.5 + _r.randf(); _plan = (_plan + 1) % 3
	elif _plan == 1 and _t > 0.7 and h < 0.64: keys |= up          # high is rich
	elif _plan == 2 and _t > 1.6 and who == "easy": keys |= down
