extends RefCounted
## DIRECTOR - who comes when, and who may attack. It keeps the fight fair: at most two attacks at once, a pause between them, calm after each group.
const T := preload("tune.gd")
const Gull := preload("gull.gd")
const Jet := preload("jet.gd")
const Boat := preload("hound.gd")
## Each group: seconds between two attacks, `pair` = two attack nearly together, from different heights, and its machines: [kind, how many may be alive when it comes, seconds after the last one came, role]
## One question for each group: 1 = the spray (one Gull after the other). 2 = the lip (a heavy Rider that only the wave can break, Gulls that wait at the end of the tube). 3 = above and below (a Rider on the wall, balls from below), then all together.
const GROUPS := [
	{"name": "Gulls", "gap": 1.5, "pair": false, "list": [["gull", 0, 0.0, "low"], ["gull", 0, 0.3, ""], ["gull", 0, 0.3, "high"], ["gull", 0, 0.3, ""]]},
	{"name": "The heavy one", "gap": 1.5, "pair": false, "list": [["rider", 9, 0.0, "heavy"], ["gull", 9, 1.5, "guard"], ["gull", 1, 0.5, "guard"], ["gull", 1, 1.0, "guard"]]},
	{"name": "Above and below", "tough": 1.35, "gap": 1.0, "pair": true, "list": [["rider", 9, 0.0, "block"], ["gull", 9, 0.6, "low"], ["gull", 9, 0.4, "low"], ["gull", 1, 2.5, "guard"], ["gull", 9, 0.3, "high"], ["rider", 9, 0.6, "ram"], ["gull", 3, 0.5, "low"]]},
]
## --action=hound: only the chase
const CHASE := [{"name": "The Hound", "gap": 1.5, "pair": false, "list": [["hound", 9, 0.0, ""], ["gull", 9, 0.4, "low"], ["gull", 9, 0.5, "high"]]}]
var groups: Array = CHASE if Shot.arg("action") == "hound" else GROUPS
var A
var n := 0                             ## group that fights or comes next
var fighting := false
var done := false
var calm := 6.0
var i := 0
var _since := 0.0
var _gap := 0.0
var clear_time := 0.0
var fight_time := 0.0                  ## seconds on the wave with machines
var _ids := 0

var _ask := 0.0
var _pair := 0.0
var _hits0 := 0
var _way := 1                          ## side on which the next wave stays open. Never 0: then the wave may break on him. It changes after each ride
var _rode := false
## The sea works for the fight: low swell, and one good wave each time he needs one. No tube by itself: he orders it (action.gd, _tube).
func _sea(dt: float) -> void:
	_ask -= dt; _quiet -= dt; if _quiet < 0.0: _quiet = 20.0; Sim.waves.calm(40.0)
	if A.on_wave and not _rode: _way = -int(signf(Sim.rider.line.get("side", float(_way))))
	_rode = A.on_wave
	if _ask > 0.0 or A.falling: return
	var high: float = [8.0, 9.0, 10.5][mini(n, 2)]; var t: float = Sim.waves.next_in()
	if A.on_wave and Sim.rider.H > 4.0:   # there is always one more good wave behind this one: if he loses his, the next one is only some seconds away
		_ask = 2.0; if t < 0.0 or t > 12.0: Sim.waves.request(8.0, high, _way, T.RIDE, [])
		return
	if Sim.rider.basis.z.z > 0.3: return   # while he rides to the shore no wave can reach him: orders would only fill the sea with broken waves
	_ask = 2.0; if t < 0.0 or t > 7.0: Sim.waves.request(6.0, high, _way, T.RIDE, [])
var _quiet := 0.0

## A fight from outside (mode "told"): one group, no waves of my own, no words.
var told := {}
func tell_fight(list: Array, gap: float) -> void:
	told = {"gap": gap, "pair": gap < 1.25, "list": list.filter(func(x: Array) -> bool: return x[0] == "gull" or x[0] == "rider" or x[0] == "hound")}
	if told.list.size() < list.size(): push_warning("action: unknown kind in fight(), skipped")
	fighting = not told.list.is_empty(); done = false; i = 0; _since = 99.0; _gap = 0.0; _pair = 0.0
func stop_fight() -> void: told = {}; fighting = false; done = false
func _group() -> Dictionary: return groups[n] if told.is_empty() else told

