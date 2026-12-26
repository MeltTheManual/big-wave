extends RefCounted
## Skeleton solver, ported from rig.js. Input: pose numbers (poses.gd), the board frame and grips. Output: one turn and one joint position for each main bone.
## Turns are changes from the rest pose, in world axes. All positions are relative to the rider origin. "f" = front leg or arm, "r" = rear.
const P := preload("res://surfer/poses.gd")
const S := preload("res://surfer/board_shape.gd")

enum { PELVIS, SPINE, CHEST, NECK, HEAD, CLAV_L, UP_L, FORE_L, TWIST_L, HAND_L, F1_L, F2_L, CLAV_R, UP_R, FORE_R, TWIST_R, HAND_R, F1_R, F2_R, THIGH_L, SHIN_L, FOOT_L, TOE_L, THIGH_R, SHIN_R, FOOT_R, TOE_R, NB }
const NAMES := ["pelvis", "spine", "chest", "neck", "head", "clavL", "upL", "foreL", "twistL", "handL", "f1L", "f2L", "clavR", "upR", "foreR", "twistR", "handR", "f1R", "f2R", "thighL", "shinL", "footL", "toeL", "thighR", "shinR", "footR", "toeR"]

class Grip:                             ## what a hand holds
	var w := 0.0
	var z := 0.0; var side := 1.0; var beta := 0.0; var inn := 0.0; var curl := 72.0; var hold := false   # on the rail. side: + = left rail
	var free_point := false; var pos := Vector3.ZERO; var a := Vector3.DOWN; var palm := Vector3.BACK       # a point in the air, on the water or on the deck (rider axes)
	var pull := 0.0                     ## 0..1 how much the grip moves the hips
	var reach := 1.0                    ## memory: 0 = too far away, the hand lets go

class Limb:
	var m := 1.0; var o := 0; var w := 0.0; var a1 := Vector3.ZERO; var q1 := Quaternion.IDENTITY; var flat := Quaternion.IDENTITY; var lift := 0.0; var kn := 0.0
	var has := false; var qh := Quaternion.IDENTITY; var t := Vector3.ZERO; var tgt := Vector3.ZERO; var free_t := Vector3.ZERO; var qc := Quaternion.IDENTITY; var cj := Vector3.ZERO; var sh := Vector3.ZERO

# ---- the rest pose, from the skeleton of the model
var rest := PackedVector3Array()
var foot_fix: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]     # turns the foot of the model straight. Index 0 = left, 1 = right
var sole := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var ball := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var hand_dir := PackedVector3Array([Vector3.DOWN, Vector3.DOWN])
var hand_back := PackedVector3Array([Vector3.UP, Vector3.UP])
var palm_len := 0.088
var l_up: float; var l_fo: float; var l_th: float; var l_sh: float; var leg: float; var arm: float
var _ru: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]; var _rf: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]; var _rh: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _rt: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]; var _rs: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]; var _fd := PackedVector3Array([Vector3.DOWN, Vector3.DOWN])

# ---- input of one frame
var pose := PackedFloat32Array()
var q := Quaternion.IDENTITY            ## rider frame
var sigma := 1.0                        ## +1 left foot in front, -1 right foot in front
var bq := Quaternion.IDENTITY           ## board
var bp := Vector3.ZERO
var free := PackedFloat32Array([0, 0])  ## front, rear: 0 = foot on the deck, 1 = free
var path_w := PackedFloat32Array([0, 0])          ## a given way of the ankle (pop-up), rider axes
var path_p := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var pivot := 0.0                       ## degrees: the rear foot turned about its ball
var guard := 1.0                        ## 1 = the knees keep a wide distance to the rails, 0 = he sits, the legs hang beside the board
var knee_up := 0.0                      ## the knee stays high while the foot goes over the rail (sit-down)
var look := Vector3.ZERO                ## world direction, zero = none
var look_w := 1.0
var level := 0.0                        ## 0..1 the head stays level when the body leans, as people do
var grips: Array[Grip] = [null, null]
var dt := 1.0 / 60.0
var flex := 0.0
var aim_w := 0.0                        ## the front arm points along `aim` (world direction)
var aim := Vector3.FORWARD
var aim_kick := 0.0                     ## metres that the shot throws the hand back
var aim_err := 0.0                      ## degrees between the arm and the target, for the check
var _aim := Vector2.INF                 ## the way of the arm now, chest frame: to the front side and up (rad). So it swings before the body, never through it
var _aim_up := 0.0
var aim_note := 0.0                     ## for the check: how far the arm had to go up
var head := Vector2.ZERO
# ---- output
var bq_out: Array[Quaternion] = []
var bp_out := PackedVector3Array()
var curl := PackedFloat32Array([22, 22]) ## degrees, left and right hand
var grip_w := PackedFloat32Array([0, 0])
var errs := PackedFloat32Array([0, 0])
var _hand := PackedVector3Array([Vector3.INF, Vector3.INF])      # last places of the wrists in the rider frame
var _hpush := PackedFloat32Array([0, 0])
var _push := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
const HAND_SPEED := 10.5                ## m/s in the rider frame: a quick human hand
var _mem := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var _im: Vector3; var _ie: Vector3; var _ik: Vector3
var _legs: Array[Limb] = [Limb.new(), Limb.new()]
var _arms: Array[Limb] = [Limb.new(), Limb.new()]

