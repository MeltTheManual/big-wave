extends Node3D
## SURFER: human, board, leash and the complete animation. Reads Sim, never writes it.
## Public for other modules: hips, head, hand_l, hand_r, nose, tail (world points), hand_water 0..1 (a hand cuts the water), board_transform, down (wipeout), stand 0..1 (he sits .. he stands).
## Each frame: Sim -> target pose (47 numbers) -> springs -> solver (rig.gd) -> 74 bones. Order of the ideas is the one of surfer.js in the HTML game.
const P := preload("res://surfer/poses.gd")
const R := preload("res://surfer/rig.gd")
const D := preload("res://surfer/rig_data.gd")
const Shape := preload("res://surfer/board_shape.gd")
const Ragdoll := preload("res://surfer/ragdoll.gd")
const Water := preload("res://surfer/water.gd")
const Leash := preload("res://surfer/leash.gd")

const STAND_TIME := 0.64        ## pop-up, s
const Fight := preload("res://surfer/fight.gd")
const SIT_TIME := 1.25          ## the way back

var hips := Vector3.ZERO
var head := Vector3.ZERO
var hand_l := Vector3.ZERO
var hand_r := Vector3.ZERO
var nose := Vector3.ZERO
var tail := Vector3.ZERO
var hand_water := 0.0
var board_transform := Transform3D.IDENTITY
var down := false               ## he is in a wipeout
var stand := 0.0                ## 0 = sits, 1 = stands
var wet := 0.6
var cpu_us := 0                 ## time of the last update, for the check script

var source: RefCounted          ## a Sim.Rider. The test scene can put its own here
var rig := R.new()
var fight := Fight.new()       ## the arm that aims, the glove, the poses of the fight
var rag := Ragdoll.new()
var leash: Leash
@onready var skel: Skeleton3D = $Body/Rig/Skeleton3D
@onready var body: Node3D = $Body
@onready var board: Node3D = $Board

var T := PackedFloat32Array(); var x := PackedFloat32Array(); var v := PackedFloat32Array(); var _om := PackedFloat32Array(); var _ze := PackedFloat32Array()
var _first := true; var _org := Vector3.ZERO; var _porg := Vector3.ZERO; var _time := 0.0; var _spring := 1.0; var _late := PackedFloat32Array([0, 0, 0, 0, 0, 0])
var _bq := Quaternion.IDENTITY; var _bp := Vector3.ZERO; var _flex := Vector2.ZERO
var _vel_p := Vector3.INF; var _acc := Vector3.ZERO
var _land_w := 0.0; var _land_hold := 0.0; var _pump := 0.0; var _sink := 0.0
var _turn := 0.0; var _tv := Vector3.ZERO; var _lean_s := 0.0; var _lean_v := 0.0; var _rail := 0.0
var _hand_on := 0.0; var _tw := PackedFloat32Array([0, 0]); var _touch: Array[R.Grip] = [R.Grip.new(), R.Grip.new()]; var _tp := PackedVector3Array([Vector3.ZERO, Vector3.ZERO]); var _ta := PackedVector3Array([Vector3.DOWN, Vector3.DOWN]); var _tn := PackedVector3Array([Vector3.BACK, Vector3.BACK])
var _trick_id := &""; var _trick_t := 0.0; var _trick_v := Vector3.ZERO; var _trick := P.Trick.new(); var _slide := PackedFloat32Array([0, 0])
var _grip: Array[R.Grip] = [R.Grip.new(), R.Grip.new()]; var _deck: Array[R.Grip] = [R.Grip.new(), R.Grip.new()]
var _last_p := PackedVector3Array(); var _seed := 1; var _piv_foot := 0.0; var _fold := 0.0; var _open := 1.0; var _rag_anchor := Vector3.INF
var _sit_p := 1.0; var _want_up := false; var _way := 1.0; var _blink := 0.0; var _blink_t := 2.0; var _eye := Vector2.ZERO; var _cloth := Vector3.ZERO; var _cloth_v := Vector3.ZERO; var _hair := Vector3.ZERO; var _hair_v := Vector3.ZERO; var _hipw := Vector3.INF; var _hipv := Vector3.ZERO; var _headv := Vector3.ZERO; var _headw := Vector3.INF
var _rng := RandomNumberGenerator.new(); var _noise := FastNoiseLite.new(); var _w := Water.new()
# ---- skeleton of the model
var _bi := {}; var _rest := PackedVector3Array(); var _fing_axis := PackedVector3Array(); var _fing_bone := PackedInt32Array(); var _mats: Array[ShaderMaterial] = []; var _m_skin: ShaderMaterial; var _m_cloth: ShaderMaterial; var _m_hair: ShaderMaterial; var _m_board: ShaderMaterial; var _near: Array[GeometryInstance3D] = []
var _ax_up := PackedVector3Array([Vector3.DOWN, Vector3.DOWN]); var _cuff := Vector3.ZERO; var _ix := {}

func _ready() -> void:
	add_to_group(&"surfer"); process_priority = 0; source = Sim.rider; _rng.seed = 77; _noise.noise_type = FastNoiseLite.TYPE_PERLIN; _noise.frequency = 1.0; _noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	T.resize(P.COUNT); x = P.TRIM.duplicate(); v.resize(P.COUNT)
	for i in P.COUNT:
		var hand := i in [P.FX, P.FYY, P.FZ, P.RX, P.RYY, P.RZ]; var chest := i in [P.CY, P.CP, P.CR]
		_om.append(9.6 if hand else 12.0 if chest or i in [P.FEX, P.FEY, P.FEZ, P.REX, P.REY, P.REZ, P.FW, P.FB, P.FC, P.RW, P.RB, P.RC] else 15.0 if i in [P.HY, P.HP, P.HR, P.LT] else 16.0 if i in [P.HT, P.HU, P.HN] else 18.0); _ze.append(0.62 if hand else 0.76 if chest else 0.74 if i == P.HU else 0.86)
	_setup_rig(); rag.setup(rig); _setup_look(); leash = Leash.new(); leash.name = "Leash"; add_child(leash); Sim.event.connect(_on_event); reset()

