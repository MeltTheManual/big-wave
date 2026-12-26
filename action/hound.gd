extends "enemy.gd"
## HOUND - the gunboat, half a boss. It goes before him on the open water and shows him its stern. Its steel takes no shot; only the hot engine does, and the engine must open after each row of shells.
## 1 the light looks for him   2 a glowing line on the wave shows where the shells will fall   3 the row runs over the face   4 the engine is open.
## Three steps: one row / two rows / the whole face, where only the tube or a jump saves him. At the end the wave lifts it and it breaks over the crest.
const SHELL := 40.0                    ## m/s as he sees it
const LOW := 0.30                      ## height of the rows on the face
const HIGH := 0.70
var role := &""
var step := 1
var row := 0                           ## what comes: -1 = shells low (go up), 1 = shells high (go down), 2 = everywhere (tube), 0 = nothing
var boat := Vector3(40, 0, 16)         ## middle of the boat in the moving frame. rel = its engine: there the shots go
var _rows: Array = []                  ## rows of this attack
var _fire := -1.0
var _shot := 0
var _was_open := false
var _y := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _roll_w := 0.0
const SIZE := 1.25
var _slot := Vector2(24, 11.5)
var _bv := Vector3.ZERO
var _recoil := 0.0
var _smoke_t := 0.0
var _spray_t := 0.0
var _line: Array = []
var _open_for := 0.0
var _said := {}
var _end := -1.0

func _init(a, n: int, _r := &"") -> void:
	A = a; id = n; kind = &"hound"; life = T.HOUND_LIFE; most = life; parts = A.body(&"hound"); _line = parts.line; boat = A.place(120.0, 46.0, 0.0); _bv = A.place(-34.0, -14.0, 0.0); rel = boat; _yaw = atan2(A.ahead.x, A.ahead.z); _hits0 = A.stats.hurt.size(); A.event.emit(&"hound_comes", {})
func radius() -> float: return 2.3
func weight() -> int: return 2 if attacking() else 0
func worn() -> float: return 1.0 + 1.5 * smoothstep(60.0, 110.0, _age)
func attacking() -> bool: return state == &"warn" or state == &"fire"
func warning() -> float: return clampf(st / _warn(), 0.0, 1.0) if state == &"warn" else (1.0 if state == &"fire" else 0.0)
func open() -> bool: return state == &"open"
func _warn() -> float: return 1.9 if _slow else [1.6, 1.45, 1.35][step - 1]
var _slow := false                     ## the first row of each kind comes slowly, so that he learns it
func _new_row() -> void: _slow = row != 2 and not _said.has(row); _said[row] = true
func tip() -> String:
	if open(): return A.lesson("engine", "Its engine is open:  shoot")
	if not attacking() and state != &"wait": return ""
	if row == 2: return "" if A.tube_comes > 0.0 or A._tube_left > 0.0 or A.hidden_in_wave else (A.lesson("tube", "%s = up to the lip, into the tube" % A.up_key()) if A.offer > 0.0 else A.lesson("jump", "Jump"))
	return "" if row == 0 else (A.lesson("low", "The shells fall low:  %s = up" % A.up_key()) if row < 0 else A.lesson("high", "The shells fall high:  %s = down" % ("D" if A.up_key() == "A" else "A")))

func hurt(d: float, how: StringName) -> void:
	if dead or state == &"end": return
	if how == &"spray": d = 1.5
	elif how == &"surge" or how == &"blast": d = 7.0
	elif not open(): flash = 0.3; return   # steel
	else: d = maxf(d, 0.22)
	life -= d; flash = 1.0
	if life <= 0.0: life = 0.0; _start_end(how)
	elif life < most * (3 - step) / 3.0: step += 1; _wound()

func _wound() -> void:
	A.said_hound(step); A.stop(0.12); A.shots.flash(rel, 9.0, Color(1.0, 0.72, 0.35), 0.45); A.sparks(world(), A.shore * 6.0 + Vector3.UP * 9.0 + A.anchor_v, 1.0); _bv += A.shore * 9.0 + A.ahead * 6.0; _roll_w += 0.35; _calm(1.6)
func _calm(sec: float) -> void: set_state(&"look"); wait = sec; row = 0; _rows.clear()

