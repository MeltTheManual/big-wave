extends RefCounted
## What the fight does to his body: the arm that aims, the glove, and the short poses of the action game. It only reads the node of the group "action"; without that node it does nothing.
## Other modules can call the functions of surfer.gd: aim_at(point, weight), kick(strength), look_at_point(point, weight), show_pose(name, strength, away).
const P := preload("res://surfer/poses.gd")
const R := preload("res://surfer/rig.gd")
const IN := 0.12                         ## seconds until the arm points
const OUT := 0.35                        ## seconds until it is back in the riding pose
const HOLD := 0.35                       ## it keeps the aim for so long after the last shot
const GUARDS := true                     ## the real guard sits on each Rider of the fight. false = the grey man of shapes.gd
const DASH := [P.HU, 0.40, P.HT, -0.12, P.HN, 0.0, P.HY, 50.0, P.HP, 54.0, P.HR, 0.0, P.CY, 24.0, P.CP, 22.0, P.CR, 0.0, P.HDP, -16.0, P.FX, 0.16, P.FYY, 0.14, P.FZ, 0.50, P.FEX, 0.6, P.FEY, -0.7, P.FEZ, 0.0, P.FC, 6.0, P.RX, 0.30, P.RYY, -0.02, P.RZ, -0.40, P.REX, 0.5, P.REY, 0.3, P.REZ, -0.6, P.RC, 10.0, P.RL, 14.0]
const SURGE_A := [P.HU, 0.60, P.HT, -0.06, P.HN, -0.08, P.HY, 44.0, P.HP, 12.0, P.HR, 0.0, P.CY, 16.0, P.CP, -14.0, P.CR, 0.0, P.HDP, -8.0, P.FX, 0.52, P.FYY, 0.20, P.FZ, -0.04, P.FEX, 0.2, P.FEY, -0.6, P.FEZ, -0.7, P.FB, -20.0, P.FC, 4.0, P.RX, 0.52, P.RYY, 0.22, P.RZ, -0.06, P.REX, 0.2, P.REY, -0.6, P.REZ, -0.7, P.RB, -20.0, P.RC, 4.0]
const SURGE_B := [P.HU, 0.45, P.HT, -0.10, P.HN, 0.03, P.HY, 54.0, P.HP, 44.0, P.HR, 0.0, P.CY, 22.0, P.CP, 16.0, P.CR, 0.0, P.HDP, -16.0, P.FX, 0.12, P.FYY, 0.08, P.FZ, 0.52, P.FEX, 0.7, P.FEY, -0.6, P.FEZ, 0.0, P.FB, -45.0, P.FC, 4.0, P.RX, 0.10, P.RYY, 0.06, P.RZ, 0.52, P.REX, 0.7, P.REY, -0.6, P.REZ, 0.0, P.RB, -45.0, P.RC, 4.0]
const REEL := [P.HU, 0.40, P.HP, 36.0, P.CP, 42.0, P.HDP, 20.0, P.FX, 0.50, P.FYY, 0.30, P.FZ, -0.10, P.FEX, 0.3, P.FEY, -0.8, P.FEZ, -0.4, P.FC, 6.0, P.RX, 0.42, P.RYY, 0.34, P.RZ, 0.16, P.REX, 0.4, P.REY, -0.8, P.REZ, -0.2, P.RC, 6.0]
const SWEEP_A := [P.CY, -14.0, P.FX, 0.34, P.FYY, -0.24, P.FZ, -0.24, P.FEX, 0.4, P.FEY, 0.2, P.FEZ, -0.8, P.FC, 4.0]
const SWEEP_B := [P.HU, 0.44, P.CY, 40.0, P.CR, -8.0, P.FX, 0.50, P.FYY, 0.24, P.FZ, 0.20, P.FEX, 0.3, P.FEY, -0.8, P.FEZ, -0.2, P.FB, -15.0, P.FC, 4.0]