func _setup_rig() -> void:
	var r := D.REST; for i in R.NB: rig.rest[i] = Vector3.ZERO
	var m := {R.PELVIS: "pelvis", R.SPINE: "spine", R.CHEST: "chest", R.NECK: "neck", R.HEAD: "head"}
	for i in 2:
		var s: String = "LR"[i]; var a := i * 7; var l := i * 4
		m[R.CLAV_L + a] = "clav" + s; m[R.UP_L + a] = "up" + s; m[R.FORE_L + a] = "fore" + s; m[R.TWIST_L + a] = "tw" + s; m[R.HAND_L + a] = "hand" + s; m[R.F1_L + a] = "f20" + s; m[R.F2_L + a] = "f21" + s; m[R.THIGH_L + l] = "thigh" + s; m[R.SHIN_L + l] = "shin" + s; m[R.FOOT_L + l] = "foot" + s; m[R.TOE_L + l] = "toe" + s
		var F: Array = D.FOOT_L if i == 0 else D.FOOT_R; var h: Array = D.HAND_L if i == 0 else D.HAND_R; rig.foot_fix[i] = Quaternion(Vector3.UP, atan2(F[0].x, F[0].z)).inverse(); rig.sole[i] = F[1]; rig.ball[i] = F[2]; rig.hand_dir[i] = h[0]; rig.hand_back[i] = h[1]
	for k: int in m: rig.rest[k] = r[m[k]]
	rig.setup(); _cuff = (r.shinR - r.footR).normalized() * 0.062 + Vector3(0.010, 0.0, -0.040)     # where the cord leaves the cuff
	for i in D.BONES.size():
		var b := skel.find_bone(D.BONES[i]); _bi[D.BONES[i]] = i; _rest.append(r[D.BONES[i]]); _ix[D.BONES[i]] = b
		if b < 0: push_error("surfer: bone not found " + D.BONES[i])
	for i in 2:
		var s: String = "LR"[i]; _ax_up[i] = (rig.rest[R.FORE_L + i * 7] - rig.rest[R.UP_L + i * 7]).normalized(); var palm: Vector3 = (r["f10" + s] + r["f20" + s]) * 0.5 - rig.hand_back[i] * 0.035
		for f in 5:
			for k in 3:
				var a: Vector3 = r["f%d%d%s" % [f, k, s]]; var b: Vector3 = r["f%d%d%s" % [f, k + 1, s]] if k < 2 else r["tip%d%s" % [f, s]]; var d := (b - a).normalized(); var to := -rig.hand_back[i] if f > 0 else (palm - b).normalized(); _fing_axis.append(d.cross(to).normalized())

func _setup_look() -> void:
	var mat := func(shader: String, tex: Dictionary) -> ShaderMaterial:
		var sm := ShaderMaterial.new(); sm.shader = load("res://surfer/%s.gdshader" % shader)
		for k: String in tex: sm.set_shader_parameter(k, load("res://surfer/tex/%s.png" % tex[k]) if tex[k] is String else tex[k])
		_mats.append(sm); return sm
	_m_skin = mat.call("skin", {"t_albedo": "skin_albedo", "t_normal": "skin_normal", "t_orm": "skin_orm", "t_pores": "pores", "t_drops": "drops"}); _m_cloth = mat.call("cloth", {"t_albedo": "shorts_albedo", "t_normal": "shorts_normal", "t_weave": "weave"}); _m_hair = mat.call("hair", {"t_hair": "hair"}); _m_board = mat.call("board", {"t_albedo": "board_albedo", "t_normal": "board_normal", "t_orm": "board_orm", "t_drops": "drops"})
	var by := {"body": _m_skin, "shorts": _m_cloth, "hair": _m_hair, "board": _m_board, "eyes": mat.call("eye", {"t_eye": "eye"}), "teeth": mat.call("teeth", {"t_teeth": "teeth"}), "brows": mat.call("brows", {}), "cuff": mat.call("rubber", {}), "shade": mat.call("shade", {})}
	for g: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D; mi.layers = 2; var key := String(mi.name).to_lower(); mi.custom_aabb = AABB(Vector3.ONE * -2.4, Vector3.ONE * 4.8) if key != "board" else AABB(Vector3(-0.3, -0.25, -1), Vector3(0.6, 0.6, 2))
		for k: String in by: if key.begins_with(k): mi.material_override = by[k]
		if key.begins_with("brow") or key.begins_with("teeth"): _near.append(mi); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key.begins_with("shade"): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		if key.begins_with("hair"): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key.begins_with("eye"): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	apply_quality(2)

func apply_quality(level: int) -> void:
	for m in _mats: m.set_shader_parameter(&"detail", 1.0 if level >= 1 else 0.0)
	for g: Node in find_children("hair*", "MeshInstance3D", true, false): (g as GeometryInstance3D).set_meta(&"keep", true)
	for g in _near: g.visibility_range_end = [2.5, 4.0, 6.0, 9.0][clampi(level, 0, 3)]
	for g: Node in find_children("*", "MeshInstance3D", true, false): (g as GeometryInstance3D).lod_bias = [0.5, 1.0, 1.6, 3.0][clampi(level, 0, 3)] * (30.0 if g.has_meta(&"keep") else 1.0)       # the hair keeps all cards: simplified cards look like a sponge

func reset() -> void:
	rig.reset_memory(); fight.reset(); x = P.TRIM.duplicate(); v.fill(0.0); _first = true; rag.on = false; down = false; _land_w = 0.0; _flex = Vector2.ZERO; rig.head = Vector2.ZERO; _vel_p = Vector3.INF; _hipw = Vector3.INF; _headw = Vector3.INF; _trick_t = 0.0; _hand_on = 0.0; _fold = 0.0; _tw.fill(0.0); _rail = 0.0; stand = 0.0 if source.sit > 0.5 else 1.0; _want_up = stand > 0.5; _sit_p = source.sit; _rag_anchor = Vector3.INF
	if leash: leash.again()

func _on_event(type: StringName, e: Dictionary) -> void:
	match type:
		&"land":
			var im := minf(e.get("impact", 6.0), 14.0); _land_hold = 0.09 + im * 0.008; _land_w = minf(1.0, 0.5 + im * 0.06); v[P.HU] -= 1.8 + im * 0.32; v[P.HP] += 60.0 + im * 14.0; v[P.FYY] -= 1.5 + im * 0.12; v[P.RYY] -= 1.3 + im * 0.12; _flex.y += 0.35 + im * 0.09; wet = 1.0
		&"takeoff": v[P.HU] += 1.6
		&"lipHit": wet = 1.0
		&"pump": _pump = 1.0
		&"respawn": if not rag.on: reset()

## For the action game and the story. They need no other module.
func aim_at(p: Vector3, weight := 1.0) -> void: fight.aim_at(p, weight)          ## the front arm points to a place in the world. 0 = off
func kick(strength := 1.0) -> void: fight.kick(strength)
func look_at_point(p: Vector3, weight := 1.0) -> void: fight.look_at_point(p, weight)          ## head and eyes watch it, for example the giant beside him
func show_pose(n: StringName, strength := 1.0, away := Vector3.ZERO) -> void: fight.show_pose(n, strength, away)          ## dash, surge, hit, ram, spray
func glove() -> Node3D: return fight.glove

func _nz(a: float, b: float) -> float: return _noise.get_noise_2d(_time * a, b * 1.37 + 0.5) * 1.5
static func damp(a: float, b: float, rate: float, dt: float) -> float: return a + (b - a) * (1.0 - exp(-rate * dt))

func _process(_delta: float) -> void:
	if not Sim.paused: var t0 := Time.get_ticks_usec(); update(Sim.dt); cpu_us = Time.get_ticks_usec() - t0