static func plane_q(dir: Vector3, nrm: Vector3) -> Quaternion:
	var d := dir.normalized(); var n := (nrm - d * d.dot(nrm)).normalized(); return Basis(d, n.cross(d), n).get_rotation_quaternion()
static func look_q(fwd: Vector3, up: Vector3) -> Quaternion:
	var z := fwd.normalized(); var x := up.cross(z).normalized(); return Basis(x, z.cross(x), z).get_rotation_quaternion()
static func twist_of(r: Quaternion, a: Vector3) -> Quaternion:
	var p := r.x * a.x + r.y * a.y + r.z * a.z; var l := sqrt(p * p + r.w * r.w); return Quaternion.IDENTITY if l < 1e-5 else Quaternion(a.x * p / l, a.y * p / l, a.z * p / l, r.w / l)
static func ax(a: Vector3, deg: float) -> Quaternion: return Quaternion(a, deg_to_rad(deg))

func _init() -> void:
	bp_out.resize(NB); rest.resize(NB); pose.resize(P.COUNT)
	for i in NB: bq_out.append(Quaternion.IDENTITY)

## Call once when `rest` and the hand and foot data are set.
func setup() -> void:
	l_up = rest[FORE_L].distance_to(rest[UP_L]); l_fo = rest[HAND_L].distance_to(rest[FORE_L]); l_th = rest[SHIN_L].distance_to(rest[THIGH_L]); l_sh = rest[FOOT_L].distance_to(rest[SHIN_L]); leg = (l_th + l_sh) * 0.992; arm = (l_up + l_fo) * 0.992
	for i in 2:
		var u := (rest[FORE_L + i * 7] - rest[UP_L + i * 7]).normalized(); var f := (rest[HAND_L + i * 7] - rest[FORE_L + i * 7]).normalized(); _ru[i] = plane_q(u, u.cross(Vector3.FORWARD)).inverse(); _rf[i] = plane_q(f, f.cross(Vector3.FORWARD)).inverse(); _fd[i] = f
		_rh[i] = Basis(hand_dir[i], hand_back[i], hand_dir[i].cross(hand_back[i])).get_rotation_quaternion().inverse()
		var a := rest[SHIN_L + i * 4] - rest[THIGH_L + i * 4]; var b := rest[FOOT_L + i * 4] - rest[SHIN_L + i * 4]; _rt[i] = plane_q(a, a.cross(Vector3.BACK)).inverse(); _rs[i] = plane_q(b, b.cross(Vector3.BACK)).inverse()

func reset_memory() -> void: _mem.fill(Vector3.ZERO); _hand.fill(Vector3.INF); _push.fill(Vector3.ZERO); _hpush.fill(0.0)

## Middle joint of a two-bone chain, bends toward hint. It remembers the bend direction, so that a knee or an elbow swings over and never jumps.
func _ik2(a: Vector3, t: Vector3, l1: float, l2: float, hint: Vector3, slot: int, rate: float) -> void:
	var d := t - a; var D := maxf(d.length(), 1e-4); var L := clampf(D, absf(l1 - l2) + 0.02, (l1 + l2) * 0.9995); d /= D; var x := (l1 * l1 - l2 * l2 + L * L) / (2.0 * L); var h := sqrt(maxf(l1 * l1 - x * x, 0.0)); var k := hint - d * hint.dot(d); var kl := k.length()
	k = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() if kl < 1e-4 else k / kl
	var r := q.inverse() * k; var m := _mem[slot]
	if m == Vector3.ZERO: _mem[slot] = r
	else:
		m = m.lerp(r, minf((1.0 - exp(-dt * rate)) * clampf(kl / 0.25 + 0.15, 0.0, 1.0), 11.0 * dt / (r.distance_to(m) + 1e-3)))
		if m.length() < 0.05: m = r
		m = m.normalized(); _mem[slot] = m; var w := q * m; var z := w - d * w.dot(d); var zl := z.length()
		if zl > 0.01: k = z / zl
	_im = a + d * x + k * h; _ie = a + d * L; _ik = k

func _hip_at(o: int, hip: Vector3, qp: Quaternion) -> Vector3: return hip + qp * (rest[o] - rest[PELVIS])

