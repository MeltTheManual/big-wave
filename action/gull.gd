extends "enemy.gd"
## GULL - a drone. It glides beside him and weaves (hard to hit), then it stands still to aim (easy to hit) and shoots an orange ball. Now and then it dives close past him: in reach of his spray.
const SIZE := 3.0                      ## the model is 1.2 m wide: he must read it in a moment
var slot := Vector3(24, 9, 7)          ## goal: metres ahead, metres to the shore side, height
var aim := Vector3.ZERO                ## the place in the moving frame where the ball will go
var turn_t := 0.0
var _bank := 0.0
var _tip := 0.0
var _yaw := 0.0
var _open := 0.0
var _dizzy := 0.0                      ## shaken by a surge: it tumbles, its eye is open
var _calm := 0.0                       ## 1 = it stands still to aim

var role := &""                        ## "guard": it waits before the end of the tube and shoots down into it
var tier := 0                          ## 1 = low, 2 = high: two that attack together come from different heights
func _init(a, n: int, r := &"") -> void:
	A = a; id = n; role = r; tier = 1 if r == &"low" or r == &"guard" else (2 if r == &"high" else 0); kind = &"gull"; life = T.GULL_LIFE; most = life; phase = A.rng.randf() * TAU; wait = 0.5 + A.rng.randf() * 0.6; parts = A.body(&"gull"); rel = A.place(74.0 + 10.0 * A.rng.randf(), 38.0, 24.0); vel = -rel.normalized() * 28.0; vel.y = 0.0; new_slot(); _pose(0.016)

func new_slot() -> void:
	turn_t = 2.2 + 1.6 * A.rng.randf(); slot = Vector3(A.rng.randf_range(9.0, 19.0), 0.0, A.rng.randf_range(5.5, 9.5)); slot.y = A.rng.randf_range(2.5, minf(11.0, 1.5 + slot.x * 0.55))
	if tier == 1: slot.z = A.rng.randf_range(2.6, 4.2); slot.x = A.rng.randf_range(13.0, 18.0)
	elif tier == 2: slot.z = A.rng.randf_range(8.5, 11.0); slot.x = A.rng.randf_range(11.0, 17.0)
func watching() -> bool: return role == &"guard" and A.hidden_in_wave and not A.deep   ## it looks down into the tube
func warning() -> float: return clampf(st / T.GULL_WARN, 0.0, 1.0) if state == &"warn" else 0.0
func attacking() -> bool: return state == &"warn"
func can_attack() -> bool: return state == &"hold" and wait <= 0.0 and seen > T.SEEN and free_line and dist > 8.0 and dist < 34.0 and _dizzy <= 0.0 and A._no_attack <= 0.0 and (not A.hidden_in_wave or watching())
func open() -> bool: return state == &"warn" or _open > 0.0 or _dizzy > 0.0
func shaken(way: Vector3) -> void: _dizzy = 1.6; vel += way * 12.0; wait = 2.0; set_state(&"hold"); hurt(1.5, &"surge")
func attack() -> void: set_state(&"warn"); aim = A.chest_rel