func update(dt: float) -> void:
	if dt <= 0.0: return
	var S := source; _time += dt; _porg = _org; _last_p = rig.bp_out.duplicate(); _org = S.pos; rig.dt = dt
	if S.mode == &"wipeout":
		if not rag.on: _seed = (_seed * 7 + 3) % 97; rag.start(rig.bp_out, rig.bq_out, _porg if not _first else _org, _last_p, _porg if not _first else _org, dt, S.vel, (_porg if not _first else _org) + _bp, _bq, S.rest.y, _seed); _rag_anchor = S.pos
		rag.step(dt, S.pos, (S.pos - _rag_anchor) / dt, S.get(&"fall") if S.get(&"fall") is Dictionary else {}); _rag_anchor = S.pos; _org = rag.x[0]; rig.from_points(rag.x, _org); _bq = rag.bq; _bp = rag.bp - _org; wet = 1.0; down = true; hand_water = 0.0; _first = false; _finish(dt, S); return
	if rag.on: reset()
	elif not _first and _org.distance_to(_porg) > 12.0: reset()
	down = false; _ride(dt, S)
	if _first: _first = false; _ride(1e-4, S)       # the hands need the thighs of the same picture
	_finish(dt, S)

## The sim may turn the board hard from one frame to the next (start of a line). The picture then follows in about 0.3 s, it never jumps.
var _q_raw := Quaternion.IDENTITY; var _q_off := Quaternion.IDENTITY
func _calm(q: Quaternion, dt: float, S: RefCounted) -> Quaternion:
	if _first: _q_raw = q; _q_off = Quaternion.IDENTITY; return q
	if S.mode != &"air" and dt > 1e-3 and _q_raw.angle_to(q) > 9.0 * dt + 0.06: _q_off = (_q_off * _q_raw * q.inverse()).normalized()
	_q_raw = q; _q_off = _q_off.slerp(Quaternion.IDENTITY, 1.0 - exp(-9.0 * dt)); return (_q_off * q).normalized()