func solve() -> void:
	if aim_w <= 0.0: _aim = Vector2.INF; _aim_up = 0.0
	var s := sigma; var g := pose; var ux := q * Vector3.RIGHT; var u0 := q * Vector3.UP; var n := q * Vector3.BACK; var t0 := -s * ux
	var la := deg_to_rad(g[P.LT]); var t := t0 * cos(la) - u0 * sin(la); var u := u0 * cos(la) + t0 * sin(la); var yw := deg_to_rad(g[P.HY]); var base := look_q(t * cos(yw) + n * sin(yw), u)
	var qp := base * ax(Vector3.RIGHT, g[P.HP]) * ax(Vector3.BACK, s * g[P.HR])
	var qs := qp * ax(Vector3.UP, s * g[P.CY] * 0.42) * ax(Vector3.RIGHT, g[P.CP] * 0.42) * ax(Vector3.BACK, s * g[P.CR] * 0.42); var qc := qp * ax(Vector3.UP, s * g[P.CY]) * ax(Vector3.RIGHT, g[P.CP]) * ax(Vector3.BACK, s * g[P.CR])
	var hip := t * g[P.HT] + u * g[P.HU] + n * g[P.HN]; var fr := 1.0 if s > 0.0 else -1.0; var DY := q * Vector3.UP
	# ---- feet
	for i in 2:
		var l := _legs[i]; var kk := i * 4; var m := fr if i == 0 else -fr; l.m = m; l.o = THIGH_L if m > 0.0 else THIGH_R; l.w = free[i]; l.lift = g[P.FL + kk]; l.kn = g[P.FKN + i]; var si := 0 if m > 0.0 else 1; l.has = l.w < 1.0
		if l.has:
			var x := -s * g[P.FT + kk]; var z := g[P.FN + kk]; var e := 0.06; var up := Vector3(0, 1, -(S.deck_y(0, z + e) - S.deck_y(0, z - e)) / (2.0 * e)).normalized(); var y := S.stand_y(x * 0.8, z) + 0.001; var ya := deg_to_rad(g[P.FY + kk])
			var qf := bq * look_q(Vector3(-s * cos(ya), 0, sin(ya)), up); var so := bp + bq * Vector3(x, y + flex * z * z, z); l.flat = qf * foot_fix[si]; l.a1 = so + l.flat * (rest[l.o + 2] - sole[si]); l.q1 = l.flat
			if absf(l.lift) > 0.5: var bw := so + l.flat * (ball[si] - sole[si]); l.q1 = qf * ax(Vector3.RIGHT, l.lift) * foot_fix[si]; l.a1 = bw + l.q1 * (rest[l.o + 2] - ball[si])
			if i == 1 and pivot > 0.05: var bw2 := so + l.flat * (ball[si] - sole[si]); l.q1 = bq * Quaternion(Vector3.UP, deg_to_rad(s * pivot)) * bq.inverse() * l.q1; l.a1 = bw2 + l.q1 * (rest[l.o + 2] - ball[si])
	# ---- hand contact points
	for i in 2:
		var a := _arms[i]; var G := grips[i]; var m := fr if i == 0 else -fr; a.m = m; a.o = CLAV_L if m > 0.0 else CLAV_R; a.w = 0.0; var si := 0 if m > 0.0 else 1; var b := hand_back[si]
		if G and G.w > 0.0:
			a.w = G.w; var dir: Vector3; var palm: Vector3; var at: Vector3
			if G.free_point: at = G.pos; dir = G.a.normalized(); palm = (G.palm - dir * G.palm.dot(dir)).normalized(); a.t = at
			else:
				var sd := G.side; var r := S.rail_point(G.z, sd); var be := deg_to_rad(G.beta); var O := bq * Vector3(sd, 0, 0); var N := bq * Vector3.UP; r.x -= sd * G.inn; at = bp + bq * r
				dir = -O * sin(be) - N * cos(be); palm = -O * cos(be) + N * sin(be); a.t = at - palm * 0.017 - dir * palm_len
			a.qh = Basis(dir, -palm, dir.cross(-palm)).get_rotation_quaternion() * _rh[si]
	# ---- move the hips until legs and gripping arms can reach. A water contact does not pull him: it lets go.
	var ps: Vector3; var pc: Vector3; var pn: Vector3
	for it in 6:
		_keep_out(hip, qp)
		for l in _legs:
			if l.w < 1.0:
				var h := _hip_at(l.o, hip, qp); var d := _target(l, hip, qp, u) - h; var D := d.length()
				if D > leg: hip += d * ((D - leg) / D * (1.0 - l.w))
				elif D < 0.27: hip += d * ((D - 0.27) / D * (1.0 - l.w))
		ps = hip + qp * (rest[SPINE] - rest[PELVIS]); pc = ps + qs * (rest[CHEST] - rest[SPINE]); pn = pc + qc * (rest[NECK] - rest[CHEST])
		for i in 2:
			var a := _arms[i]; var kk := P.FX if i == 0 else P.RX; var sh0 := rest[a.o + 1] - rest[a.o]; var want := qc * Vector3(a.m * g[kk], g[kk + 1], g[kk + 2]); a.cj = pc + qc * (rest[a.o] - rest[CHEST]); var s0 := a.cj + qc * sh0; a.free_t = s0 + want; var G := grips[i]
			if G and G.free_point and a.w > 0.0:
				if it == 0: G.reach += (smoothstep(arm + 0.30, arm + 0.02, a.t.distance_to(s0)) - G.reach) * (1.0 - exp(-dt * 12.0))
				a.w = G.w * G.reach
			a.tgt = a.free_t.lerp(a.t, a.w) if a.w > 0.0 else a.free_t
			if i == 0 and aim_w > 0.0: a.tgt = _aim_to(qc, a.m, s0, a.tgt, it, arm * 0.965)
			var v := qc.inverse() * (a.tgt - s0); var el := atan2(v.y + 0.12, sqrt(v.x * v.x + v.z * v.z) + 0.1); var fw := v.z - 0.12   # the collar bone follows a high or far hand
			a.qc = qc * Quaternion(Vector3.UP, -a.m * clampf(fw * 0.75, -0.3, 0.42)) * Quaternion(Vector3.BACK, a.m * clampf(el * 0.42, -0.16, 0.5)); a.sh = a.cj + a.qc * sh0; a.free_t = a.sh + want; a.tgt = a.free_t.lerp(a.t, a.w) if a.w > 0.0 else a.free_t
			if i == 0 and aim_w > 0.0: a.tgt = _aim_to(qc, a.m, a.sh, a.tgt, 9, arm * 0.965 - aim_kick) + qc * Vector3(0, aim_kick * 0.5 * aim_w, 0)
			if G and a.w > 0.0:
				var d := a.t - a.sh; var D := d.length()
				if G.free_point:
					if it < 3: var e2 := minf(D - arm + 0.02, 0.045); if e2 > 0.0 and D < arm + 0.4: hip += d * (e2 / D * a.w * a.w)
				elif it < 5: d = a.tgt - a.sh; D = d.length(); if D > arm: hip += d * ((D - arm) / D * a.w * a.w * 0.8)
	_keep_out(hip, qp); var Q := bq_out; var p := bp_out
	Q[PELVIS] = qp; p[PELVIS] = hip; Q[SPINE] = qs; p[SPINE] = ps; Q[CHEST] = qc; p[CHEST] = pc; p[NECK] = pn
	# ---- head: look at the target, inside human limits
	var hy := deg_to_rad(s * g[P.HDY]); var hp := deg_to_rad(g[P.HDP])
	if look != Vector3.ZERO: var v := qc.inverse() * look; var a := atan2(v.x, v.z); var b := atan2(v.y, sqrt(v.x * v.x + v.z * v.z)); hy += clampf(a, -1.35, 1.35) * smoothstep(2.9, 2.2, absf(a)) * look_w; hp += clampf(-b, -1.0, 0.8) * look_w
	head += (Vector2(hy, hp) - head) * (1.0 - exp(-dt * 11.0)); hy = clampf(head.x, -1.35, 1.35); hp = clampf(head.y, -1.05, 0.85)
	Q[NECK] = qc * Quaternion(Vector3.UP, hy * 0.42) * Quaternion(Vector3.RIGHT, hp * 0.42); Q[HEAD] = qc * Quaternion(Vector3.UP, hy) * Quaternion(Vector3.RIGHT, hp)
	if level > 0.01:
		var hz := Q[HEAD] * Vector3.BACK; var flat_ := 1.0 - hz.y * hz.y; var wu := Vector3.UP - hz * hz.y
		if flat_ > 0.02: var an := clampf((Q[HEAD] * Vector3.UP).signed_angle_to(wu.normalized(), hz), -0.65, 0.65) * level * flat_; Q[HEAD] = Quaternion(hz, an) * Q[HEAD]; Q[NECK] = Quaternion(hz, an * 0.45) * Q[NECK]
	p[HEAD] = pn + Q[NECK] * (rest[HEAD] - rest[NECK])
	# ---- legs
	for i in 2:
		var l := _legs[i]; var o := l.o; var si := 0 if l.m > 0.0 else 1; var h := _hip_at(o, hip, qp); var pf := qp * Vector3.BACK; var ff := (l.q1 * foot_fix[si].inverse()) * Vector3.BACK if l.has else pf
		_ik2(h, _target(l, hip, qp, u), l_th, l_sh, ff * (0.75 * (1.0 - l.w)) + pf * (0.45 + 0.6 * l.w) + n * (l.kn * (1.0 - l.w)) + qp * Vector3(l.m * (0.12 + (0.75 - 0.2 * knee_up) * path_w[i] * l.w), 0.85 * knee_up * path_w[i] * l.w, 0.45 * knee_up * path_w[i] * l.w), i, 20.0)
		_knee_beside_trunk(h, l, ps, pn, qp)
		_knee_over_deck(h, i)
		var N := (_im - h).cross(_ik)
		Q[o] = plane_q(_im - h, N) * _rt[si]; Q[o + 1] = plane_q(_ie - _im, N) * _rs[si]; p[o] = h; p[o + 1] = _im; p[o + 2] = _ie
		var qf := l.q1; var bend := -l.lift
		if l.w > 0.0: var tp := g[P.FPT + i * 4]; var qfree := Q[o + 1] * ax(Vector3.RIGHT, tp); qf = l.q1.slerp(qfree, l.w) if l.has else qfree; bend = lerpf(bend, tp * 0.35, l.w)
		Q[o + 2] = qf; Q[o + 3] = qf * foot_fix[si].inverse() * ax(Vector3.RIGHT, bend) * foot_fix[si]; p[o + 3] = p[o + 2] + qf * (rest[o + 3] - rest[o + 2])
	# ---- arms
	for i in 2:
		var a := _arms[i]; var o := a.o; var m := a.m; var si := 0 if m > 0.0 else 1; var kk := P.FX if i == 0 else P.RX; var hl := q.inverse() * a.tgt
		if _hand[i] != Vector3.INF: hl += q.inverse() * (bq * Vector3(0, _hpush[i], 0)); hl = _hand[i] + (hl - _hand[i]).limit_length(maxf(HAND_SPEED * dt, 0.004)); a.tgt = q * hl
		_hand[i] = q.inverse() * (a.sh + (a.tgt - a.sh).limit_length(arm * 1.02)); var hint := Vector3(m * g[kk + 3], g[kk + 4], g[kk + 5]); if i == 0 and aim_w > 0.0: hint = hint.normalized().lerp(Vector3(m * 0.62, -0.78, 0.0), aim_w)
		_ik2(a.sh, a.tgt, l_up, l_fo, qc * hint, 2 + i, 26.0); var N := (_im - a.sh).cross(_ik)
		Q[o] = a.qc; p[o] = a.cj; Q[o + 1] = plane_q(_im - a.sh, N) * _ru[si]; Q[o + 2] = plane_q(_ie - _im, N) * _rf[si]; p[o + 1] = a.sh; p[o + 2] = _im
		var qh := Q[o + 2] * ax(_fd[si], m * g[kk + 6]) * ax(Vector3.BACK, -m * g[kk + 7]); var cu := g[kk + 8]
		if a.w > 0.0: qh = qh.slerp(a.qh, a.w); cu = lerpf(cu, grips[i].curl, a.w)
		if i == 0 and aim_w > 0.0:       # the hand goes on in the line of the forearm, its back up and a little out; the shot throws it up
			var dr := Q[o + 2] * _fd[si]; var ae := minf(_aim.y + _aim_up, 1.4); var bk := qc * Quaternion(_aim_v(Vector2(_aim.x, ae), m), -0.35 * m) * qc.inverse() * qc * Vector3(-sin(_aim.x) * sin(ae) * m, cos(ae), -cos(_aim.x) * sin(ae)); bk = (bk - dr * bk.dot(dr)).normalized(); var d2 := (dr + bk * (0.05 + aim_kick * 4.0)).normalized(); bk = (bk - d2 * bk.dot(d2)).normalized(); qh = qh.slerp(Basis(d2, bk, d2.cross(bk)).get_rotation_quaternion() * _rh[si], aim_w); cu = lerpf(cu, 40.0, aim_w)
		Q[o + 3] = Q[o + 2] * Quaternion.IDENTITY.slerp(twist_of(Q[o + 2].inverse() * qh, _fd[si]), 0.8); p[o + 3] = _im; Q[o + 4] = qh; p[o + 4] = _ie; curl[si] = cu; grip_w[si] = a.w; Q[o + 5] = qh; p[o + 5] = _ie + qh * (rest[o + 5] - rest[o + 4]); Q[o + 6] = qh; p[o + 6] = _ie + qh * (rest[o + 6] - rest[o + 4])
		# hands and fingers stay above the deck (not when they hold the rail)
		var low := -0.02
		if a.w < 0.3 or grips[i].free_point:
			var bi := bq.inverse()
			for e: Array in [[4, 0.020], [6, 0.014]]:
				var hb := bi * (p[o + e[0]] - bp); var hz := clampf(hb.z / S.HALF, -1.0, 1.0)
				if absf(hb.z) < S.HALF and hb.y > -0.09: low = maxf(low, (S.deck_y(hb.x, hb.z) + float(e[1]) - hb.y) * (1.0 - smoothstep(S.half_width(hz) - 0.01, S.half_width(hz) + 0.03, absf(hb.x))))
		_hpush[i] = clampf(_hpush[i] + clampf(low, -0.6 * dt, 0.02), 0.0, 0.16)
		var G := grips[i]; errs[i] = maxf(0.0, a.t.distance_to(a.sh) - arm) * smoothstep(0.6, 1.0, a.w) if a.w > 0.6 and not G.free_point else 0.0

