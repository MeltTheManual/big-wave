class_name SurfGuard extends Node3D
## GUARD - the man on the Rider: black wetsuit, closed helmet with orange visor. Same skeleton as the surfer.
## Use: `var g := (load("res://surfer/guard.tscn") as PackedScene).instantiate(); ski.add_child(g)` (ski = RiderSki). He takes the bar, the seat and the foot rests of the ski by himself.
##   watch = the place in the world that he looks at (the surfer), alert 0..1 = light in his visor (also from ski.warning), brace 0..1 = low behind the bar (ram)
##   throw_off(speed) = the ski breaks: he flies off, falls into the sea and swims away. After that `gone` is true and he can be freed. Put him into the world before the ski is freed: throw_off does it.
const R := preload("res://surfer/rig.gd")
const D := preload("res://surfer/rig_data.gd")
const Ragdoll := preload("res://surfer/ragdoll.gd")
const NEAR := 20.0                       ## metres: from here the simple body
const SWIM := 6.0                        ## seconds in the water until he is `gone`

var watch := Vector3.INF
var alert := 0.25
var brace := 0.0
var gone := false
var off := false                         ## he is in the water or in the air
var ski: Node3D
var hips := Vector3.ZERO
var rig := R.new(); var rag := Ragdoll.new()
var _bi := {}; var _rest := PackedVector3Array(); var _axis := PackedVector3Array(); var _ax_up := PackedVector3Array([Vector3.DOWN, Vector3.DOWN]); var _ix := PackedInt32Array(); var _mat := ShaderMaterial.new()
var _p := Vector3.INF; var _v := Vector3.ZERO; var _a := Vector3.ZERO; var _bob := Vector2.ZERO; var _side := Vector2.ZERO; var _fore := Vector2.ZERO; var _look := Vector2.ZERO; var _steer := 0.0; var _t := 0.0; var _seed := 0; var _last := PackedVector3Array(); var _last_o := Vector3.ZERO; var _mark := {}; var _away := Vector3.RIGHT
@onready var skel: Skeleton3D = $Body/Rig/Skeleton3D

func _ready() -> void:
	add_to_group(&"guard"); process_priority = 6; _seed = randi() % 90; var r := D.REST; var m := {R.PELVIS: "pelvis", R.SPINE: "spine", R.CHEST: "chest", R.NECK: "neck", R.HEAD: "head"}
	for i in 2:
		var s: String = "LR"[i]; var a := i * 7; var l := i * 4; var F: Array = D.FOOT_L if i == 0 else D.FOOT_R; var h: Array = D.HAND_L if i == 0 else D.HAND_R
		m.merge({R.CLAV_L + a: "clav" + s, R.UP_L + a: "up" + s, R.FORE_L + a: "fore" + s, R.TWIST_L + a: "tw" + s, R.HAND_L + a: "hand" + s, R.F1_L + a: "f20" + s, R.F2_L + a: "f21" + s, R.THIGH_L + l: "thigh" + s, R.SHIN_L + l: "shin" + s, R.FOOT_L + l: "foot" + s, R.TOE_L + l: "toe" + s}); rig.foot_fix[i] = Quaternion(Vector3.UP, atan2(F[0].x, F[0].z)).inverse(); rig.sole[i] = F[1]; rig.ball[i] = F[2]; rig.hand_dir[i] = h[0]; rig.hand_back[i] = h[1]
	for k: int in m: rig.rest[k] = r[m[k]]
	rig.setup(); rag.setup(rig)
	for i in D.BONES.size(): _bi[D.BONES[i]] = i; _rest.append(r[D.BONES[i]]); _ix.append(skel.find_bone(D.BONES[i]))
	for i in 2:
		var s: String = "LR"[i]; _ax_up[i] = (rig.rest[R.FORE_L + i * 7] - rig.rest[R.UP_L + i * 7]).normalized(); var palm: Vector3 = (r["f10" + s] + r["f20" + s]) * 0.5 - rig.hand_back[i] * 0.035
		for f in 5:
			for k in 3: var a: Vector3 = r["f%d%d%s" % [f, k, s]]; var b: Vector3 = r["f%d%d%s" % [f, k + 1, s]] if k < 2 else r["tip%d%s" % [f, s]]; var d := (b - a).normalized(); _axis.append(d.cross(-rig.hand_back[i] if f > 0 else (palm - b).normalized()).normalized())
	_mat.shader = load("res://surfer/guard.gdshader"); for t: Array in [["t_normal", "skin_normal"], ["t_weave", "weave"], ["t_drops", "drops"]]: _mat.set_shader_parameter(t[0], load("res://surfer/tex/%s.png" % t[1]))
	for g: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D; mi.material_override = _mat; mi.layers = 2; mi.custom_aabb = AABB(Vector3.ONE * -1.3, Vector3.ONE * 3.2)
		if String(mi.name).to_lower().contains("far"): mi.visibility_range_begin = NEAR; mi.visibility_range_begin_margin = 1.0
		else: mi.visibility_range_end = NEAR; mi.visibility_range_end_margin = 1.0
	if ski == null and get_parent() is Node3D and "MARKS" in get_parent(): ski = get_parent()