func start() -> void: told = {}; _ask = 0.0; _quiet = 0.0; _begin()
func _begin() -> void: n = 0; fighting = false; done = false; calm = 4.0; i = 0; clear_time = 0.0; fight_time = 0.0; _gap = 0.0

func update(dt: float) -> void:
	if A.mode != &"told": _groups(dt)
	elif fighting and A.on_wave: _fight(dt)
func _groups(dt: float) -> void:
	_sea(dt)
	if done: return
	clear_time += dt; if not A.on_wave: calm = maxf(calm - dt, 0.0); return
	if not fighting:
		calm -= dt; if calm < 4.5 and Sim.waves.left > T.ROOM and Sim.waves.left < 9.0: calm = minf(calm, 0.0)   # the ride ends soon: begin now, or he waits for the next wave too
		if calm > 0.0 or A.wave_time < 1.2 or Sim.rider.H < T.REAL or Sim.waves.left < T.ROOM: return   # never on low swell: no wall, no tube, no fun
		fighting = true; i = 0; _since = 99.0; _hits0 = A.stats.hurt.size(); A.said(&"wave", null)
	_fight(dt)
func _fight(dt: float) -> void:
	fight_time += dt; _since += dt; _gap -= dt; var g: Dictionary = _group(); var list: Array = A.enemies
	var boss = null
	for e in list: if e.kind == &"hound": boss = e
	if boss and told.is_empty() and A.on_wave: Sim.waves.keep(15.0)      # only my own start (--action=hound): in the chapter the story does it
	while i < g.list.size() and i > 0 and g.list[i][0] == "gull" and g.list[0][0] == "hound":   # Gulls help the Hound only at the end, and only against a player without a hit
		if boss and boss.state != &"end" and (boss.step < 3 or boss.wants_gulls()): break
		i += 1
	if boss and boss.step < 3: _since = 0.0
	if boss and boss.step < 3 and i > 0: pass
	elif i < g.list.size() and list.size() <= int(g.list[i][1]) and _since >= float(g.list[i][2]) and not A.falling:
		_ids += 1; _since = 0.0; var role := StringName(g.list[i][3]); list.append(Gull.new(A, _ids, role) if g.list[i][0] == "gull" else (Boat.new(A, _ids, role) if g.list[i][0] == "hound" else Jet.new(A, _ids, role))); list[-1].life *= float(g.get("tough", 1.0)); list[-1].most = list[-1].life; i += 1
	elif i >= g.list.size() and list.is_empty():
		if not told.is_empty(): stop_fight(); A.told_end(); return
		fighting = false; calm = T.CALMS[mini(n, T.CALMS.size() - 1)]; n += 1; done = n >= groups.size(); A.said(&"done" if done else &"clear", null); return
	if _gap > 0.0 or A.falling or Sim.rider.safe > 0.0 or A.wave_time < 1.5: return
	var busy := 0; var best = null; var now = null
	for e in list:
		busy += e.weight(); if e.attacking(): now = e
	for e in list:   # after one attack comes a different one: other kind or other height
		if not e.can_attack() or (boss and not boss.gull_may()) or (_pair > 0.0 and now and e.kind == now.kind and absf(e.rel.y - now.rel.y) < 3.0): continue
		if best == null or e.wait < best.wait or (A.tube_comes > 1.5 and e.kind == &"rider" and not e.heavy): best = e
	_pair -= dt; var press := 1.0 if n == groups.size() - 1 and told.is_empty() and groups == GROUPS and A.stats.hurt.size() == _hits0 else 0.0   # who has no hit yet gets a little more to do
	if best and busy < (T.MAX_ATTACKS if A.mercy < 0.5 else 1) and A.shots.balls_now() < T.MAX_BALLS:
		best.attack(); var second := _pair > 0.0; _pair = 0.0
		if g.pair and A.mercy < 0.5 and not second and list.size() > 1: _pair = 1.0; _gap = 0.25 if press == 0.0 else 0.12   # the second one comes a quarter of a second later
		else: _gap = float(g.gap) * (1.0 + 2.2 * A.mercy) * (1.0 - 0.3 * press)
func left() -> int: return A.enemies.size() + (_group().list.size() - i if fighting else 0)