## The way of the aiming arm, inside the limits of a shoulder: from 48 degrees across the chest to 118 degrees out and back. It goes over a thigh, a knee or the belly that is in the way.
## Between the riding pose and the aim the hand goes round the body on an arc, not straight through it.
func _aim_to(qc: Quaternion, m: float, sh: Vector3, free_: Vector3, it: int, l: float) -> Vector3:
	if it == 0:
		var v := qc.inverse() * aim; var y := atan2(v.x * m, v.z); var e := asin(clampf(v.y, -1.0, 1.0))
		if _aim == Vector2.INF: var h := qc.inverse() * (bp_out[HAND_L if m > 0.0 else HAND_R] - bp_out[UP_L if m > 0.0 else UP_R]).normalized(); _aim = Vector2(clampf(atan2(h.x * m, h.z), -0.84, 2.06), asin(clampf(h.y, -1.0, 1.0)))
		if y < (-2.18 if _aim.x > 0.6 else -2.88): y += TAU       # behind him: the nearer end of what the arm can do, and it stays on its side
		aim_err = rad_to_deg((qc.inverse() * aim).angle_to(_aim_v(_aim, m))); y = clampf(y, -0.84, 2.06); e = clampf(e, -1.0, 1.3) * lerpf(1.0, 0.8, smoothstep(0.0, -0.84, y))
		var k := 1.0 - exp(-dt * 26.0); var go := ((Vector2(y, e) - _aim) * k).limit_length(13.0 * dt); _aim += go; go *= 0.05 / maxf(dt, 1e-3)       # a shoulder turns with at most 13 rad/s; `go` = where the arm is in 0.05 s
		var up := 0.0
		var sag := qc * Vector3(m * 0.045, -0.055, 0.0); var at := _mix(qc, m, sh, free_)
		while up < 1.2 and not (_aim_clear(sh, qc * _aim_v(at + Vector2(0, up), m), sag) and (go.length() < 0.05 or _aim_clear(sh, qc * _aim_v(at + go + Vector2(0, up), m), sag))): up += 0.07
		_aim_up += clampf(up - _aim_up, -2.5 * dt, 13.0 * dt); aim_note = up
	return sh + qc * _aim_v(_mix(qc, m, sh, free_) + Vector2(0, _aim_up * minf(aim_w * 4.0, 1.0)), m) * lerpf(minf((free_ - sh).length(), arm), l, aim_w)