func _process(_d: float) -> void:
	if not Sim.paused and is_visible_in_tree(): update(Sim.dt)

## Takes his place on a ski (again): for the first time, or after `gone`.
func sit_on(s: Node3D) -> void:
	if get_parent() == null: s.add_child(self)
	elif get_parent() != s: reparent(s, false)
	ski = s; off = false; gone = false; _hit = -1.0; _p = Vector3.INF; top_level = false; transform = Transform3D.IDENTITY; visible = true; rag.on = false; rig.reset_memory(); _bob = Vector2.ZERO; _side = Vector2.ZERO; _fore = Vector2.ZERO

func update(dt: float) -> void:
	if dt <= 0.0: return
	_t += dt
	if off: _swim(dt)
	elif ski: _ride(dt)
	_mat.set_shader_parameter(&"alert", maxf(alert, float(ski.warning)) if ski and is_instance_valid(ski) and not off else 0.05 if off else alert)

func _at(n: String) -> Vector3:       # a place of the ski in the space of the ski. The bar turns, so its marks move
	var k: Node3D = ski.mark.get(n) if "mark" in ski else null
	return ski.global_transform.affine_inverse() * k.global_position if k and k.is_inside_tree() else ski.MARKS[n]

func _ride(dt: float) -> void:
	top_level = false; transform = Transform3D.IDENTITY; var X := ski.global_transform; var inv := X.basis.get_rotation_quaternion().inverse()
	if _p == Vector3.INF or X.origin.distance_to(_p) > 8.0: _p = X.origin; _v = Vector3.ZERO; _a = Vector3.ZERO
	var v := (X.origin - _p) / dt; _p = X.origin; var a := ((v - _v) / dt).limit_length(40.0); _v = v; _a = _a.lerp(inv * a, 1.0 - exp(-12.0 * dt)); var h := minf(dt, 0.03)
	# the blows of the sea go into his legs and his trunk: three springs
	for k in 2: _bob.y += (-_a.y * 0.55 - _bob.x * 90.0 - _bob.y * 12.0) * h * 0.5; _bob.x = clampf(_bob.x + _bob.y * h * 0.5, -0.05, 0.13); _side.y += (-_a.x * 0.8 - _side.x * 60.0 - _side.y * 11.0) * h * 0.5; _side.x = clampf(_side.x + _side.y * h * 0.5, -0.3, 0.3); _fore.y += (-_a.z * 0.8 - _fore.x * 60.0 - _fore.y * 11.0) * h * 0.5; _fore.x = clampf(_fore.x + _fore.y * h * 0.5, -0.3, 0.3)
	_steer += (float(ski.steer) - _steer) * (1.0 - exp(-7.0 * dt)); rig.q = Quaternion.IDENTITY; rig.dt = dt; var Q := rig.bq_out; var p := rig.bp_out; var low := brace + clampf(_v.length() / 40.0, 0.0, 0.3); var br := sin(_t * 1.9) * 0.012
	# steer +1 = to his left (+x): he leans into the turn and looks into it
	var lean := -_steer * 0.26 + _side.x * 0.8; var roll := Quaternion(Vector3.BACK, lean); var qp := Quaternion(Vector3.UP, _steer * 0.10) * roll * Quaternion(Vector3.RIGHT, 0.20 + 0.16 * low); var bend := 0.36 + 0.34 * low - _fore.x * 0.9 + br; var qs := qp * Quaternion(Vector3.RIGHT, bend * 0.45); var qc := qp * Quaternion(Vector3.UP, _steer * 0.14) * Quaternion(Vector3.BACK, -lean * 0.25) * Quaternion(Vector3.RIGHT, bend)
	var hip := _at("seat") + Vector3(-_steer * -0.045, 0.118 + maxf(_bob.x, -0.01), -0.02 - 0.05 * low); Q[R.PELVIS] = qp; p[R.PELVIS] = hip; Q[R.SPINE] = qs; p[R.SPINE] = hip + qp * (rig.rest[R.SPINE] - rig.rest[R.PELVIS]); Q[R.CHEST] = qc; p[R.CHEST] = p[R.SPINE] + qs * (rig.rest[R.CHEST] - rig.rest[R.SPINE]); p[R.NECK] = p[R.CHEST] + qc * (rig.rest[R.NECK] - rig.rest[R.CHEST])
	# ---- head: to the surfer, inside the limits of a neck in a helmet
	var d := Vector3.BACK; if watch != Vector3.INF: d = (X.affine_inverse() * watch - p[R.NECK]).normalized()
	var l := qc.inverse() * d; var yaw := atan2(l.x, l.z); var want := Vector2(clampf(yaw, -1.25, 1.25) * smoothstep(3.0, 2.3, absf(yaw)), clampf(-asin(clampf(l.y, -1.0, 1.0)), -0.95, 0.5)); _look = _look.lerp(want, 1.0 - exp(-8.0 * dt)); Q[R.NECK] = qc * Quaternion(Vector3.UP, _look.x * 0.4) * Quaternion(Vector3.RIGHT, _look.y * 0.4); Q[R.HEAD] = qc * Quaternion(Vector3.UP, _look.x) * Quaternion(Vector3.RIGHT, _look.y); p[R.HEAD] = p[R.NECK] + Q[R.NECK] * (rig.rest[R.HEAD] - rig.rest[R.NECK])
	for i in 2:
		var m := 1.0 if i == 0 else -1.0; var s := "l" if i == 0 else "r"
		# ---- arm: the hand lies round the grip, knuckles up and to the front
		var o := R.CLAV_L + i * 7; var bar := (_at("hand_l") - _at("hand_r")).normalized() * m; var dir := (Vector3(-0.10 * m, -0.40, 0.92) - bar * Vector3(-0.10 * m, -0.40, 0.92).dot(bar)).normalized(); var back := (dir.cross(bar) * -m).normalized(); if back.y < 0.0: back = -back
		var wr := _at("hand_" + s) - dir * 0.078 + back * 0.030; var qh := Basis(dir, back, dir.cross(back)).get_rotation_quaternion() * rig._rh[i]; var qcl := qc * Quaternion(Vector3.UP, -m * 0.16); p[o] = p[R.CHEST] + qc * (rig.rest[o] - rig.rest[R.CHEST]); var sh := p[o] + qcl * (rig.rest[o + 1] - rig.rest[o]); Q[o] = qcl; p[o + 1] = sh
		rig._ik2(sh, wr, rig.l_up, rig.l_fo, Vector3(m * 0.80, -0.35 + 0.25 * low, -0.45), 2 + i, 20.0); var N := (rig._im - sh).cross(rig._ik); Q[o + 1] = R.plane_q(rig._im - sh, N) * rig._ru[i]; Q[o + 2] = R.plane_q(rig._ie - rig._im, N) * rig._rf[i]; p[o + 2] = rig._im; p[o + 3] = rig._im; p[o + 4] = rig._ie; Q[o + 3] = Q[o + 2] * Quaternion.IDENTITY.slerp(R.twist_of(Q[o + 2].inverse() * qh, rig._fd[i]), 0.8); Q[o + 4] = qh; rig.curl[i] = 66.0; rig.grip_w[i] = 1.0
		for k in [5, 6]: Q[o + k] = qh; p[o + k] = p[o + 4] + qh * (rig.rest[o + k] - rig.rest[o + 4])
		# ---- leg: over the saddle, the foot flat on the rest
		o = R.THIGH_L + i * 4; var hj := hip + qp * (rig.rest[o] - rig.rest[R.PELVIS]); var qf := R.look_q(Vector3(m * 0.12, 0.0, 1.0), Vector3.UP) * rig.foot_fix[i]; var an := _at("foot_" + s) + Vector3(0, 0.012, 0) + qf * (rig.rest[o + 2] - rig.sole[i]); rig._ik2(hj, an, rig.l_th, rig.l_sh, Vector3(m * 0.55, 0.75, 0.55), i, 20.0); N = (rig._im - hj).cross(rig._ik)
		Q[o] = R.plane_q(rig._im - hj, N) * rig._rt[i]; Q[o + 1] = R.plane_q(rig._ie - rig._im, N) * rig._rs[i]; p[o] = hj; p[o + 1] = rig._im; p[o + 2] = rig._ie; Q[o + 2] = qf; Q[o + 3] = qf; p[o + 3] = p[o + 2] + qf * (rig.rest[o + 3] - rig.rest[o + 2])
	_write(); hips = X * hip; _last = p.duplicate(); _last_o = X.origin; _mat.set_shader_parameter(&"water_", Vector4(X.basis.y.x, X.basis.y.y, X.basis.y.z, X.basis.y.dot(X.origin)))