func _ride(dt: float, S: RefCounted) -> void:
	var q := _calm(S.basis.get_rotation_quaternion(), dt, S); var ux := q * Vector3.RIGHT; var up := q * Vector3.UP; var nz := q * Vector3.BACK; var air: bool = S.mode == &"air"; var vel: Vector3 = S.vel
	var acc0 := Vector3.ZERO if _vel_p == Vector3.INF else ((vel - _vel_p) / dt).limit_length(60.0); _vel_p = vel; _acc = _acc.lerp(acc0, 1.0 - exp(-14.0 * dt))
	var s := 1.0; rig.sigma = s; var sn: Vector3 = S.water_normal; var pitch := asin(clampf(nz.y, -1.0, 1.0)); var roll := -atan2(sn.cross(up).dot(nz), sn.dot(up)); var wob: float = S.wobble; var sp: float = S.speed
	# ---- sits or stands? He stands up at the first sign that the sim wants to go, and it can turn round at any moment
	var sit: float = S.sit
	if sit < _sit_p - 1e-4 or sit < 0.02: _want_up = true
	elif sit > _sit_p + 1e-4 or sit > 0.98: _want_up = false
	_sit_p = sit
	if air: _want_up = true; stand = maxf(stand, 0.75)
	if _first: stand = 1.0 if _want_up else 0.0
	_way = (1.0 if _want_up else 0.0) if stand <= 0.0 or stand >= 1.0 or _first else move_toward(_way, 1.0 if _want_up else 0.0, dt * 4.5)       # which of the two movements; he can change his mind in the middle
	stand = move_toward(stand, 1.0 if _want_up else 0.0, dt / (STAND_TIME if _want_up else SIT_TIME)); var seat := 1.0 - P.win(stand, 0.70, 1.0)     # 1 = the riding rules are off
	# ---- target pose
	P.mix_to(T, P.TRIM, 1.0); var lt := 0.0; var look := Vector3.ZERO; var look_w := 1.0; var look_down := 0.0; var climb := smoothstep(0.30, 0.85, pitch); var go := (vel + Vector3(1e-4, 0, 0)).normalized()
	if not air:
		var inside: float = S.tube.get("inside", 0.0); var tb := maxf(0.7, inside) if S.mode == &"tube" else inside * 0.9; var drop := smoothstep(-0.12, -0.65, pitch); var carve: float = S.carve; var lean: float = S.lean
		P.mix_to(T, P.CROUCH, clampf(S.crouch * 1.05 - 0.15, 0.0, 1.0)); P.mix_to(T, P.DROP, drop * 0.75); P.mix_to(T, P.CLIMB, climb * 0.9)
		var want := clampf(lean * 1.12 + signf(lean) * carve * 0.16, -1.2, 1.2); var k := smoothstep(0.12, 0.95, absf(want)); var toe := want * s > 0.0
		if k > 0.05 and signf(want) != _turn: _turn = signf(want); _tv = Vector3(_rng.randf() * 2.0 - 1.0, _rng.randf(), _rng.randf())
		# the chest leads into the turn, the arms trail behind it
		var o := _lean_s; _lean_s = damp(_lean_s, want * s, 10.0, dt); _lean_v = damp(_lean_v, clampf((_lean_s - o) / dt, -4.0, 4.0), 9.0, dt); var kt := k * (0.92 - 0.35 * climb); P.mix_to(T, P.TOE if toe else P.HEEL, kt); P.add_part(T, P.VARY_TOE_A if toe else P.VARY_HEEL_A, _tv.x * kt); P.add_part(T, P.VARY_TOE_B if toe else P.VARY_HEEL_B, _tv.y * _tv.y * kt)
		T[P.CY] -= 5.0 * _lean_v; T[P.FYY] += 0.045 * _lean_v; T[P.RYY] += 0.055 * _lean_v; T[P.FZ] -= 0.03 * _lean_v; T[P.RZ] += 0.03 * _lean_v; T[P.HU] += 0.012 * absf(_lean_v)
		lt = rad_to_deg(clampf(((want * 0.74 if toe else want) - roll * 0.92) * s, -0.85, 0.65))
		# near the direction of the felt weight: he stands on a slope and in a curve, not on the deck normal
		var e := _acc + Vector3(0, 13, 0); var eu := maxf(e.dot(up), 3.0); var en := clampf(atan2(e.dot(nz), eu), -0.9, 0.9); lt += rad_to_deg(clampf(atan2(e.dot(ux * -s), eu) * 0.22, -0.3, 0.3)) * (1.0 - k); T[P.HN] += en * 0.16; T[P.HR] -= en * 9.0; lt *= 1.0 - (0.8 if lt > 0.0 else 0.4) * tb
		var f := deg_to_rad(lt + T[P.LT]); var y := cos(f) * up.y - sin(f) * s * ux.y; var f2 := clampf(atan2(-s * ux.y, maxf(up.y, 0.15)), -1.1, 1.1); lt += rad_to_deg((f2 - f) * 0.62 * smoothstep(0.60, 0.0, y))      # on a steep face the head stays above the feet
		P.mix_to(T, P.PUMP_LOW, S.pump * 0.8); _pump *= exp(-dt * 4.5); P.mix_to(T, P.PUMP_HIGH, smoothstep(0.25, 1.0, _pump) * 0.85); T[P.HN] -= 0.12 * S.stall; T[P.HR] += 8.0 * S.stall; T[P.RL] += 6.0 * S.stall
		P.mix_to(T, P.TUBE, tb); var roof: float = S.tube.get("roof", 99.0)
		if tb > 0.3 and roof < 1.7: var c := smoothstep(1.7, 1.0, roof); T[P.HU] -= 0.10 * c; T[P.CP] += 14.0 * c
		look = (go - ux * (S.steer * (0.55 + 0.3 * k)) - up * 0.10 + Vector3(0, climb * 0.35 - drop * 0.12, 0)).normalized(); if S.mode == &"tube": look_w = 0.95
		var ch := minf(sp / 18.0, 1.2); T[P.HU] += 0.012 * ch * _nz(5.1, 1); T[P.HT] += 0.012 * ch * _nz(2.3, 7); T[P.FYY] += 0.045 * ch * _nz(1.9, 11); T[P.RYY] += 0.05 * ch * _nz(1.7, 17); T[P.FZ] += 0.03 * ch * _nz(1.3, 23); T[P.RZ] += 0.04 * ch * _nz(1.5, 29); T[P.CY] += 3.0 * ch * _nz(0.9, 31)
	else:
		var at: float = S.mode_time; var li: float = S.air.get("land_in", 1.0); P.mix_to(T, P.AIR, smoothstep(0.10, 0.42, at)); P.mix_to(T, P.LAUNCH, 1.0 - smoothstep(0.14, 0.40, at)); var r := smoothstep(0.62, 0.30, li) * smoothstep(0.2, 0.45, at); P.mix_to(T, P.REACH, r); T[P.FYY] += 0.05 * _nz(1.1, 3); T[P.RYY] += 0.05 * _nz(1.2, 5); look = (go + Vector3(0, -0.25 - 0.35 * r, 0)).normalized()
	if not air: var kn := clampf((T[P.RKN] - 0.36) / 0.30, 0.0, 1.0); _piv_foot = damp(_piv_foot, 34.0 * kn, 9.0, dt); T[P.RL] += 12.0 * kn       # knee far to the nose: he pivots the rear foot on its ball, heel up
	if seat > 0.0 and not air: lt *= 1.0 - seat; _rest_pose(seat); look = look.lerp(nz + Vector3(0, 0.02, 0), seat).normalized(); look_w *= 1.0 - 0.35 * seat
	if wob > 0.0:
		var w := wob * (1.0 - seat); T[P.FYY] += w * (0.22 + 0.34 * _nz(3.1, 41)); T[P.RYY] += w * (0.26 + 0.34 * _nz(2.9, 43)); T[P.FZ] += w * 0.26 * _nz(3.3, 47); T[P.RZ] += w * 0.28 * _nz(3.7, 53); T[P.HT] += w * 0.09 * _nz(2.7, 59); T[P.HN] += w * 0.07 * _nz(2.2, 61); T[P.CR] += w * 22.0 * _nz(2.5, 67); T[P.CP] += w * 12.0 * _nz(2.1, 71); T[P.HU] -= w * 0.06; lt += w * 13.0 * _nz(2.4, 73)
	if _land_hold > 0.0: _land_hold -= dt
	else: _land_w *= exp(-dt * 5.2)
	if _land_w > 0.01 and not air: P.mix_to(T, P.LAND, _land_w * 0.95)
	T[P.LT] += lt
	# small work of the feet and knees over the chop; the trunk stays upright when the sitting board rolls and pitches
	if not air: var ck := minf(sp / 14.0, 1.0) * (1.0 - seat); T[P.RL] += 5.0 * ck * maxf(_nz(1.3, 131), 0.0); T[P.FL] += 3.0 * ck * maxf(_nz(1.1, 137) - 0.2, 0.0); T[P.FKN] += 0.10 * ck * _nz(0.9, 139); T[P.RKN] += 0.10 * ck * _nz(0.8, 149); T[P.CR] -= rad_to_deg(roll) * 0.65 * seat; T[P.CP] += rad_to_deg(pitch) * 0.55 * seat
	rig.level = damp(rig.level, 0.0 if air and not S.trick.is_empty() else 0.62, 7.0, dt)
	# ---- trick
	rig.grips[0] = null; rig.grips[1] = null; rig.free[0] = 0.0; rig.free[1] = 0.0; rig.path_w[0] = 0.0; rig.path_w[1] = 0.0; var w1 := 13.0; var piv := 0.0; var tricky: bool = air and not S.trick.is_empty()
	if tricky:
		var id := StringName(S.trick.get("id", "spin360")); var t := clampf(S.trick.get("t", 0.0), 0.0, 1.0)
		if id != _trick_id or t < _trick_t - 0.2: _trick_id = id; _slide.fill(0.0); _trick_v = Vector3(_rng.randf(), _rng.randf(), _rng.randf()) * 2.0 - Vector3.ONE
		_trick_t = t; var sg: float = S.trick.get("spin", 0.0); if sg == 0.0: sg = S.air.get("spin", 1.0)
		P.trick(id, t, _trick_v, (-1.0 if sg < 0.0 else 1.0) * s, T, _trick); rig.free[0] = _trick.free[0]; rig.free[1] = _trick.free[1]; look_w = _trick.look; look_down = _trick.down; w1 = 21.0
		for i in 2:
			if _trick.gw[i] > 0.0: var g := _grip[i]; g.free_point = false; g.w = _trick.gw[i]; g.side = -_trick.gs[i] * s; g.beta = _trick.gb[i]; g.inn = _trick.gin[i]; g.curl = _trick.curl; g.hold = _trick.hold and i == 0; g.z = _trick.gz[i] + (0.0 if g.hold else _slide[i]); rig.grips[i] = g
			else: _slide[i] = 0.0
		if absf(S.trick.get("flip", 0.0)) > 0.01: piv = smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(0.78, 1.0, t))
	else: _trick_id = &""; _trick_t = 0.0
	look = fight.pose(dt, self, q, T, v, look, _trick.gw[0] if tricky else 0.0, seat, tricky)
	if stand > 0.0 and stand < 1.0: w1 = 26.0
	_spring = damp(_spring, w1 / 13.0, 10.0 if w1 < 25.0 else 40.0, dt)
	# ---- springs. The hips also feel the push of the board, so bumps go into the legs
	var bump := 0.0 if air else clampf(_acc.dot(up), -26.0, 26.0) * -0.46 * (1.0 - seat); var h := dt * 0.5; if _first: x = T.duplicate(); v.fill(0.0)
	# the mass of the hips and of the arms stays behind when the board speeds up, brakes or turns
	var body_w := (0.35 if air else 1.0) * (1.0 - 0.7 * seat); var push := Vector2(_acc.dot(ux) * s, -_acc.dot(nz)) * 0.26 * body_w; var ca := rig.bq_out[R.CHEST].inverse() * _acc * -0.34 * body_w
	for i in 2: var kk := P.FX if i == 0 else P.RX; v[kk] += ca.x * (1.0 if i == 0 else -1.0) * dt; v[kk + 1] += ca.y * dt; v[kk + 2] += ca.z * dt
	# order of a movement: hips, then chest, then arms
	for i in 2:
		for c in 3: var j := (P.FX if i == 0 else P.RX) + c; var m := i * 3 + c; _late[m] = T[j] if tricky or _first else damp(_late[m], T[j], 20.0, dt); T[j] = _late[m]
	for k in 2:
		for i in P.COUNT: var w := _om[i] * _spring; v[i] += ((T[i] - x[i]) * w * w - 2.0 * _ze[i] * w * v[i]) * h; x[i] += v[i] * h
		v[P.HU] += bump * h; v[P.HT] += push.x * h; v[P.HN] += push.y * h; _flex.y += (-_flex.x * 34.0 * 34.0 - 2.0 * 0.28 * 34.0 * _flex.y) * h; _flex.x += _flex.y * h
	x[P.HU] = clampf(x[P.HU], lerpf(0.40, 0.10, seat), 1.0)
	# ---- board against the rider frame
	_sink = damp(_sink, 0.0 if air or seat > 0.5 else 0.004 + 0.085 * absf(sin(roll)), 16.0, dt); var off := sn * -_sink; if piv > 0.0: off = (Vector3.UP - up) * 0.62 * piv
	_bq = q; _bp = off
	if tricky: var b := _trick.board; _bq = q * Quaternion(Vector3.UP, deg_to_rad(-s * b[3])) * Quaternion(Vector3.RIGHT, deg_to_rad(-b[4])) * Quaternion(Vector3.BACK, deg_to_rad(-s * b[5])); _bp = off - ux * s * b[0] + up * b[1] + nz * b[2]
	rig.q = q; rig.bq = _bq; rig.bp = _bp - off; rig.flex = _flex.x; rig.look_w = look_w; if look_down > 0.0: look = look.lerp((rig.bp + nz * 0.1 - up * 1.5).normalized(), look_down).normalized()
	if air: _piv_foot = damp(_piv_foot, 0.0, 9.0, dt)
	rig.pivot = _piv_foot; rig.look = look; rig.guard = 1.0 if air else smoothstep(0.12, 0.40, stand)
	if seat > 0.0 or stand < 1.0: _pop_up(q)
	_hands(dt, S, q, up, ux, nz, s, air, seat, roll)
	if fight.w > 0.0 and seat > 0.0:       # he shoots while he sits: the front hand leaves the thigh, the other one does not pull him round
		if rig.grips[0]: rig.grips[0].w *= 1.0 - fight.w
		if rig.grips[1]: rig.grips[1].w *= 1.0 - 0.8 * fight.w * seat
	# the belly can not go into the thigh: the trunk comes up until there is room (at most 26 degrees)
	_fold = clampf(_fold + clampf((R.TRUNK + 0.012 - rig.trunk_gap) * 900.0, -40.0, 150.0) * dt, 0.0, 26.0) * (1.0 if seat < 0.5 or (stand > 0.02 and stand < 0.98) else exp(-dt * 8.0)); var hp0 := x[P.HP]; var cp0 := x[P.CP]; x[P.HP] -= _fold * 0.45; x[P.CP] -= _fold * 0.65; rig.pose = x; rig.solve(); if tricky: rig.pose = x.duplicate()
	x[P.HP] = hp0; x[P.CP] = cp0
	if tricky:
		for i in 2:
			var g := rig.grips[i]
			if g and not g.free_point and g.w > 0.0:
				if not g.hold: _slide[i] = clampf(_slide[i] - signf(g.z - x[P.HN]) * rig.errs[i] * (1.0 - exp(-dt * 40.0)), -0.35, 0.35)       # a grip that he cannot reach slides along the rail to him
				elif rig.errs[i] > 1e-4: var o := rig.bp_out[R.HAND_L] - rig.held_wrist(g); var m := o * minf(1.0, rig.errs[i] / (o.length() + 1e-4)); _bp += m; rig.bp += m; rig.dt = 1e-5; rig.solve(); rig.dt = dt      # keep the held board in the hand
	if off != Vector3.ZERO: for i in R.NB: rig.bp_out[i] += off