func _mix(qc: Quaternion, m: float, sh: Vector3, free_: Vector3) -> Vector2:
	if aim_w >= 1.0: return _aim
	var h := qc.inverse() * (free_ - sh).normalized(); var y := atan2(h.x * m, h.z); if y < -2.2: y += TAU
	return Vector2(y, asin(clampf(h.y, -1.0, 1.0))).lerp(_aim, aim_w)
func _aim_v(a: Vector2, m: float) -> Vector3: var e := minf(a.y, 1.4); return Vector3(sin(a.x) * cos(e) * m, sin(e), cos(a.x) * cos(e))
func _aim_clear(sh: Vector3, d: Vector3, sag: Vector3) -> bool:       # sag: the elbow hangs a little under the straight line
	var a := sh + d * 0.25 + sag; var b := sh + d * 0.71
	for i in 2:
		var o := THIGH_L + i * 4; var c := Geometry3D.get_closest_points_between_segments(a, b, bp_out[o], bp_out[o + 1]); if c[0].distance_to(c[1]) < 0.150: return false
		c = Geometry3D.get_closest_points_between_segments(a, b, bp_out[o + 1], bp_out[o + 2]); if c[0].distance_to(c[1]) < 0.125: return false
	var f := Geometry3D.get_closest_points_between_segments(sh + d * 0.34, b, bp_out[FORE_R], bp_out[HAND_R]); if f[0].distance_to(f[1]) < 0.125: return false
	var t := Geometry3D.get_closest_points_between_segments(sh + d * 0.34, b, bp_out[SPINE], bp_out[CHEST]); return t[0].distance_to(t[1]) > 0.185