## The ski breaks under him. speed = his speed in the world (m/s); without it he goes on with the speed of the ski. away = the way he swims, zero = to the side
func throw_off(speed := Vector3.INF, away := Vector3.ZERO) -> void:
	if off: return
	var X := global_transform; var qx := X.basis.get_rotation_quaternion(); var w := get_tree().current_scene if get_tree().current_scene else get_tree().root; var v := _v if speed == Vector3.INF else speed; var P := PackedVector3Array(); var Q: Array[Quaternion] = []
	for i in R.NB: P.append(qx * rig.bp_out[i]); Q.append((qx * rig.bq_out[i]).normalized())
	if get_parent() != w: reparent(w, true)
	off = true; ski = null; _t = 0.0; _away = away if away != Vector3.ZERO else (v.cross(Vector3.UP) * (1.0 if _seed % 2 else -1.0)); _away.y = 0.0; _away = _away.normalized() if _away.length() > 0.1 else Vector3.RIGHT
	rag.start(P, Q, X.origin, P, X.origin, 0.016, v * 0.6 + Vector3(0, 3.6, 0), X.origin + Vector3(0, 0.3, 0), qx, Sim.rider.rest.y, _seed); rag.x[2] = rag.x[1] + (rag.x[2] - rag.x[1])

func _swim(dt: float) -> void:
	# the same fall as the surfer, without a board: thrown, one turn, up, then he swims away
	var wn := rag.water_n(); var wet := (rag.x[0] - rag.water_at()).dot(wn) < 0.15; if _hit < 0.0 and wet and _t > 0.12: _hit = 0.0
	elif _hit >= 0.0: _hit += dt
	var k := smoothstep(1.2, 2.2, _hit); rag.bp = rag.x[14]; rag.bv = rag.v[14]; rag.step(dt, rag.x[0] + _away * (1.6 * k), _away * (1.5 * k), {"hit": minf(_hit, 1.48), "depth": 0.75 * sin(clampf(_hit / 1.3, 0.0, 1.0) * PI) if _hit >= 0.0 else 0.0, "white": exp(-maxf(_hit, 0.0) * 1.2) * 0.8})
	var org := rag.x[0]; rig.from_points(rag.x, org); top_level = true; global_transform = Transform3D(Basis.IDENTITY, org); _write(); hips = org; var wp := rag.water_at(); _mat.set_shader_parameter(&"water_", Vector4(wn.x, wn.y, wn.z, wn.dot(org) + minf(wn.dot(wp) - wn.dot(org), 0.25))); gone = _hit > SWIM or _t > SWIM + 4.0