## Sitting, and all pictures between sitting and standing. `stand` goes 0..1: hands to the deck, weight on the hands, legs over the rails, feet under the body, low stand.
const POP_HANDS := [P.HT, 0.0, P.HU, 0.20, P.HN, -0.17, P.HY, 88.0, P.HP, 26.0, P.HR, 0.0, P.CY, 0.0, P.CP, 30.0, P.CR, 0.0, P.HDP, -22.0, P.FEX, 0.9, P.FEY, 0.1, P.FEZ, -0.5, P.REX, 0.9, P.REY, 0.1, P.REZ, -0.5]
const POP_LIFT := [P.HT, 0.0, P.HU, 0.55, P.HN, -0.26, P.HY, 74.0, P.HP, 66.0, P.HR, 0.0, P.CY, 4.0, P.CP, 18.0, P.CR, 0.0, P.HDP, -34.0, P.FEX, 0.9, P.FEY, 0.0, P.FEZ, -0.5, P.REX, 0.9, P.REY, 0.0, P.REZ, -0.5]
const POP_LOW := [P.HT, -0.08, P.HU, 0.44, P.HN, -0.13, P.HY, 40.0, P.HP, 56.0, P.CY, 16.0, P.CP, 26.0, P.HDP, -16.0, P.FX, 0.36, P.FYY, -0.24, P.FZ, 0.32, P.RX, 0.42, P.RYY, -0.14, P.RZ, 0.16, P.RKN, 0.4]
const DOWN_SQUAT := [P.HT, -0.03, P.HU, 0.31, P.HN, -0.18, P.HY, 58.0, P.HP, 42.0, P.HR, 0.0, P.CY, 8.0, P.CP, 24.0, P.CR, 0.0, P.HDP, -12.0, P.FKN, 0.3, P.FEX, 0.9, P.FEY, 0.0, P.FEZ, -0.5, P.REX, 0.9, P.REY, 0.0, P.REZ, -0.5]
const DOWN_SEAT := [P.HT, 0.0, P.HU, 0.155, P.HN, -0.20, P.HY, 86.0, P.HP, 8.0, P.HR, 0.0, P.CY, 0.0, P.CP, 24.0, P.CR, 0.0, P.HDP, -10.0]
var _tb := PackedFloat32Array()
func _rest_pose(seat: float) -> void:
	var u := stand; var w := 1.0 - P.win(u, 0.0, 0.34)
	if _way < 1.0: _tb = T.duplicate(); P.mix_part(_tb, DOWN_SQUAT, 1.0 - P.win(u, 0.56, 1.0)); P.mix_part(_tb, DOWN_SEAT, 1.0 - P.win(u, 0.34, 0.72)); P.mix_to(_tb, P.SIT, 1.0 - P.win(u, 0.0, 0.40))
	P.mix_to(T, P.TRIM, seat * 0.6); P.mix_part(T, POP_LOW, 1.0 - P.win(u, 0.70, 1.0)); P.mix_part(T, POP_LIFT, 1.0 - P.win(u, 0.44, 0.82)); P.mix_part(T, POP_HANDS, 1.0 - P.win(u, 0.20, 0.58)); P.mix_to(T, P.SIT, w); P.mix_to(T, _tb, 1.0 - _way)
	for k in [P.FPX, P.FPY, P.FPZ, P.FPT, P.RPX, P.RPY, P.RPZ, P.RPT]: T[k] = P.SIT[k]
	# breath, legs that move in the water, a slow look around, weight from side to side
	var br := sin(_time * 1.5); T[P.CP] += 1.6 * br * w; T[P.HDY] += 30.0 * _nz(0.13, 90) * w; T[P.HDP] += 6.0 * _nz(0.17, 92) * w; T[P.CR] += 3.0 * _nz(0.22, 93) * w; T[P.CY] += 7.0 * _nz(0.10, 95) * w; T[P.FPZ] += 0.08 * sin(_time * 1.7); T[P.RPZ] -= 0.08 * sin(_time * 1.7 + 0.6); T[P.FPX] += 0.035 * sin(_time * 1.3); T[P.RPX] += 0.03 * sin(_time * 1.1 + 1.0); T[P.FPT] += 10.0 * sin(_time * 1.7 + 0.9); T[P.RPT] -= 10.0 * sin(_time * 1.7 + 1.5); T[P.FYY] += 0.012 * _nz(0.4, 97) * w; T[P.RYY] += 0.012 * _nz(0.37, 98) * w