## Deep crouch: the thigh lies beside the belly, never in it. The knee turns outward about the line hip-ankle, only as far as needed.
var trunk_gap := 9.0                    ## smallest distance thigh to spine of this picture, for the check
const TRUNK := 0.165
func _thigh_gap(h: Vector3, k: Vector3, a: Vector3, b: Vector3) -> float:
	var g := 9.0
	for t: float in [0.55, 0.75, 0.95]: var p := h + (k - h) * t; g = minf(g, p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b)))
	return g
func _knee_beside_trunk(h: Vector3, l: Limb, ps: Vector3, pn: Vector3, qp: Quaternion) -> void:
	if l == _legs[0]: trunk_gap = 9.0
	var k := (1.0 - l.w) * guard; var a := ps.lerp(pn, 0.10); var b := ps.lerp(pn, 0.80); var g := _thigh_gap(h, _im, a, b)
	if g < TRUNK and k > 0.0:
		var d := (_ie - h).normalized(); var c := h + d * (_im - h).dot(d); var r := (_im - c).length(); var out := qp * Vector3(l.m, 0, 0); var sg := 1.0 if d.cross(_ik).dot(out) > 0.0 else -1.0; var best := 0.0; var last := g
		for n in range(1, 13):
			var g2 := _thigh_gap(h, c + _ik.rotated(d, sg * n * 0.075) * r, a, b)
			if g2 >= TRUNK: best = (n - 1 + (TRUNK - last) / maxf(g2 - last, 1e-4)) * 0.075; break
			if g2 > last + 1e-4: best = n * 0.075
			else: break
			last = g2
		_ik = _ik.rotated(d, sg * best * k); _im = c + _ik * r; g = _thigh_gap(h, _im, a, b)
	trunk_gap = minf(trunk_gap, g)