func update(dt: float) -> void:
	var m: Hound = parts.model; phase += dt; _recoil = maxf(0.0, _recoil - dt * 5.0)
	if Shot.arg("notes") != "" and int(phase) != int(phase - dt): print("HOUND %.0f %s row %d step %d life %.1f boat %s dist %.0f view %s seen %.1f wait %.1f ndc %s offer %.1f h %.2f" % [Sim.time, state, row, step, life, boat.snapped(Vector3.ONE), dist, in_view, seen, wait, ndc.snapped(Vector3.ONE * 0.1), A.offer, float(Sim.rider.line.get("height", 0.0))])
	if state == &"end": _finish(dt); return
	var goal: Vector3 = A.place(_slot.x + 3.0 * sin(phase * 0.5), _slot.y + 2.0 * sin(phase * 0.37), 0.0)
	# without a good wave it only waits: far away, before the camera, from one side to the other. Its damage stays
	var good: bool = A.good_wave(); if good and not _was_good and state == &"look": wait = minf(wait, 0.4); _hurry = 3.0      # the next wave: it comes back fast
	_was_good = good; if not good: goal = _far_place(); if state != &"come": _calm(0.8)
	match state:
		&"come": if boat.distance_to(goal) < 9.0: _calm(0.8); A.event.emit(&"hound_here", {})
		&"look": if wait <= 0.0 and good and Sim.waves.left > 3.5 and in_view and seen > T.SEEN and not A.falling and Sim.rider.safe <= 0.0 and A._no_attack <= 0.0 and Sim.rider.mode != &"air" and _free(): _choose()
		&"wait": # the whole face: it waits until he is under the roof, or until the lip has gone
			if A.offer <= 0.0 and A.tube_comes <= 0.0 and (A.hidden_in_wave or (st > 1.0 and A._tube_left <= 0.0)) or st > 11.0: set_state(&"warn"); A.event.emit(&"hound_aims", {"row": row})
		&"warn": if st >= _warn(): set_state(&"fire"); _fire = 0.0; _shot = 0; A.event.emit(&"hound_fires", {"row": row})
		&"fire": _shoot(dt)
		&"open": if st > _open_for: _calm(0.7); A.event.emit(&"hound_closes", {})
	# the boat
	_hurry = maxf(0.0, _hurry - dt); var old := _bv; var acc_b := ((goal - boat) * (2.4 if _hurry > 0.0 else 0.9) - _bv * (2.6 if _hurry > 0.0 else 1.7)).limit_length(46.0 if _hurry > 0.0 else 24.0); _bv += acc_b * dt; boat += _bv * dt; acc = (_bv - old) / maxf(dt, 0.001); vel = _bv; _float(dt, 1.0)
	# what it looks like: the gun and the light follow, the engine opens
	var on: Vector3 = A.anchor + A.chest_rel; var line_p := _face(6.0, _height(row)) if row != 0 and row != 2 else on
	m.searchlight = move_toward(m.searchlight, 1.0 if state != &"open" else 0.15, dt * 2.0); m.search_at(on + A.right * sin(phase * 1.3) * 5.0 * float(state == &"look") + Vector3.UP * 2.0 * sin(phase * 1.9) * float(state == &"look")); m.aim_at(line_p if attacking() else on); m.warning = warning(); m.recoil = _recoil; m.engine_open = move_toward(m.engine_open, 1.0 if open() else 0.0, dt * 3.5); m.throttle = 0.8; m.steer = clampf(acc.dot(A.shore) * 0.04, -1.0, 1.0); m.light = 1.0; m.broken = 0.11 * (step - 1)
	parts.glow.visible = open() or flash > 0.05; parts.glow.position = Vector3(0, 0.95, -4.9); parts.glow.scale = Vector3.ONE * (3.6 + 0.8 * sin(phase * 9.0) + 2.0 * flash); parts.glow.set_instance_shader_parameter(&"tint", Color(1.0, 0.45, 0.10, 0.9) if flash < 0.4 else Color(1, 0.95, 0.85, 1.6))
	_smoke_t -= dt; if step > 1 and _smoke_t < 0.0: _smoke_t = 0.0; for i in step - 1: var k: Marker3D = m.mark["smoke_%d" % (i + 1)]; A.smoke(k.global_position if k.is_inside_tree() else world(), A.anchor_v * 0.95 + A.shore * 3.0 + Vector3.UP * 2.6, 0.32)   # it goes up and to the open sea, never over him
	_mark(dt)