const WAY_F := [Vector3(0.39, 0.02, -0.14), Vector3(0.35, 0.23, -0.03), Vector3(0.17, 0.25, 0.14), Vector3(0.02, 0.15, 0.25)]
const WAY_R := [Vector3(0.39, 0.02, -0.30), Vector3(0.33, 0.22, -0.42), Vector3(0.16, 0.23, -0.49), Vector3(0.03, 0.15, -0.50)]
## The way back into the water: rear leg first, then the front leg, each over its rail.
const OUT_F := [Vector3(0.02, 0.13, 0.25), Vector3(0.17, 0.23, 0.22), Vector3(0.37, 0.15, 0.12), Vector3(0.36, -0.18, 0.04)]
const OUT_R := [Vector3(0.02, 0.13, -0.50), Vector3(0.18, 0.24, -0.46), Vector3(0.38, 0.17, -0.34), Vector3(0.37, -0.16, -0.12)]
func _curve(W: Array, t: float) -> Vector3: t = clampf(t, 0.0, 1.0) * 3.0; var k := mini(int(t), 2); return (W[k] as Vector3).cubic_interpolate(W[k + 1], W[maxi(k - 1, 0)], W[mini(k + 2, 3)], t - k)
func _pop_up(q: Quaternion) -> void:
	var u := stand; var d := 1.0 - stand; var y := _way; rig.knee_up = 1.0 - y
	for i in 2:
		var m := 1.0 if i == 0 else -1.0; var f := i == 0
		var fu := 1.0 - (smoothstep(0.70, 0.84, u) if f else smoothstep(0.62, 0.77, u)); var fd := smoothstep(0.44, 0.56, d) if f else smoothstep(0.10, 0.22, d); rig.free[i] = lerpf(fd, fu, y)
		var pu := smoothstep(0.12, 0.30, u); var pd := 1.0 - (smoothstep(0.82, 1.0, d) if f else smoothstep(0.52, 0.80, d)); rig.path_w[i] = lerpf(pd, pu, y)
		var p := _curve(OUT_F if f else OUT_R, (d - (0.44 if f else 0.10)) / 0.46).lerp(_curve(WAY_F if f else WAY_R, (u - (0.26 if f else 0.20)) / 0.50), y); p.x *= m; rig.path_p[i] = rig.bp + _bq * p
		# hands: on the thighs while he sits, flat on the deck beside the hips or the chest while he moves
		var g := _deck[i]; g.w = lerpf(smoothstep(0.12, 0.34, d), 1.0 - smoothstep(0.52, 0.74, u), y); if g.w <= 0.0: continue
		var o := R.THIGH_L + i * 4; var hj := rig.bp_out[o]; var kn := rig.bp_out[o + 1]
		if hj.distance_to(kn) < 0.1: g.w = 0.0; continue
		var td := (kn - hj).normalized(); var bu := q * Vector3.UP; var tu := (bu - td * bu.dot(td)).normalized(); var inn := q * Vector3(-m, 0, 0); var a0 := (td + inn * 0.30 - tu * 0.03).normalized(); var p0 := hj.lerp(kn, 0.37) + tu * 0.141 + inn * 0.012
		var hz := lerpf(0.06, 0.17, y) + 0.02 * m; var hx := 0.165 * m; var a1 := _bq * Vector3(m * 0.35, -0.10, 1.0).normalized(); var p1 := rig.bp + _bq * Vector3(hx - m * 0.02, Shape.deck_y(hx, hz) + 0.030, hz - 0.075); var c2 := lerpf(1.0 - smoothstep(0.66, 0.96, d), smoothstep(0.03, 0.22, u), y)
		g.free_point = true; g.reach = 1.0; g.curl = lerpf(11.0, 5.0, c2); g.a = a0.lerp(a1, c2); g.palm = (-tu).lerp(_bq * Vector3.DOWN, c2); g.pos = p0.lerp(p1, c2) + bu * (0.05 * sin(PI * c2)); rig.grips[i] = g

