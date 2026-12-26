extends RefCounted
## RESULT - how well he did in a chapter: for ui.chapter_result(). A rank, ONE reason, and one wish for the next time.
var chapter := 0
var seconds := 0.0
var falls := 0
var tube := 0.0
var _air := 0.0                        ## his longest jump in s
var lights := -1                       ## Blackout: search lights that he passed unseen, 0..lights_of
var lights_of := 5
var touched := 0                       ## teeth of steel that he touched in the ship
var _hits := 0; var _share := 1.0; var _kills := 0; var _backs := 0
var _h0 := 0; var _b0 := 0; var _k0 := 0; var _s0 := 0      ## the numbers of action at the start: it clears them only at some starts
func start(n: int, action: Node) -> void:
	_h0 = 0; _b0 = 0; _k0 = 0; _s0 = 0
	if action: var s: Dictionary = action.stats; _h0 = s.hurt.size(); _b0 = s.backs; _s0 = s.style; _k0 = _sum(s)
	chapter = n; seconds = 0.0; falls = 0; tube = 0.0; _air = 0.0; lights = -1; touched = 0
func update(dt: float) -> void:
	seconds += dt
	if Sim.rider.mode == &"tube": tube = maxf(tube, Sim.rider.mode_time)
	elif Sim.rider.mode == &"air": _air = maxf(_air, Sim.rider.mode_time)
## Call it before the next Sim.start: then action clears its numbers
func read(action: Node) -> void:
	_hits = 0; _kills = 0; _share = 1.0; _backs = 0
	if action == null: return
	var s: Dictionary = action.stats; if s.hurt.size() < _h0 or _sum(s) < _k0: _h0 = 0; _b0 = 0; _k0 = 0; _s0 = 0      # cleared since then
	_hits = s.hurt.size() - _h0; _backs = s.backs - _b0; _kills = _sum(s) - _k0
	if _kills > 0: _share = float(s.style - _s0) / _kills
func _sum(s: Dictionary) -> int:
	var n := 0
	for k: String in s.kills: n += int(s.kills[k])
	return n
func _many(n: int, one: String, more: String) -> String: return "%d %s" % [n, one if n == 1 else more]
func data() -> Dictionary:
	var why := {_many(_hits, "hit taken", "hits taken"): 6.0 * _hits, _many(falls, "fall", "falls"): 15.0 * falls}
	if chapter == 2 and _kills > 2: why["shots did it all, not the wave"] = 30.0 * maxf(0.0, 0.5 - _share)
	if lights >= 0 and lights < lights_of: why["seen by one light" if lights_of - lights == 1 else "seen by %d lights" % (lights_of - lights)] = 7.0 * (lights_of - lights)
	if touched > 0: why["touched the steel"] = 5.0 * touched
	var lost := 0.0; var most := 0.0; var line: String = ["", "not a single hit", "no hit, and in style", "never seen, never down" if lights >= 0 else "never down"][chapter]
	for w: String in why: lost += why[w]; if why[w] > most: most = why[w]; line = w
	return {"chapter": chapter, "name": ["", "First light", "Red tide", "Blackout"][chapter], "seconds": seconds, "hits": _hits, "falls": falls, "tube": tube, "lights": lights, "lights_of": lights_of, "rank": "S" if lost < 6.0 else ("A" if lost <= 20.0 else ("B" if lost <= 38.0 else "C")), "reason": line, "goal": _goal()}
## The first thing on the list that he has not done yet
func _goal() -> String:
	var list: Array = [[falls == 0, "Not one fall"], [_hits == 0, "Not one hit"]]
	match chapter:
		1: list += [[_backs > 0, "Throw a ball back"], [tube >= 6.0, "Six seconds in the tube"]]
		2: list = [list[0], [_hits == 0, "Beat the Hound without a hit"], [_kills < 3 or _share >= 0.5, "Let the wave do the work"], [tube >= 9.0, "Nine seconds in the tube"]]
		3: list = [[lights < 0 or lights >= lights_of, "Pass all five lights unseen"], [touched == 0, "Through the ship without a touch"], [falls == 0, "The last ride without a fall"], [tube >= 6.0, "Six seconds in the last tube"]]
	list += [[_air >= 2.0, "Two seconds in the air"], [_kills == 0 or _share >= 1.0, "Do it all with the spray"]]
	for g: Array in list: if not g[0]: return g[1]
	return "Nothing. Now teach a friend"