var _hit := -1.0

# ---- main bones -> all bones of the model (as surfer.gd _finish, without face and cloth)
func _r(n: String) -> Vector3: return _rest[_bi[n]]
func _bone(n: String, q: Quaternion, p: Vector3) -> void: var b := _ix[_bi[n]]; skel.set_bone_pose_position(b, p); skel.set_bone_pose_rotation(b, q)
func _write() -> void:
	var Q := rig.bq_out; var p := rig.bp_out; var a := Q[R.PELVIS]; var c := Q[R.CHEST]; _bone("pelvis", a, p[R.PELVIS]); var q1 := a.slerp(c, 0.20); var q2 := a.slerp(c, 0.45); var q3 := a.slerp(c, 0.75); var o := p[R.PELVIS] + a * (_r("spA") - _r("pelvis")); _bone("spA", q1, o); o += q1 * (_r("spine") - _r("spA")); _bone("spine", q2, o); o += q2 * (_r("spC") - _r("spine")); _bone("spC", q3, o); _bone("chest", c, p[R.CHEST]); _bone("neck", Q[R.NECK], p[R.NECK]); _bone("head", Q[R.HEAD], p[R.HEAD])
	for i in 2:
		var s: String = "LR"[i]; var k := i * 7; var cl := Q[R.CLAV_L + k]; var uq := Q[R.UP_L + k]; var sh := p[R.UP_L + k]; var rel := cl.inverse() * uq; var tw := R.twist_of(rel, _ax_up[i]); var ua := cl * (rel * tw.inverse()) * Quaternion.IDENTITY.slerp(tw, 0.35); var fq := Q[R.FORE_L + k]; var ep := p[R.FORE_L + k]; var hq := Q[R.HAND_L + k]
		_bone("clav" + s, cl, p[R.CLAV_L + k]); _bone("upA" + s, ua, sh); _bone("shh" + s, cl.slerp(ua, 0.5), sh); _bone("up" + s, uq, sh); _bone("fore" + s, fq, ep); _bone("elb" + s, uq.slerp(fq, 0.5), ep); _bone("tw" + s, fq.slerp(Q[R.TWIST_L + k], 0.65), ep + fq * (_r("tw" + s) - _r("fore" + s))); _bone("hand" + s, hq, p[R.HAND_L + k])
		for f in 5:
			var q := hq; var fo := p[R.HAND_L + k]; var last := "hand" + s; var cu := deg_to_rad(rig.curl[i] - 8.0)
			for j in 3: var n := "f%d%d%s" % [f, j, s]; fo += q * (_r(n) - _r(last)); q = q * Quaternion(_axis[(i * 5 + f) * 3 + j], cu * [[0.35, 0.40, 0.45], [0.50, 0.95, 0.55], [0.62, 1.05, 0.62], [0.72, 1.12, 0.66], [0.80, 1.15, 0.66]][f][j]); _bone(n, q, fo); last = n
		k = i * 4; var tq := Q[R.THIGH_L + k]; var sq := Q[R.SHIN_L + k]; var ff := Q[R.FOOT_L + k]; var fp := p[R.FOOT_L + k]; _bone("hip" + s, a.slerp(tq, 0.5), p[R.THIGH_L + k]); _bone("thigh" + s, tq, p[R.THIGH_L + k]); sq = sq * Quaternion.IDENTITY.slerp(R.twist_of(sq.inverse() * ff, (rig.rest[R.FOOT_L + k] - rig.rest[R.SHIN_L + k]).normalized()), 0.6)
		_bone("knee" + s, tq.slerp(sq, 0.5), p[R.SHIN_L + k]); _bone("shin" + s, sq, p[R.SHIN_L + k]); _bone("foot" + s, ff, fp); _bone("toe" + s, Q[R.TOE_L + k], fp + ff * (_r("toe" + s) - _r("foot" + s))); _bone("toeB" + s, Q[R.TOE_L + k], fp + ff * (_r("toeB" + s) - _r("foot" + s)))