func update(dt: float) -> void:
	phase += dt; _open -= dt; _dizzy -= dt; var goal := Vector3.ZERO; var w := 1.5
	if not A.on_wave: # he rests: it circles far away and waits
		if state != &"circle": set_state(&"circle")
		var a := phase * 0.35 + id * 1.9; goal = Vector3(cos(a) * 42.0, 15.0 + 2.0 * sin(phase), sin(a) * 42.0); w = 0.9
	else:
		match state:
			&"circle", &"come": if st > 0.6 and rel.distance_to(A.place(slot.x, slot.y, slot.z)) < 9.0: set_state(&"hold")
			&"hold": turn_t -= dt; if turn_t < 0.0: new_slot()
			&"warn":
				if A.hidden_in_wave and not watching() or hidden > 0.15 or not free_line: set_state(&"hold"); wait = 0.8   # no blind shots
				else:
					if st < T.GULL_WARN - T.GULL_LOCK: aim = A.chest_rel + A.chest_vel * 0.12
					if st >= T.GULL_WARN:
						A.throw_ball(self, aim); vel += (rel - aim).normalized() * 5.0; _open = T.OPEN_AFTER; wait = 2.0 + A.rng.randf(); new_slot(); set_state(&"dive" if A.rng.randf() < 0.4 and not A.hidden_in_wave else &"hold"); _open = T.OPEN_AFTER + (1.4 if state == &"dive" else 0.0)
			&"dive": slot = Vector3(5.0, 6.5, 4.6) if st < 1.1 else slot; w = 1.9; if st > 1.9: new_slot(); set_state(&"hold")
		goal = A.place(slot.x, slot.y, slot.z)
		if role == &"guard" and A.hidden_in_wave: goal = A.place(17.0, 1.2, 2.7); w = 2.2; if state == &"dive": set_state(&"hold")
		if state == &"come" or state == &"circle": w = 1.5
	_calm = move_toward(_calm, 1.0 if state == &"warn" else 0.0, dt * 4.0); var k := 1.0 - _calm; var side: Vector3 = A.right
	goal += (side * sin(phase * 2.9) * 2.6 + Vector3.UP * sin(phase * 4.3 + 1.0) * 1.0) * k
	seek(goal, w + 1.4 * (1.0 - _calm) * float(state == &"hold"), dt, 34.0)
	for e in A.enemies:   # they keep apart, or two look like one
		if e == self or e.kind != &"gull": continue
		var gap: Vector3 = rel - e.rel; var l := gap.length(); if l < 5.5: vel += (gap / maxf(l, 0.1) + side * (0.4 if id > e.id else -0.4)) * (5.5 - l) * 9.0 * dt
	var low: float = A.water(rel) + 1.6; if rel.y < low: rel.y = lerpf(rel.y, low, 1.0 - exp(-dt * 10.0)); vel.y = maxf(vel.y, 0.0)
	_pose(dt)

func _pose(dt: float) -> void:
	var to: Vector3 = A.chest_rel - rel; _yaw = lerp_angle(_yaw, atan2(to.x, to.z), 1.0 - exp(-dt * 6.0)); var across := Vector3(cos(_yaw), 0, -sin(_yaw)); _bank = lerpf(_bank, clampf(-acc.dot(across) * 0.045, -1.1, 1.1), 1.0 - exp(-dt * 7.0)); _tip = lerpf(_tip, clampf(-to.normalized().y * 0.8, -0.2, 0.7), 1.0 - exp(-dt * 4.0))
	var m: Node3D = parts.model; parts.root.transform = Transform3D(Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _tip * 0.5) * Basis(Vector3.BACK, _bank * 0.35 + (sin(phase * 17.0) * 0.9 if _dizzy > 0.0 else 0.0)), world()).scaled_local(Vector3.ONE * SIZE * lerpf(1.0, 1.55, smoothstep(14.0, 42.0, dist)))   # far away it is a little bigger, so that it always reads as a body
	var q := warning(); var c: Color = T.HURT.lerp(T.HURT_HOT, q); m.bank = clampf(-_bank * 0.8, -1.0, 1.0); m.pitch = clampf(_tip * 0.8 + acc.dot(Vector3(sin(_yaw), 0, cos(_yaw))) * 0.02, -1.0, 1.0); m.warning = q if state == &"warn" else (0.25 if open() else 0.0)
	parts.glow.set_instance_shader_parameter(&"tint", Color(c.r, c.g, c.b, (0.6 if open() else 0.22) + 1.5 * q * (0.8 + 0.2 * sin(st * (14.0 + 26.0 * q)))) if flash < 0.3 else Color(1, 1, 1, 2.0 * flash)); parts.glow.scale = Vector3.ONE * (0.36 + 0.7 * q + 0.5 * flash)
func break_up(k: float) -> void: parts.model.broken = clampf(0.12 + k * 0.95, 0.0, 1.0)