var action: Node                         ## null in the plain surf game
var glove: Node3D
var w := 0.0                             ## 0..1 how much the arm aims
var dash := 0.0                          ## 0..1 the front hand looks for the wall
var sweep := 0.0                         ## 0..1 the arms swing through, so no hand stays in the water
var busy := false                        ## a pose of the fight is on
var _swim: Array = []; var _spare: Array = []
var _raw := 0.0; var _since := 9.0; var _point := Vector3.ZERO; var _hand := Vector3.INF; var _hand_w := 0.0       # aim given by a call
var _look := Vector3.ZERO; var _look_want := 0.0; var _look_w := 0.0; var _look_dir := Vector3.ZERO
var _k := 0.0; var _kv := 0.0; var _free := 1.0; var _side := 1.0
var _dash_t := 9.0; var _surge_t := 9.0; var _hit_t := 9.0; var _hit := 1.0; var _hit_a := Vector2.ZERO; var _sweep_t := 9.0; var _sweep := 1.0; var _was_dash := 0.0; var _was_surge := 0.0; var _tries := 0; var _away := Vector3.ZERO

## The guards that wait are not in the tree, so nobody else frees them. Without this the Windows program crashes when it closes.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for g in _spare: if is_instance_valid(g): g.free()
		_spare.clear()
func aim_at(p: Vector3, weight: float) -> void: _hand = p; _hand_w = clampf(weight, 0.0, 1.0)
func look_at_point(p: Vector3, weight: float) -> void: _look = p; _look_want = clampf(weight, 0.0, 1.0)
func kick(strength: float) -> void: _kv += 1.55 * strength; _since = 0.0
## name: dash, surge, hit, ram, spray. away = the way in which the blow throws him (world), zero = to the tail
func show_pose(n: StringName, strength := 1.0, away := Vector3.ZERO) -> void:
	match n:
		&"dash": _dash_t = 0.0
		&"surge": _surge_t = 0.0; _dash_t = 9.0
		&"hit", &"ram": _hit_t = 0.0; _hit = strength * (1.7 if n == &"ram" else 1.0); _away = away
		&"spray": _sweep_t = 0.0; _sweep = strength
func reset() -> void: _raw = 0.0; w = 0.0; _k = 0.0; _kv = 0.0; _dash_t = 9.0; _surge_t = 9.0; _hit_t = 9.0; _sweep_t = 9.0; _since = 9.0

func _find(me: Node3D) -> void:
	_tries += 1; action = me.get_tree().get_first_node_in_group(&"action") if me.is_inside_tree() else null
	if action: action.connect(&"event", _on_event); wear(me); if GUARDS and _spare.is_empty(): _spare.append((load("res://surfer/guard.tscn") as PackedScene).instantiate())
## The glove on his front forearm. It was made for the right arm, so here it is the mirror picture of it.
func wear(me: Node3D) -> void:
	if glove: return
	glove = (load("res://machines/glove.tscn") as PackedScene).instantiate(); glove.name = "Glove"; me.add_child(glove); if glove.get(&"_glass"): glove._glass.shader = load("res://surfer/glove_glass.gdshader")
	for g: Node in glove.find_children("*", "GeometryInstance3D", true, false): (g as GeometryInstance3D).layers = 2

func _on_event(type: StringName, d: Dictionary) -> void:
	match type:
		&"shot": kick(1.8 if float(action.tide) >= 60.0 else 1.0)
		&"hurt": show_pose(&"ram" if d.get("by", "") == "rider" else &"hit", 1.0, _from(&"rider" if d.get("by", "") == "rider" else &"gull"))
		&"blocked", &"shoved": show_pose(&"ram", 0.55, _from(&"rider"))
		&"spray": show_pose(&"spray", 1.0 if d.get("perfect", false) else 0.6)
## The way in which a blow of the nearest machine of this kind throws him.
func _from(kind: StringName) -> Vector3:
	var best := Vector3.ZERO; var near := 1e9
	for e in action.enemies: if e.kind == kind and e.dist < near: near = e.dist; best = -e.rel
	best.y = 0.0; return best.normalized()

