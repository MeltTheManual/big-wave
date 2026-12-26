extends "enemy.gd"
## RIDER - a jet ski with a guard. role "ram": it comes beside him, shows itself, sounds its horn and rams across his way up the face. role "block": it sits high on the wall before him and closes the way up, then it rams down from there.
## role "heavy": armour plates, no shot and no dash breaks it. It keeps close beside him, so he can lead it under the lip.
## When the lip falls on it, the wave eats it. A dash breaks it only from the horn on (state warn or ram); before that it is only pushed away.
const SIZE := 1.15
var role := &"ram"
var slot := Vector2(30, 16)
var _y := 0.0
var _vy := 0.0
var _yaw := 0.0
var _lean := 0.0
var _nose := 0.0
var _pitch := 0.0                      ## the slope of the water under it, along
var _tilt := 0.0                       ## the slope of the water under it, across
var _hit := false
var _spray := 0.0
var _shove := 0.0
var _broke := 0.0

func _init(a, n: int, r := &"ram") -> void:
	A = a; id = n; role = r; heavy = r == &"heavy"; kind = &"rider"; life = T.JET_LIFE; most = life; phase = A.rng.randf() * TAU; wait = 0.8; parts = A.body(&"rider"); rel = A.place(70.0, 34.0, 0.0); vel = -rel.normalized() * 24.0; _y = A.water(rel); _yaw = atan2(A.ahead.x, A.ahead.z)

func radius() -> float: return 1.5
func warning() -> float: return clampf(st / T.JET_WARN, 0.0, 1.0) if state == &"warn" else (1.0 if state == &"ram" else (0.25 if state == &"show" else 0.0))
## He dashes while the horn sounds: it rams at once, and fast, so they meet inside of his dash.
var _fast := 1.0
## The plates of a heavy one crack slowly: who never finds the lip is not stuck for ever.
func plates() -> float: return lerpf(T.HEAVY, 0.6, smoothstep(28.0, 55.0, _age))
func answer() -> void:
	if state == &"warn": _start_ram()
	if state == &"ram" and not _hit: _fast = 1.75; vel = vel.normalized() * T.JET_SPEED * 1.3
func answered() -> bool: return _fast > 1.0 and state == &"ram" and not _hit
func attacking() -> bool: return state == &"show" or state == &"warn" or state == &"ram"
func open() -> bool: return attacking() or state == &"over"
func horn() -> bool: return state == &"warn" or (state == &"ram" and not _hit)   # after it has hit him the moment is over
func can_attack() -> bool: return not (heavy and (A.tube_comes > 0.0 or A.offer > 0.0)) and A._no_attack <= 0.0 and state == &"hold" and wait <= 0.0 and seen > T.SEEN and dist < 24.0 and not A.hidden_in_wave
func attack() -> void: set_state(&"show")

## Its place on the wall, or beside him on the flat water when there is no good wall.
func _goal() -> Vector3:
	if heavy and (A.tube_comes > 0.0 or A.hidden_in_wave or A.offer > 0.0): # it follows him up to the lip
		var h: Dictionary = Sim.face_point(4.5, 0.34) if Sim.native else {}
		if h.size(): return Vector3(h.pos.x - A.anchor.x, 0.0, h.pos.z - A.anchor.z)
	if role == &"block" and state != &"over" and not A.hidden_in_wave:
		var p: Dictionary = Sim.face_point(T.BLOCK_AHEAD, T.BLOCK_HIGH) if Sim.native else {}
		if p.size() and p.b < 0.62: return Vector3(p.pos.x - A.anchor.x, 0.0, p.pos.z - A.anchor.z)
	return A.place(slot.x, slot.y, 0.0)

## Something below takes it: it loses its way, the guard looks down, the bow goes up, and it is gone.
var _under := 0.0
func pull() -> void: set_state(&"pulled"); _shove = 0.0
func _pulled(dt: float) -> void:
	vel -= vel * minf(1.0, 3.2 * dt); vel -= Vector3(A.anchor_v.x, 0, A.anchor_v.z) * 0.25 * dt; rel += vel * dt; acc = Vector3.ZERO; _ride(dt); var k := smoothstep(0.55, 1.5, st); _under = k * k * 3.4 + 0.10 * sin(st * 31.0) * smoothstep(0.3, 0.6, st)
	var r: Node3D = parts.root; r.position.y -= _under; r.basis = r.basis * Basis(Vector3.RIGHT, -0.75 * k); parts.man.rotation = Vector3(0.75 * smoothstep(0.15, 0.55, st), 0, 0.25 * sin(st * 9.0) * k); parts.glow.visible = false; parts.model.light = 0.7 * (1.0 - k) * float(sin(st * 60.0) > -0.3)
	if st > 0.5 and st - dt <= 0.5: A.splash(world(), 0.9)
	if st > 1.5: A.splash_big(world() + Vector3.UP * 0.3, Vector3.DOWN * 4.0, 2.2); dead = true; gone = true; A.event.emit(&"pulled_gone", {"pos": world()})