## The knee turns about the line hip-ankle as far as needed, so that it stays above the deck. Exact, no memory needed.
func _knee_over_deck(h: Vector3, i: int) -> void:
	var t := clampf(_knee_turn(h), -32.0 * dt, 32.0 * dt)
	if absf(t) < 1e-4: return
	var d := (_ie - h).normalized(); var c := h + d * (_im - h).dot(d); var r := (_im - c).length(); _ik = _ik.rotated(d, t); _im = c + _ik * r; _mem[i] = q.inverse() * _ik       # the bend memory learns it, so the knee stays on this side
func _knee_turn(h: Vector3) -> float:
	var d := (_ie - h).normalized(); var c := h + d * (_im - h).dot(d); var r := (_im - c).length(); var kb := bq.inverse() * (_im - bp); var z := clampf(kb.z / S.HALF, -1.0, 1.0)
	if r < 0.01 or absf(kb.z) > S.HALF + 0.12 or kb.y < -0.50: return 0.0
	var on := (1.0 - smoothstep(S.half_width(z) + lerpf(0.02, 0.05, guard), S.half_width(z) + lerpf(0.13, 0.32, guard), absf(kb.x))) * smoothstep(lerpf(-0.22, -0.50, guard), lerpf(-0.10, -0.30, guard), kb.y) * (1.0 - smoothstep(S.HALF, S.HALF + 0.12, absf(kb.z))); var need := S.deck_y(kb.x, kb.z) + lerpf(0.034, 0.072, guard); var lack := (need - kb.y) * on
	if lack <= 0.0: return 0.0
	var up := bq * Vector3.UP; var k := (_im - c) / r; var k2 := d.cross(k); var A := k.dot(up); var B := k2.dot(up); var R := sqrt(A * A + B * B); if R < 1e-3: return 0.0
	var ph := atan2(B, A); var th := acos(clampf((r * A + lack) / (r * R), -1.0, 1.0)); var a1 := ph - th; var a2 := ph + th; var t := a1 if absf(wrapf(a1, -PI, PI)) < absf(wrapf(a2, -PI, PI)) else a2
	return wrapf(t, -PI, PI)

## A free foot stays on its side of the board until it has left the outline. The side is remembered, so the way is smooth and never goes through.
var _side := PackedFloat32Array([1, 1])
func _keep_out(hip: Vector3, qp: Quaternion) -> void:
	var u := qp * Vector3.UP; var bi := bq.inverse()
	for i in 2:
		var l := _legs[i]; _push[i] = Vector3.ZERO
		if l.w <= 0.0: _side[i] = 1.0; continue
		var b := bi * (_target(l, hip, qp, u) - bp); var s := clampf(b.z / S.HALF, -1.0, 1.0); var out := maxf(absf(b.x) - S.half_width(s), absf(b.z) - S.HALF); var on := 1.0 - smoothstep(0.03, 0.15, out)
		if out > 0.0 and b.y < S.bottom_y(s) - 0.22: _side[i] = -1.0        # it hangs beside the board, far below it: he sits
		elif out > 0.0 and b.y > S.deck_y(b.x, b.z) - (0.02 if path_w[i] > 0.0 else 0.12): _side[i] = 1.0       # beside the board and above it: it may come in over the rail
		if on <= 0.0: _side[i] = 1.0 if b.y > S.deck_y(b.x, b.z) - 0.02 else -1.0; continue
		var need := S.deck_y(b.x, b.z) + lerpf(0.074, 0.112, smoothstep(0.0, 0.35, l.w)) - b.y if _side[i] > 0.0 else b.y - S.bottom_y(s) + 0.08
		if need > 0.0: _push[i] = bq * Vector3(0, need * on * _side[i], 0)
func _target(l: Limb, hip: Vector3, qp: Quaternion, u: Vector3) -> Vector3:
	var i := 0 if l == _legs[0] else 1
	if l.w <= 0.0: return l.a1
	return _target0(l, i, hip, qp, u) + _push[i]
func _target0(l: Limb, i: int, hip: Vector3, qp: Quaternion, u: Vector3) -> Vector3:
	var kk := i * 4; var f := hip + qp * Vector3(l.m * pose[P.FPX + kk], pose[P.FPY + kk], pose[P.FPZ + kk])
	if path_w[i] > 0.0: f = f.lerp(path_p[i], path_w[i]); return f if l.w >= 1.0 else l.a1.lerp(f, l.w)
	if l.w >= 1.0: return f
	return l.a1.lerp(f, l.w) - u * (0.95 * l.w * (1.0 - l.w) * clampf((f.distance_to(l.a1) - 0.5) / 0.6, 0.0, 1.0))   # a long way back goes in an arc under the hips