## A hand that cuts the water in a turn or on the wall of a tube, and the front hand that holds the rail in some hard turns.
func _hands(dt: float, S: RefCounted, q: Quaternion, up: Vector3, ux: Vector3, nz: Vector3, s: float, air: bool, seat: float, _roll: float) -> void:
	var can := not air and seat <= 0.0; var hi := 1; var have := false; var tx := ux * -s; hand_water = 0.0
	if can:
		var side: float = S.lean * s; var tube := 1.0 if S.mode == &"tube" else float(S.tube.get("inside", 0.0)); var wall := 1.0 if S.water_normal.dot(tx) < 0.0 else -1.0; hi = (1 if wall > 0.0 else 0) if tube > 0.5 else 1 if side > 0.0 else 0; var ds := fight.dash; if ds > 0.05: hi = 0; tube = 1.0
		var w := 1.0 if tube > 0.5 else smoothstep(0.50, 0.80, absf(S.lean) * 1.12); _hand_on = damp(_hand_on, w, 5.0 if w > _hand_on else 9.0, dt)
		if _hand_on > 0.02 and Water.ready(): var sh := _last_p[(R.UP_L if hi == 0 else R.UP_R)]; var sd := wall if tube > 0.5 else 1.0 if side > 0.0 else -1.0; var tg := _org + sh + tx * (sd * 0.22) + nz * (0.34 if ds > 0.05 else -0.10 if hi == 0 else -0.16) - up * (0.12 * ds); _w.closest(tg if tube > 0.5 else tg - up * 0.3, S.rest); have = true
	else: _hand_on = damp(_hand_on, 0.0, 8.0, dt)
	var on := can and _tv.z > 0.5 and _turn * s > 0.0 and absf(_lean_s) > 0.82 and _land_w < 0.3 and _tw[0] < 0.05 and fight.w < 0.02 and not fight.busy; _rail = damp(_rail, 1.0 if on else 0.0, 6.0 if on else 13.0 if air else 9.0, dt); var rw := smoothstep(0.0, 1.0, _rail)
	if _rail > 0.004 and rw > (rig.grips[0].w if rig.grips[0] else 0.0): var g := _grip[0]; g.free_point = false; g.w = rw; g.z = 0.13; g.side = -s; g.beta = 30.0; g.inn = 0.0; g.curl = 70.0; g.hold = false; rig.grips[0] = g
	var qi := q.inverse()
	for i in 2:       # the memory is in the rider frame, so the hand glides on and off and never jumps
		var o := _hand_on if have and i == hi and not (i == 0 and _rail > 0.05) else 0.0; if i == 0: o *= 1.0 - fight.w
		o *= 1.0 - fight.sweep
		var t := _touch[i]
		if o > 0.01: var vd: Vector3 = (S.vel - _w.vel + Vector3(1e-4, 0, 0)).normalized(); var k := 1.0 if _tw[i] < 0.02 else 1.0 - exp(-dt * 16.0); t.reach = 0.0 if k == 1.0 else t.reach; _tp[i] = _tp[i].lerp(qi * (_w.pos + _w.n * (0.035 + 0.03 * _nz(4.3, 83)) - _org), k); _ta[i] = _ta[i].lerp(qi * (vd * -0.55 - _w.n * 0.75).normalized(), k); _tn[i] = _tn[i].lerp(qi * (vd * 0.9 - _w.n * 0.35).normalized(), k)
		_tw[i] = damp(_tw[i], o, 9.0 if o > _tw[i] else 30.0 if fight.sweep > 0.0 else 20.0 if air else 12.0, dt)
		if _tw[i] > 0.004 and not (i == 0 and _rail > 0.004) and (rig.grips[i] == null or rig.grips[i].w < _tw[i]): t.free_point = true; t.w = _tw[i]; t.pos = q * _tp[i]; t.a = q * _ta[i]; t.palm = q * _tn[i]; t.curl = 16.0; rig.grips[i] = t
	if have and _hand_on > 0.3: var hp := _org + _last_p[R.F1_L if hi == 0 else R.F1_R]; hand_water = _hand_on * smoothstep(0.16, 0.03, (hp - _w.pos).dot(_w.n))