## The men on the Riders. The bodies of the machines are used again and again, so each one keeps its guard until it breaks; then he flies off and swims away.
func _guard_all(me: Node3D) -> void:
	for e in action.enemies:
		if e.kind != &"rider" or not e.parts.has("man"): continue
		var m: Node3D = e.parts.model; var g: Node3D = m.get_meta(&"guard") if m.has_meta(&"guard") else null
		if g == null: g = _spare.pop_back() if _spare.size() else (load("res://surfer/guard.tscn") as PackedScene).instantiate(); m.set_meta(&"guard", g); g.sit_on(m); e.parts.man.visible = false
		g.watch = me.head; g.brace = move_toward(g.brace, 1.0 if e.warning() > 0.3 or e.state in [&"ram", &"pulled"] else 0.0, 0.08)
	for e in action.wrecks:
		if e.kind == &"rider" and e.parts.model.has_meta(&"guard"): var m: Node3D = e.parts.model; var g: Node3D = m.get_meta(&"guard"); m.remove_meta(&"guard"); g.throw_off(e.vel * 0.5 + action.anchor_v + Vector3(0, 1.5, 0), action.shore); _swim.append(g)
	for i in range(_swim.size() - 1, -1, -1): if _swim[i].gone or _swim.size() - i > 2: var g: Node3D = _swim[i]; g.visible = false; g.get_parent().remove_child(g); _spare.append(g); _swim.remove_at(i)

static func _env(t: float, a: float, b: float, c: float) -> float: return smoothstep(0.0, a, t) * (1.0 - smoothstep(b, c, t))