## Wrist place that fits the grip, for a board that hangs in the hand.
func held_wrist(G: Grip) -> Vector3:
	var be := deg_to_rad(G.beta); var O := bq * Vector3(G.side, 0, 0); var N := bq * Vector3.UP; return bp + bq * S.rail_point(G.z, G.side) - (-O * cos(be) + N * sin(be)) * 0.017 - (-O * sin(be) - N * cos(be)) * palm_len

## Bones from the 17 points of the ragdoll. See ragdoll.gd for the order. `org` is subtracted.
func from_points(R: PackedVector3Array, org: Vector3) -> void:
	var Q := bq_out; var p := bp_out; var pel := R[0] - org; var nek := R[1] - org; var up := (nek - pel).normalized(); var x := (R[9] - R[10]).normalized(); var y := (up - x * up.dot(x)).normalized(); var qp := Basis(x, y, x.cross(y)).get_rotation_quaternion()
	x = (R[3] - R[4]).normalized(); x = (x - up * x.dot(up)).normalized(); var qc := Basis(x, up, x.cross(up)).get_rotation_quaternion()
	Q[PELVIS] = qp; p[PELVIS] = pel; Q[SPINE] = qp.slerp(qc, 0.42); p[SPINE] = pel + qp * (rest[SPINE] - rest[PELVIS]); Q[CHEST] = qc; p[CHEST] = p[SPINE] + Q[SPINE] * (rest[CHEST] - rest[SPINE]); p[NECK] = p[CHEST] + qc * (rest[NECK] - rest[CHEST])
	var hu := (R[2] - R[1]).normalized(); var cz := qc * Vector3.BACK; var z := (cz - hu * cz.dot(hu)).normalized(); var qh := Basis(hu.cross(z), hu, z).get_rotation_quaternion(); Q[HEAD] = qh; Q[NECK] = qc.slerp(qh, 0.45); p[HEAD] = p[NECK] + Q[NECK] * (rest[HEAD] - rest[NECK])
	for i in 2:
		var o := THIGH_L + i * 4; var f := qp * Vector3.BACK; var h0 := pel + qp * (rest[o] - rest[PELVIS]); var k2 := h0 + (R[11 + i] - org - h0).normalized() * l_th; var a2 := k2 + (R[13 + i] - org - k2).normalized() * l_sh; var axis := (a2 - h0).normalized(); var kd := (k2 - h0) - axis * (k2 - h0).dot(axis); var l := kd.length()
		kd = kd / l if l > 0.03 else f
		if kd.dot(f) < -0.2 and l < 0.12: kd = f
		var N := (k2 - h0).cross(kd); if N.length() < 0.02: N = (k2 - h0).cross(f)
		Q[o] = plane_q(k2 - h0, N) * _rt[i]; Q[o + 1] = plane_q(a2 - k2, N) * _rs[i]; p[o] = h0; p[o + 1] = k2; p[o + 2] = a2; Q[o + 2] = Q[o + 1] * Quaternion(Vector3.RIGHT, 0.55); Q[o + 3] = Q[o + 2] * Quaternion(Vector3.RIGHT, 0.2); p[o + 3] = a2 + Q[o + 2] * (rest[o + 3] - rest[o + 2])
	for i in 2:
		var o := CLAV_L + i * 7; var bk := qc * Vector3(0, -0.5, -0.85); Q[o] = qc; p[o] = p[CHEST] + qc * (rest[o] - rest[CHEST]); var s2 := p[o] + qc * (rest[o + 1] - rest[o]); var e2 := s2 + (R[5 + i] - org - s2).normalized() * l_up; var w2 := e2 + (R[7 + i] - org - e2).normalized() * l_fo
		var axis := (w2 - s2).normalized(); var kd := (e2 - s2) - axis * (e2 - s2).dot(axis); var l := kd.length(); kd = kd / l if l > 0.03 else bk; var N := (e2 - s2).cross(kd); if N.length() < 0.02: N = (e2 - s2).cross(bk)
		Q[o + 1] = plane_q(e2 - s2, N) * _ru[i]; Q[o + 2] = plane_q(w2 - e2, N) * _rf[i]; p[o + 1] = s2; p[o + 2] = e2; Q[o + 3] = Q[o + 2]; p[o + 3] = e2; Q[o + 4] = Q[o + 2]; p[o + 4] = w2; Q[o + 5] = Q[o + 4]; p[o + 5] = w2 + Q[o + 4] * (rest[o + 5] - rest[o + 4]); Q[o + 6] = Q[o + 5]; p[o + 6] = w2 + Q[o + 4] * (rest[o + 6] - rest[o + 4]); curl[i] = 30.0; grip_w[i] = 0.0