## Main bones -> all bones of the model, look details, public values.
func _finish(dt: float, S: RefCounted) -> void:
	var Q := rig.bq_out; var p := rig.bp_out; body.global_transform = Transform3D(Basis.IDENTITY, _org); board_transform = Transform3D(Basis(_bq), _org + _bp); board.global_transform = board_transform
	_bone("pelvis", Q[R.PELVIS], p[R.PELVIS]); var a := Q[R.PELVIS]; var c := Q[R.CHEST]; var q1 := a.slerp(c, 0.20); var q2 := a.slerp(c, 0.45); var q3 := a.slerp(c, 0.75); var o := p[R.PELVIS] + a * (_r("spA") - _r("pelvis")); _bone("spA", q1, o); o += q1 * (_r("spine") - _r("spA")); _bone("spine", q2, o); o += q2 * (_r("spC") - _r("spine")); _bone("spC", q3, o); _bone("chest", c, p[R.CHEST]); _bone("neck", Q[R.NECK], p[R.NECK]); var qh := Q[R.HEAD]; _bone("head", qh, p[R.HEAD]); var effort := clampf(absf(S.lean) * 0.5 + _land_w + (0.5 if S.mode == &"air" else 0.0) + (0.8 if down else 0.0), 0.0, 1.0); _bone("jaw", qh * Quaternion(Vector3.RIGHT, 0.055 * maxf(effort - 0.25, 0.0)), p[R.HEAD] + qh * (_r("jaw") - _r("head")))
	# eyes run ahead of the head; lids follow the eyes and blink; he squints against the sun
	_blink_t -= dt; if _blink_t < 0.0: _blink_t = 1.8 + _rng.randf() * 3.4
	_blink = sin(_blink_t / 0.15 * PI) if _blink_t < 0.15 else 0.0
	var e := Vector2.ZERO; if rig.look != Vector3.ZERO and not down: var l := qh.inverse() * rig.look; e = Vector2(clampf(atan2(l.x, l.z), -0.42, 0.42), clampf(-l.y, -0.25, 0.25))
	e += Vector2(0.10 * _nz(0.7, 101), 0.04 * _nz(0.6, 103)); _eye = _eye.lerp(e, 1.0 - exp(-dt * 22.0)); var qe := qh * Quaternion(Vector3.UP, _eye.x) * Quaternion(Vector3.RIGHT, _eye.y); var squint := clampf(0.25 + 0.5 * maxf((qh * Vector3.BACK).dot(Sim.SUN_DIR), 0.0) + 0.2 * effort, 0.0, 1.0); var lid := lerpf(0.02 + 0.10 * squint + _eye.y * 0.45, 0.60, _blink)
	for i in 2:
		var s: String = "LR"[i]; var ep: Vector3 = p[R.HEAD] + qh * (_r("eye" + s) - _r("head")); _bone("eye" + s, qe, ep); _bone("lidU" + s, qh * Quaternion(Vector3.RIGHT, lid), ep); _bone("lidD" + s, qh * Quaternion(Vector3.RIGHT, -0.10 * squint - 0.05 * _blink), ep)
		# ---- arm
		var k := i * 7; var cl := Q[R.CLAV_L + k]; var uq := Q[R.UP_L + k]; var sh := p[R.UP_L + k]; var rel := cl.inverse() * uq; var tw := R.twist_of(rel, _ax_up[i]); var ua := cl * (rel * tw.inverse()) * Quaternion.IDENTITY.slerp(tw, 0.35); _bone("clav" + s, cl, p[R.CLAV_L + k]); _bone("upA" + s, ua, sh); _bone("shh" + s, cl.slerp(ua, 0.5), sh); _bone("up" + s, uq, sh); var fq := Q[R.FORE_L + k]; var ep2 := p[R.FORE_L + k]; _bone("fore" + s, fq, ep2); _bone("elb" + s, uq.slerp(fq, 0.5), ep2); _bone("tw" + s, fq.slerp(Q[R.TWIST_L + k], 0.65), ep2 + fq * (_r("tw" + s) - _r("fore" + s))); var hq := Q[R.HAND_L + k]; var hp := p[R.HAND_L + k]; _bone("hand" + s, hq, hp); _fingers(i, s, hq, hp, rig.curl[i], rig.grip_w[i])
		# ---- leg
		k = i * 4; var tq := Q[R.THIGH_L + k]; var sq := Q[R.SHIN_L + k]; var hj := p[R.THIGH_L + k]; _bone("hip" + s, a.slerp(tq, 0.5), hj); _bone("thigh" + s, tq, hj); sq = sq * Quaternion.IDENTITY.slerp(R.twist_of(sq.inverse() * Q[R.FOOT_L + k], (rig.rest[R.FOOT_L + k] - rig.rest[R.SHIN_L + k]).normalized()), 0.6)      # the lower leg takes part of the turn of the foot, so the ankle does not wring
		_bone("knee" + s, tq.slerp(sq, 0.5), p[R.SHIN_L + k]); _bone("shin" + s, sq, p[R.SHIN_L + k]); var ff := Q[R.FOOT_L + k]; var fp := p[R.FOOT_L + k]; _bone("foot" + s, ff, fp); _bone("toe" + s, Q[R.TOE_L + k], fp + ff * (_r("toe" + s) - _r("foot" + s))); _bone("toeB" + s, Q[R.TOE_L + k], fp + ff * (_r("toeB" + s) - _r("foot" + s)))
	# ---- cloth and hair: damped springs that lag behind the body, plus the wind of the ride
	var hip := _org + p[R.PELVIS]; var hv: Vector3 = (hip - _hipw) / dt if _hipw != Vector3.INF else S.vel; var ha := ((hv - _hipv) / dt).limit_length(45.0) if _hipw != Vector3.INF else Vector3.ZERO; _hipw = hip; _hipv = hv; var hd := _org + p[R.HEAD] + qh * Vector3(0, 0.08, -0.02); var dv: Vector3 = (hd - _headw) / dt if _headw != Vector3.INF else S.vel; var da := ((dv - _headv) / dt).limit_length(60.0) if _headw != Vector3.INF else Vector3.ZERO; _headw = hd; _headv = dv
	var h := minf(dt, 0.025); _cloth_v += ((ha * -0.0006 - hv * (0.00065 * minf(hv.length(), 22.0) / 1.0) * 0.5 + Vector3(0, -0.004, 0) - _cloth) * 676.0 - _cloth_v * 18.0) * h; _cloth = (_cloth + _cloth_v * h).limit_length(0.028); _hair_v += ((da * -0.0011 - dv * 0.0016 * (1.0 + 0.35 * _nz(7.0, 111)) - _hair) * 200.0 - _hair_v * 11.0) * h; _hair = (_hair + _hair_v * h).limit_length(0.045)
	_open = damp(_open, float(S.sky) * (0.55 if S.mode == &"tube" else 1.0), 5.0, dt); for m: ShaderMaterial in [_m_skin, _m_cloth, _m_hair, _m_board]: m.set_shader_parameter(&"open_", _open)
	wet = maxf(0.45, wet - dt * 0.10); _m_cloth.set_shader_parameter(&"sway", Vector4(_cloth.x, _cloth.y, _cloth.z, 0.0010 + 0.00020 * minf(hv.length(), 25.0))); _m_cloth.set_shader_parameter(&"wet", wet); _m_hair.set_shader_parameter(&"sway", _hair); _m_hair.set_shader_parameter(&"head_c", p[R.HEAD] + qh * Vector3(0, 0.045, 0.015)); _m_hair.set_shader_parameter(&"head_b", Basis(qh.inverse())); _m_hair.set_shader_parameter(&"wet", wet); _m_skin.set_shader_parameter(&"wet", wet); _m_board.set_shader_parameter(&"flex", _flex.x); _m_board.set_shader_parameter(&"wet", wet)
	hips = hip; head = _org + p[R.HEAD]; hand_l = _org + p[R.F1_L]; hand_r = _org + p[R.F1_R]; tail = board_transform * Vector3(0, 0.02, -Shape.HALF); nose = board_transform * Vector3(0, 0.1, Shape.HALF)
	leash.follow(dt, _org, S.vel if not down else rag.v[0], rag.x[14] if down else _org + p[R.FOOT_R] + Q[R.SHIN_R] * _cuff, Q[R.SHIN_R] * Vector3(-0.25, -0.35, -0.9).normalized() if not down else (Q[R.SHIN_R] * Vector3(-0.25, -0.35, -0.9)).normalized(), board_transform, S.water_pos if not down else rag.water_at(), S.water_normal if not down else rag.water_n())
	var wn: Vector3 = S.water_normal if not down else rag.water_n(); var wp: Vector3 = S.water_pos if not down else rag.water_at(); var plane := Vector4(wn.x, wn.y, wn.z, (wn.dot(_org) + minf(wn.dot(wp) - wn.dot(_org), 0.25) if down else wn.dot(wp)) if S.mode != &"air" else -1000.0)      # in a fall the water point can be the lip high above him: never more than 25 cm deep here, the ocean darkens the rest
	for m: ShaderMaterial in [_m_skin, _m_cloth, _m_board, leash.material_override]: m.set_shader_parameter(&"water_", plane)
	fight.finish(self)

func _r(n: String) -> Vector3: return _rest[_bi[n]]
func _bone(n: String, q: Quaternion, p: Vector3) -> void: var b: int = _ix[n]; skel.set_bone_pose_position(b, p); skel.set_bone_pose_rotation(b, q)

const CURL := [[0.35, 0.40, 0.45], [0.50, 0.95, 0.55], [0.62, 1.05, 0.62], [0.72, 1.12, 0.66], [0.80, 1.15, 0.66]]
func _fingers(i: int, s: String, hq: Quaternion, hp: Vector3, curl: float, grip: float) -> void:
	for f in 5:
		var q := hq; var o := hp; var last := "hand" + s; var c := deg_to_rad(curl + (4.0 * _nz(0.5, 120.0 + f * 3 + i * 40)) * (1.0 - grip) - 8.0 + (f - 2) * 2.0 * (1.0 - grip))
		for k in 3: var n := "f%d%d%s" % [f, k, s]; o += q * (_r(n) - _r(last)); q = q * Quaternion(_fing_axis[(i * 5 + f) * 3 + k], c * CURL[f][k]); _bone(n, q, o); last = n