var _was_good := true
var _hurry := 0.0
func _far_place() -> Vector3:
	var f: Vector3 = -Sim.cam_transform.basis.z; f = Vector3(f.x, 0, f.z).normalized(); var s := Vector3(-f.z, 0, f.x); var p: Vector3 = f * 52.0 + s * 20.0 * sin(phase * 0.45); p.y = 0.0; return p
func _height(r: int) -> float: return LOW if r < 0 else HIGH
## A place on his wave, world. Without a wave: beside him.
func _face(along: float, h: float) -> Vector3: var p: Dictionary = Sim.face_point(along, h) if Sim.native else {}; return p.pos if p.size() else A.anchor + A.chest_rel + A.ahead * along

## They take turns: a Gull shoots only in the first second of an open engine, and no row starts before its ball is gone.
func gull_may() -> bool: return step == 3 and state == &"open" and st < 0.9
func wants_gulls() -> bool: return step == 3 and A.stats.hurt.size() == _hits0
var _hits0 := 0
func _free() -> bool:
	if A.shots.balls_now() > 0: return false
	for e in A.enemies: if e != self and e.attacking(): return false
	return true
func _choose() -> void:
	var h: float = Sim.rider.line.get("height", 0.4); var here := -1 if h < 0.5 else 1   # always where he is: he must move
	if step == 1: _rows = [here]
	elif step == 2: _rows = [here, -here]
	else: _rows = [here, -here, here] if not A.can_tube() else [2] if int(phase) % 2 == 0 or not _said.has("tube") else [here, -here, here]
	row = _rows.pop_front(); if row == 2: _said.tube = true; A.offer_tube(); set_state(&"wait"); return
	_new_row(); set_state(&"warn"); A.event.emit(&"hound_aims", {"row": row, "slow": _slow})

## A row: shells one after the other, from far before him to behind him.
func _shoot(dt: float) -> void:
	_fire -= dt; var many: int = 9 if row != 2 else 14
	if _fire <= 0.0 and _shot < many:
		var q := float(_shot) / (many - 1); var h: float = _height(row) if row != 2 else (LOW if _shot % 2 == 0 else HIGH); var to: Vector3 = _face(lerpf(17.0, -3.0, q), h) + Vector3.UP * 0.7 - A.anchor; var from: Vector3 = _muzzle()
		A.shots.shell(self, from, to, SHELL * lerpf(1.0, 0.8, A.mercy) * (0.75 if _slow else 1.0)); A.shots.flash(from, 4.5, T.HURT, 0.12); _recoil = 1.0; _shot += 1; _fire = 0.19 if _slow else 0.12; A.event.emit(&"hound_shot", {"pos": A.anchor + from})
	elif _shot >= many and _fire < -0.35:
		if _rows.size(): row = _rows.pop_front(); _new_row(); set_state(&"warn"); st = 0.0 if _slow else 0.35; A.event.emit(&"hound_aims", {"row": row}); return
		var tubed := row == 2; row = 0; set_state(&"open"); _open_for = 5.5 if tubed else 3.4; A.event.emit(&"hound_opens", {}); A.burst()
func _muzzle() -> Vector3: var k: Marker3D = parts.model.mark.muzzle; return k.global_position - A.anchor if k.is_inside_tree() else boat + Vector3.UP * 2.0

## Where the shells will fall: a glowing line on the water of the face, brighter and brighter. It grows from the front to him.
func _mark(_dt: float) -> void:
	var on: bool = attacking() and not A.hidden_in_wave; var q := warning(); var n := _line.size() / 2
	for i in _line.size():
		var x: MeshInstance3D = _line[i]; var upper := i >= n; var j := i % n; var here: bool = on and (row == 2 or (upper == (row > 0))); var a := 18.0 - 21.0 * j / n; here = here and q * 1.25 > float(j) / n and (state == &"warn" or float(_shot) / 9.0 < float(j + 1) / n); x.visible = here; if not here: continue
		var h := HIGH if upper else LOW; var p0 := _face(a, h); var p1 := _face(a - 21.0 / n, h); var z := p1 - p0; var l := z.length(); if l < 0.1: x.visible = false; continue
		var nn: Vector3 = Sim.face_point(a, h).get("normal", Vector3.UP); z /= l; var y := (nn - z * nn.dot(z)).normalized(); x.global_transform = Transform3D(Basis(y.cross(z) * (0.9 + 0.35 * q), y, z * l), (p0 + p1) * 0.5 + nn * 0.3); x.set_instance_shader_parameter(&"run", phase * (1.2 + 1.4 * q)); x.set_instance_shader_parameter(&"tint", Color(1.0, 0.34 - 0.18 * q, 0.06, 0.5 + 1.5 * q * q))