func update(dt: float) -> void:
	if state == &"pulled": _pulled(dt); return
	phase += dt; _shove -= dt; var goal := Vector3.ZERO; var w := 1.5; var force := 30.0; var drive := true
	if not A.on_wave:
		if state != &"circle": set_state(&"circle")
		var a := -phase * 0.28 + id * 2.3; goal = Vector3(cos(a) * 36.0, 0, sin(a) * 36.0); w = 0.8
	else:
		match state:
			&"circle", &"come": slot = Vector2(10, 11); w = 1.6; var g := _goal(); if st > 0.5 and Vector2(rel.x - g.x, rel.z - g.z).length() < 5.0: set_state(&"hold"); wait = maxf(wait, 2.5 if role == &"block" else 0.0)
			&"hold": slot = Vector2(10.0 + 2.5 * sin(phase * 0.7), 10.5 + 1.5 * sin(phase * 1.1)); w = 2.0 if role == &"block" else 1.5
			&"show": slot = Vector2(8, 9.5); w = 2.0; if A.hidden_in_wave or (heavy and (A.tube_comes > 0.0 or A.offer > 0.0)): set_state(&"hold"); wait = 0.5   # one question at a time: the lip is offered now
			&"warn": slot = Vector2(7, 12); w = 2.2
			&"ram", &"over": drive = false
		if state == &"ram" and hidden > 0.15: set_state(&"over")   # he cannot see it any more: it gives up
		if state == &"show" and st > T.JET_SHOW: set_state(&"warn" if in_view and seen > T.SEEN else &"hold")
		if state == &"warn" and hidden > 0.15: set_state(&"hold"); wait = 0.6
		if state == &"warn" and st > T.JET_WARN: _start_ram()
		goal = _goal()
	if _shove > 0.0: drive = false; vel -= vel * 1.2 * dt; rel += vel * dt; acc = Vector3.ZERO
	elif drive: goal.y = rel.y; seek(goal, w, dt, force); _block()
	else: _ram(dt)
	_ride(dt)

## He tries to go up past the one that closes the way: no light lost, but it presses him down.
func _block() -> void:
	if role != &"block" or state == &"come" or dist > 3.0 or _shove > -1.2 or A.dash_t > 0.0 or not A.on_wave: return
	_shove = 0.0; A.pressed_down(self)
func shoved(way: Vector3) -> void: vel = way * 13.0; vel.y = 0.0; _shove = 0.7; wait = maxf(wait, 1.8); set_state(&"hold"); if not heavy: hurt(2.0, &"dash")

func _start_ram() -> void:
	set_state(&"ram"); _hit = false; _fast = 1.0; var to: Vector3 = A.chest_rel + A.chest_vel * 0.35 - rel; to.y = 0.0; vel = to.normalized() * T.JET_SPEED * 0.55; A.said(&"ram", self)
func _ram(dt: float) -> void:
	var to: Vector3 = A.chest_rel - rel; to.y = 0.0; var d := vel.normalized(); var passed := to.dot(d) < 0.0; var old := vel
	if state == &"ram":
		if not passed: var q := clampf(d.signed_angle_to(to.normalized(), Vector3.UP), -T.JET_STEER * dt * _fast * _fast, T.JET_STEER * dt * _fast * _fast); d = d.rotated(Vector3.UP, q)
		if _fast > 1.0: d = to.normalized(); passed = false; vel = d * maxf(vel.length(), 30.0); rel += A.chest_vel * Vector3(1, 0, 1) * dt   # it flies straight at him, also while he speeds up
		else: vel = d * minf(T.JET_SPEED * _fast, vel.length() + 34.0 * _fast * dt)
		if not _hit and Vector2(rel.x - A.chest_rel.x, rel.z - A.chest_rel.z).length() < T.JET_HIT and absf(rel.y + 0.7 - A.chest_rel.y) < 2.0:
			_hit = A.touch(self)
			if _hit: vel = A.shore * 11.0 + A.ahead * 7.0; set_state(&"over")   # it bounces off to the open side: the wave does not give him a gift for a hit
		if state == &"ram" and (passed and st > 0.2 and to.length() > 3.0 or st > 1.6): set_state(&"over"); if not _hit: A.said(&"miss", self)
	elif A.tube_comes > 0.0 and Sim.native and Sim.face_point(5.0, 0.4).size(): # greedy: it stays on the wall beside him while the lip already falls. That is how he feeds it to the wave
		var p: Vector3 = Sim.face_point(5.0, 0.4).pos - A.anchor; vel += ((Vector3(p.x, 0, p.z) - rel * Vector3(1, 0, 1)) * 6.0 - vel * 4.0) * dt; vel.y = 0.0; st = minf(st, 1.0)
	else: # it shoots on, then comes round before him again
		vel += ((A.place(13.0, 11.0, 0.0) - rel) * 2.2 - vel * 1.5) * dt * clampf(st * 1.6, 0.0, 1.0); vel.y = 0.0; if st > 2.1: set_state(&"hold"); wait = 4.5 if heavy else 1.8; if not heavy: role = &"ram"   # it has left the wall: the way up is free
	acc = (vel - old) / maxf(dt, 0.001); rel += vel * dt