## Before the springs: changes the target pose T and gives the rig the aim. look: the way he looks now; gives back the new one.
func pose(dt: float, me: Node3D, q: Quaternion, T: PackedFloat32Array, v: PackedFloat32Array, look: Vector3, hold: float, seat: float, tricky: bool) -> Vector3:
	if action == null:
		if _tries < 3 or Engine.get_process_frames() % 64 == 0: _find(me)
	elif not is_instance_valid(action): action = null
	var rig: R = me.rig; _since += dt; _dash_t += dt; _surge_t += dt; _hit_t += dt; _sweep_t += dt
	# ---- the short poses
	if action:
		var d: float = action.dash_on; var s: float = action.surge_on
		if s > _was_surge: show_pose(&"surge")
		elif d > _was_dash and s <= 0.0: show_pose(&"dash")
		_was_dash = d; _was_surge = s
		if GUARDS: _guard_all(me)
	var stands := (1.0 - seat) * (0.0 if tricky else 1.0); dash = _env(_dash_t, 0.09, 0.42, 0.66) * stands
	if dash > 0.0: P.mix_part(T, DASH, dash * 0.95)
	if _surge_t < 1.4: P.mix_part(T, SURGE_A, _env(_surge_t, 0.16, 0.26, 0.42) * stands); P.mix_part(T, SURGE_B, smoothstep(0.24, 0.42, _surge_t) * (1.0 - smoothstep(1.05, 1.4, _surge_t)) * stands)
	sweep = _env(_sweep_t, 0.05, 0.38, 0.70) * _sweep * stands
	if _sweep_t < 0.75: P.mix_part(T, SWEEP_A, _env(_sweep_t, 0.05, 0.07, 0.15) * _sweep * stands); P.mix_part(T, SWEEP_B, smoothstep(0.08, 0.20, _sweep_t) * (1.0 - smoothstep(0.38, 0.75, _sweep_t)) * _sweep * stands)
	if _hit_t < 0.7:
		if _hit_t <= dt * 1.5:       # the blow: a push into the springs, so it goes on over whatever he does
			var a := q.inverse() * (_away if _away != Vector3.ZERO else q * Vector3.FORWARD); v[P.HT] -= a.x * 1.9 * _hit; v[P.HN] += a.z * 1.7 * _hit; v[P.CP] += 300.0 * _hit * (0.5 + 0.5 * absf(a.x)); v[P.CR] -= a.z * 420.0 * _hit; v[P.CY] += a.x * 380.0 * _hit; v[P.HR] -= a.z * 160.0 * _hit; v[P.HU] -= 1.3 * _hit; _hit_t = dt * 1.6
		P.mix_part(T, REEL, _env(_hit_t, 0.06, 0.20, 0.48 if _hit < 1.2 else 0.70) * minf(_hit, 1.0) * 0.95 * stands)
	busy = dash > 0.0 or _surge_t < 1.4 or _sweep_t < 0.75 or _hit_t < 0.7
	# ---- the aim
	var want := false
	if action and action.target != null and (action.firing or _since < HOLD): _point = action.target.world(); want = true
	if _hand_w > 0.0: _point = _hand; want = true
	_raw = move_toward(_raw, (_hand_w if _hand_w > 0.0 else 1.0) if want else 0.0, dt / (IN if want else OUT)); _free = move_toward(_free, 1.0 if hold <= 0.0 and (me.stand <= 0.0 or me.stand > 0.76) else 0.0, dt / 0.16)
	w = smoothstep(0.0, 1.0, _raw) * smoothstep(0.0, 1.0, _free) * (1.0 - hold) * (1.0 - (0.0 if tricky else clampf(_env(_surge_t, 0.1, 1.0, 1.3) + _env(_sweep_t, 0.05, 0.25, 0.5) * _sweep, 0.0, 1.0)))
	for i in 2: _kv += (-_k * 460.0 - _kv * 34.0) * dt * 0.5; _k += _kv * dt * 0.5
	rig.aim_w = w; rig.aim_kick = _k
	if w > 0.0:
		var sh: Vector3 = me._org + rig.bp_out[R.UP_L]; var d := (_point - sh).normalized(); rig.aim = d
		# trunk: as much as the arm needs. a = the way to the target, seen from the hips: + = to his front side, 0 = straight before the belly
		var l := rig.bq_out[R.PELVIS].inverse() * d; var a := rad_to_deg(atan2(l.x, l.z)); if _raw < 0.1: _side = signf(a)
		if absf(a) > 150.0: a = _side * 180.0 + (a - signf(a) * 180.0) if _side != signf(a) else a       # straight behind: he stays on the side on which he began
		else: _side = signf(a)
		var cy := clampf(a - clampf(a - T[P.CY], -12.0, 82.0), -44.0, 58.0); T[P.CY] = lerpf(T[P.CY], cy, w); T[P.HY] += (1.0 - seat) * clampf(a - cy - clampf(a - cy, -45.0, 100.0), -16.0, 20.0) * w * (0.0 if tricky else 1.0); T[P.CP] -= clampf(rad_to_deg(asin(clampf(l.y, -1.0, 1.0))) * 0.22, -8.0, 14.0) * w; T[P.CP] -= 60.0 * _k * w; T[P.CY] += 40.0 * _k * w
		if not tricky: look = look.slerp(d, w * 0.85) if look.dot(d) > -0.98 else d
	# ---- something beside him that he watches
	_look_w = move_toward(_look_w, _look_want, dt / 0.35)
	if _look_w > 0.0: var e: Vector3 = (_look - me._org - rig.bp_out[R.HEAD]).normalized(); var k := smoothstep(0.0, 1.0, _look_w) * (0.0 if tricky else 1.0) * (1.0 - 0.7 * w); look = look.slerp(e, k) if look.dot(e) > -0.98 else look
	return look

## After the bones are set: the glove goes with the forearm.
func finish(me: Node3D) -> void:
	if glove == null: return
	var rig: R = me.rig; var fq := rig.bq_out[R.FORE_L]; var ax := (rig.rest[R.HAND_L] - rig.rest[R.FORE_L]).normalized(); var hq := rig.bq_out[R.HAND_L]; var tw := R.twist_of(fq.inverse() * hq, ax); fq = (fq * Quaternion.IDENTITY.slerp(tw, 0.45)).normalized()
	var on := Basis.from_scale(Vector3(-1, 1, 1)) * TideGlove.ON_ARM.basis; glove.global_transform = Transform3D(Basis(fq) * on, me._org + rig.bp_out[R.FORE_L]); glove.hand_turn = on.inverse() * Basis(fq.inverse() * hq) * on; glove.wet = me.wet
	var e := rig.bp_out[R.FORE_L]; me._m_skin.set_shader_parameter(&"glove_a", Vector4(e.x, e.y, e.z, 0.16)); me._m_skin.set_shader_parameter(&"glove_b", rig.bp_out[R.HAND_L])