## On the water: long and heavy, it follows the sea under bow and stern.
func _float(dt: float, up: float) -> void:
	var want := atan2(A.ahead.x * 1.0 - A.shore.x * 0.32 + _bv.x * 0.03, A.ahead.z * 1.0 - A.shore.z * 0.32 + _bv.z * 0.03); _yaw = lerp_angle(_yaw, want, 1.0 - exp(-dt * 1.8)); var f := Vector3(sin(_yaw), 0, cos(_yaw)); var s := Vector3(f.z, 0, -f.x); var yb: float = A.water(boat + f * 5.0); var ys: float = A.water(boat - f * 5.0); var yl: float = A.water(boat + s * 1.6); var yr: float = A.water(boat - s * 1.6)
	_y = lerpf(_y, (yb + ys) * 0.5 + 0.10 + 0.12 * sin(phase * 2.3), 1.0 - exp(-dt * 6.0)); _pitch = lerpf(_pitch, clampf(atan2(yb - ys, 10.0), -0.6, 0.6) + 0.05 + 0.03 * sin(phase * 3.1), 1.0 - exp(-dt * 4.0)); _roll_w = lerpf(_roll_w, clampf(atan2(yl - yr, 3.2), -0.5, 0.5) + clampf(acc.dot(s) * 0.02, -0.2, 0.2) + 0.03 * sin(phase * 1.7), 1.0 - exp(-dt * 2.5))
	boat.y = _y * up; var b := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, -_pitch) * Basis(Vector3.BACK, _roll_w); parts.root.transform = Transform3D(b, A.anchor + boat).scaled_local(Vector3.ONE * SIZE); rel = boat + b * Vector3(0, 1.0, -4.75) * SIZE
	_spray_t -= dt; if _spray_t < 0.0 and dist < 80.0 and up > 0.9: _spray_t = 0.06; var way: Vector3 = _bv + A.anchor_v; A.wake(A.anchor + boat + b * Vector3(0.95, 0.1, 4.0), b, way, 1.6); A.wake(A.anchor + boat + b * Vector3(-0.95, 0.1, 4.0), b, way, 1.6); A.wake(A.anchor + boat + b * Vector3(0, 0.1, -6.6), b, way, 2.2)

## The end: the drive is dead, the wave catches it, carries it up its face before him, and it breaks over the crest.
var _from := Vector3.ZERO
var _b0 := Basis.IDENTITY
func _start_end(how: StringName) -> void:
	set_state(&"end"); row = 0; _from = boat; _b0 = parts.root.basis.orthonormalized(); for x: MeshInstance3D in _line: x.visible = false
	A.said_hound(4); A.hush = LIFT + BREAK + REST + 0.2; A.stop(0.35, 0.35); A.shots.flash(rel, 14.0, Color(1.0, 0.75, 0.4), 0.7); A.sparks(world(), Vector3.UP * 10.0 + A.anchor_v, 1.0); _said.how = how