## On the water: it floats, jumps over the ripples and leans into its turns and with the wall.
func _ride(dt: float) -> void:
	var c: PackedVector2Array = A.levels(rel); var y: float = c[0].x
	for l in c: if absf(l.x - _y) < absf(y - _y): y = l.x      # under a lip there are three levels: it stays on the one where it is
	if A.auto == false and Sim.native: y += Sim.native.sea_height(A.anchor.x + rel.x, A.anchor.z + rel.z)
	if state != &"come" and state != &"pulled" and A.on_wave and (c.size() >= 3 or A.hidden_in_wave) and Sim.water_between(world() + Vector3.UP, world() + Vector3.UP * 14.0): hurt(99.0, &"wave"); return   # the roof is over it: the wave takes it
	y += 0.10 + 0.14 * sin(phase * 5.1 + rel.x * 0.3) + 0.08 * sin(phase * 8.3); _vy -= 15.0 * dt; _y += _vy * dt
	if _y < y: var up := (y - _y) * 90.0 - _vy * 13.0; _vy += up * dt; _y = maxf(_y, y - 0.12)
	rel.y = _y; var way: Vector3 = vel + A.anchor_v; var want := atan2(way.x, way.z)
	if heavy and (A.tube_comes > 0.0 or A.hidden_in_wave or A.offer > 0.0): # it follows him up to the lip
		var h: Dictionary = Sim.face_point(4.5, 0.34) if Sim.native else {}
		if h.size(): return Vector3(h.pos.x - A.anchor.x, 0.0, h.pos.z - A.anchor.z)
	if role == &"block" and state != &"over" and state != &"ram" and state != &"come": want = atan2(A.ahead.x, 0.35)   # along the wall
	elif state == &"ram" or state == &"over" or state == &"warn": want = atan2(way.x * 0.6 + vel.x, way.z * 0.6 + vel.z)
	_yaw = lerp_angle(_yaw, want, 1.0 - exp(-dt * 5.0)); var across := Vector3(cos(_yaw), 0, -sin(_yaw)); _lean = lerpf(_lean, clampf(acc.dot(across) * -0.05, -0.75, 0.75), 1.0 - exp(-dt * 6.0)); _nose = lerpf(_nose, clampf(-_vy * 0.09, -0.45, 0.35) - 0.08, 1.0 - exp(-dt * 8.0))
	var fw := Vector3(sin(_yaw), 0, cos(_yaw)); _pitch = lerpf(_pitch, clampf(atan2(A.water(rel + fw * 1.3) - A.water(rel - fw * 1.3), 2.6), -0.9, 0.9) if c.size() < 3 else 0.0, 1.0 - exp(-dt * 9.0))
	if Shot.arg("notes") == "2" and heavy and dist < 14.0 and int(phase * 60.0) % 12 == 0: print("HEAVY %.2f %s rel %s y %.2f levels %s top %.2f chest %.2f" % [Sim.time, state, rel.snapped(Vector3.ONE * 0.1), y, c, A.water(rel), A.chest_rel.y])
	_tilt = lerpf(_tilt, clampf(atan2(A.water(rel + across) - A.water(rel - across), 2.0), -0.9, 0.9) if c.size() < 3 else 0.0, 1.0 - exp(-dt * 9.0))
	parts.root.transform = Transform3D(Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _nose - _pitch) * Basis(Vector3.BACK, _lean * 0.7 + _tilt), world()).scaled_local(Vector3.ONE * SIZE)
	var m: Node3D = parts.model; var q := warning(); m.warning = 1.0 if horn() else 0.0; m.light = 1.0 if open() else 0.7; m.throttle = 1.0 if state == &"ram" else clampf(0.3 + acc.length() * 0.03, 0.0, 1.0); m.steer = clampf(acc.dot(across) * 0.06, -1.0, 1.0); parts.man.rotation = Vector3(0.22 if state == &"ram" else 0.0, 0, -_lean * 0.45 - _tilt * 0.6)
	var hot: Color = T.HURT.lerp(T.HURT_HOT, q); parts.glow.set_instance_shader_parameter(&"tint", Color(hot.r, hot.g, hot.b, (0.5 if open() else 0.32) + 1.3 * q * (0.6 + 0.4 * signf(sin(phase * 24.0)))) if flash < 0.3 else Color(1, 1, 1, 2.0 * flash)); parts.glow.scale = Vector3.ONE * (1.0 + 1.8 * q + 1.6 * flash)
	_spray -= dt; if _spray < 0.0 and _y < y + 0.25 and dist < 60.0: _spray = 0.09; A.wake(m.mark.jet.global_position if m.is_inside_tree() else world(), parts.root.basis.orthonormalized(), way, 1.0 + q)
func break_up(k: float) -> void: parts.model.broken = clampf(0.3 + k * 0.6, 0.0, 1.0)