const LIFT := 3.1                      ## s: the wave carries it up
const BREAK := 1.7                     ## s: it breaks on the crest and its pieces go down with the lip
const QUIET := 0.9                     ## s: no small explosion so long before the great one: it stands alone
const REST := 2.0                      ## s: only the sea
func _finish(dt: float) -> void:
	var m: Hound = parts.model
	if st > LIFT + BREAK:
		if not _said.has("gone"): _said.gone = true; parts.root.visible = false; m.searchlight = 0.0; A.splash_big(A.anchor + boat, vel * 0.2 + A.anchor_v, 6.0); A.event.emit(&"hound_gone", {"pos": A.anchor + boat})
		if st > LIFT + BREAK + REST: dead = true; gone = true; A.killed_hound(self, _said.how)
		return
	var k := clampf(st / LIFT, 0.0, 1.0); var z := clampf((st - LIFT) / BREAK, 0.0, 1.0); m.engine_open = 1.0; m.searchlight = maxf(0.0, m.searchlight - dt); m.warning = 0.0; m.broken = clampf(0.25 * (1.0 + 0.4 * k) + 0.72 * z, 0.0, 1.0); parts.glow.visible = z <= 0.0
	# up the face to the crest; then it hangs there, breaks, and falls down the face with the lip, before his eyes
	var h := lerpf(0.05, 0.84, smoothstep(0.22, 1.0, k)) if z <= 0.0 else lerpf(0.97, 0.30, z * z); var top: Dictionary = Sim.face_point(31.0, h) if Sim.native else {}; var to: Vector3 = (top.pos - A.anchor) if top.size() else _from + A.shore * 4.0 + Vector3.UP * 2.0 * sin(k * PI * 0.5); var was := boat
	boat = _from.lerp(to + Vector3.UP * (0.6 + 1.6 * smoothstep(0.7, 1.0, k) * (1.0 - z)), smoothstep(0.0, 0.5, k)); vel = (boat - was) / maxf(dt, 0.001); _bv = vel
	var turn := _b0 * Basis(Vector3.UP, 0.9 * smoothstep(0.0, 1.0, k)) * Basis(Vector3.RIGHT, -1.05 * smoothstep(0.25, 0.9, k) - 0.9 * z) * Basis(Vector3.BACK, 0.5 * smoothstep(0.45, 1.0, k) + 1.3 * z); parts.root.transform = Transform3D(turn.orthonormalized(), A.anchor + boat).scaled_local(Vector3.ONE * SIZE); rel = boat + turn * Vector3(0, 1.0, -4.75) * SIZE
	A.smoke(world(), A.anchor_v * 0.9 + A.shore * 3.0 + Vector3.UP * 5.0, 0.7 * (1.0 - 0.6 * z))
	var bang := int(st / 0.5)
	if st < LIFT - QUIET and bang != _shot: _shot = bang; var at: Vector3 = boat + turn * Vector3(A.rng.randf_range(-1.2, 1.2), 1.2, A.rng.randf_range(-5.0, 5.0)); A.shots.flash(at, A.rng.randf_range(4.0, 7.0), Color(1.0, 0.62, 0.25), 0.3); A.sparks(A.anchor + at, Vector3.UP * 8.0 + A.anchor_v, 0.9); A.event.emit(&"hound_bang", {"pos": A.anchor + at, "big": false})
	if z > 0.0 and st - dt < LIFT: _burst()
	if z > 0.0: parts.root.visible = z < 0.07      # behind the light the hull is gone, only pieces are left
	if z > 0.0 and z < 0.55 and int(st * 11.0) != int((st - dt) * 11.0): var at: Vector3 = boat + Vector3(A.rng.randf_range(-5.0, 5.0), A.rng.randf_range(0.0, 2.0), A.rng.randf_range(-2.0, 2.0)); A.sparks(A.anchor + at, Vector3(A.rng.randf_range(-6, 6), 12.0, A.rng.randf_range(-3, 6)) + A.anchor_v, 1.0); A.smoke(A.anchor + at, A.anchor_v * 0.9 + Vector3.UP * 6.0, 1.0)
## It breaks on the crest: the world stands still, a light, and a column of water twice as high as the wave.
func _burst() -> void:
	A.stop(0.12, 0.05); var p: Vector3 = A.anchor + boat; var f = A._get_fx(); if f and f.has_method(&"wreck"): f.wreck(&"hound", parts.root.global_transform, vel * 0.4 + A.anchor_v); f.column(p, A.anchor_v, 16.0)
	A.event.emit(&"kill", {"kind": &"hound", "how": &"wave", "pos": p, "style": true}); A.shots.flash(boat, 30.0, Color(1.0, 0.80, 0.50), 0.55); A.shots.flash(boat + Vector3.UP * 2.0, 17.0, Color(1.0, 0.55, 0.20), 0.9); A.column(p, A.anchor_v); A.splash_big(p, Vector3.UP * 9.0 + A.anchor_v, 14.0); A.sparks(p, Vector3.UP * 14.0 + A.anchor_v, 1.0); A.event.emit(&"hound_bang", {"pos": p, "big": true})
	for e in A.enemies: if e != self and not e.dead: e.hurt(99.0, &"surge")      # the last Gulls go with it
func remove() -> void:
	for x: MeshInstance3D in _line: x.visible = false
	parts.model.searchlight = 0.0; parts.model.engine_open = 0.0; super.remove()
