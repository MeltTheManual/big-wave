extends RefCounted
## Wipeout, ported from ragdoll.js: 17 points joined by rods (Verlet) and a floating board. World coordinates.
## Points: 0 pelvis, 1 neck, 2 head top, 3/4 shoulders L/R, 5/6 elbows, 7/8 wrists, 9/10 hips, 11/12 knees, 13/14 ankles, 15/16 toes
const R := preload("res://surfer/rig.gd")
const Board := preload("res://surfer/board_shape.gd")
const Water := preload("res://surfer/water.gd")
const MAP := [R.PELVIS, R.NECK, R.HEAD, R.UP_L, R.UP_R, R.FORE_L, R.FORE_R, R.HAND_L, R.HAND_R, R.THIGH_L, R.THIGH_R, R.SHIN_L, R.SHIN_R, R.FOOT_L, R.FOOT_R, R.TOE_L, R.TOE_R]
const REL := [0, 1, 1, 2, 3, 5, 4, 6, 5, 7, 6, 8, 9, 11, 10, 12, 11, 13, 12, 14, 13, 15, 14, 16, 0, 9, 0, 10, 9, 10, 1, 3, 1, 4, 3, 4, 0, 3, 0, 4, 9, 3, 10, 4, 9, 4, 10, 3, 1, 9, 1, 10, 2, 3, 2, 4]
const MIN := [9, 13, 0.34, 10, 14, 0.34, 3, 7, 0.24, 4, 8, 0.24, 11, 12, 0.14, 13, 14, 0.12, 1, 11, 0.42, 1, 12, 0.42, 0, 7, 0.20, 0, 8, 0.20, 2, 7, 0.17, 2, 8, 0.17, 11, 3, 0.30, 12, 4, 0.30, 2, 13, 0.62, 2, 14, 0.62, 1, 13, 0.55, 1, 14, 0.55, 2, 11, 0.36, 2, 12, 0.36]
const MASS := [3.0, 3.0, 1.4, 1.6, 1.6, 0.8, 0.8, 0.5, 0.5, 1.8, 1.8, 1.2, 1.2, 0.7, 0.7, 0.3, 0.3]
const RAD := [0.13, 0.12, 0.12, 0.09, 0.09, 0.05, 0.05, 0.05, 0.05, 0.12, 0.12, 0.07, 0.07, 0.05, 0.05, 0.03, 0.03]
const HEAD_TOP := Vector3(0, 0.130, 0.030)
const LEASH := 1.65
var x := PackedVector3Array(); var v := PackedVector3Array(); var on := false; var t := 0.0
var bp := Vector3.ZERO; var bv := Vector3.ZERO; var bq := Quaternion.IDENTITY; var bw := Vector3.ZERO
var _side := 1.0; var _th := 0.0; var _ax := Vector3.RIGHT; var _b0 := Basis.IDENTITY; var _face := Basis.IDENTITY; var _tor := PackedVector3Array()
var hit := 0.0; var white := 0.0; var depth := 0.0; var hold := 0.0        ## seconds since he hit the water, white water 0..1, how deep, 0..1 he holds his board
var _rod_l := PackedFloat32Array(); var _rod_s := PackedFloat32Array(); var _rest := PackedFloat32Array([0, 0]); var _w0 := Water.new(); var _w1 := Water.new(); var _noise := FastNoiseLite.new(); var _seed := 0.0; var _wn := [Vector3.UP, Vector3.UP]; var _wv := [Vector3.ZERO, Vector3.ZERO]

func setup(rig: R) -> void:
	_noise.noise_type = FastNoiseLite.TYPE_PERLIN; _noise.frequency = 1.0; _noise.fractal_type = FastNoiseLite.FRACTAL_NONE; x.resize(17); v.resize(17); var r0 := PackedVector3Array()
	for i in 17: r0.append(rig.rest[MAP[i]] + (HEAD_TOP if i == 2 else Vector3.ZERO))
	for i in [1, 2, 3, 4, 9, 10]: _tor.append(r0[i] - r0[0])
	for i in range(0, REL.size(), 2): var a: int = REL[i]; var b: int = REL[i + 1]; _rod_l.append(r0[a].distance_to(r0[b])); _rod_s.append(0.5 if (a == 2 or b == 2) and a != 1 and b != 1 else 1.0)
func _nz(a: float, b: float) -> float: return _noise.get_noise_2d(a, b) * 1.6

func _water(w: Water, p: Vector3, slot: int) -> void:
	if not Water.ready(): w.pos = Vector3(p.x, 0, p.z); return
	_rest[slot] = Water.rest_of(p.x, p.z, _rest[slot]); w.eval(p.x, _rest[slot]); _wn[slot] = Vector3(w.n.x, 0.3, w.n.z).normalized() if w.n.y < 0.15 else w.n; var l := w.vel.length(); var q := w.vel * minf(1.0, 13.0 / (l + 1e-3)); q.y = minf(q.y, 4.5); _wv[slot] = q

func start(p: PackedVector3Array, q: Array[Quaternion], org: Vector3, last: PackedVector3Array, last_org: Vector3, dt: float, vel: Vector3, board_p: Vector3, board_q: Quaternion, rest: float, seed_: int) -> void:
	on = true; t = 0.0; hold = 0.0; hit = -1.0; white = 0.0; _seed = seed_; _rest[0] = rest; _rest[1] = rest
	var f := Vector3(vel.x, 0.001, vel.z).normalized(); var sp := minf(vel.length(), 16.0); var sd := 1.0 if seed_ % 2 else -1.0; var side := Vector3.UP.cross(f)
	for i in 17:
		var o := q[R.HEAD] * HEAD_TOP if i == 2 else Vector3.ZERO; x[i] = org + p[MAP[i]] + o; var r := (x[i] - (last_org + last[MAP[i]] + o)) / maxf(dt, 1e-3) - vel; v[i] = vel + r * minf(1.0, 7.0 / (r.length() + 1e-3))
	for i in 17: var h := x[i].y - x[13].y; v[i] += f * (1.2 + (h - 0.5) * sp * 0.24) + Vector3(0, 1.9, 0) + side * (sd * (1.6 + h * 1.5))      # over the rail: the upper body goes on, the feet stop
	_side = sd; _th = 0.0; _ax = (Vector3.UP.cross(f) + f * (0.30 * sd)).normalized(); var u0 := (x[1] - x[0]).normalized(); var r0 := x[3] - x[4]; r0 = (r0 - u0 * r0.dot(u0)).normalized(); _b0 = Basis(r0, u0, r0.cross(u0)); _face = Basis(Vector3.UP.cross(f).normalized(), Vector3.UP, f)
	bp = board_p; bq = board_q; bv = vel * 0.75 + Vector3(-side.x * sd * 1.5, 2.2, -side.z * sd * 1.5); bw = f * 4.5 * sd + side * 2.5 + Vector3(0, 1.5 * sd, 0)

func water_at() -> Vector3: return _w0.pos
func water_n() -> Vector3: return _wn[0]
func tail() -> Vector3: return bp + bq * Vector3(0, 0.05, -0.88)

## fall = Sim.rider.fall of the native core: hit (s since he hit the water, -1 = he still flies), depth, white. Recorded rides have none: then the time decides.
func step(dt: float, anchor: Vector3, av: Vector3, fall: Dictionary = {}) -> void:
	if fall.is_empty(): hit = t - 0.15; white = exp(-t * 0.55); depth = 0.0
	else: hit = fall.get("hit", -1.0); white = fall.get("white", 0.0); depth = fall.get("depth", 0.0)
	hold = smoothstep(1.50, 2.10, hit)
	var n := clampi(ceili(dt / (1.0 / 90.0)), 1, 5); var h := dt / n; t += dt; _water(_w0, x[0], 0); _water(_w1, bp, 1); var wp := _w0.pos; var wn: Vector3 = _wn[0]; if not fall.is_empty(): _wv[0] = (_wv[0] as Vector3).lerp(av, 0.88); _wv[1] = (_wv[1] as Vector3).lerp(av, 0.80)      # the core says where the white water carries him
	var wv: Vector3 = _wv[0]; var swirl := 1.6 * white * (0.5 + maxf(_w0.foam, smoothstep(0.7, 1.0, _w0.b))) * (1.0 - hold)
	for s in n:
		var old := x.duplicate(); var tm := t - dt + s * h
		# never lost far under a wave, and never far from the place where the camera looks
		var deep := -(x[0] - wp).dot(wn) - (lerpf(1.9, 0.72, smoothstep(0.6, 2.0, t)) if fall.is_empty() else depth + 0.55); var kick := clampf(minf(deep * 4.0, 7.0) - (v[0] - wv).dot(wn), 0.0, 45.0 * h) if deep > 0.0 and t > 0.4 else 0.0
		var near := 1.5 if fall.is_empty() else lerpf(lerpf(0.9, 0.35, smoothstep(0.0, 0.8, hit)), 0.7, hold); var far := anchor + av * ((s + 1) * h - dt) - x[0]; var fd := far.length(); var to := far / (fd + 1e-3); var pull := clampf(minf((fd - near) * 4.0, 16.0) - (v[0] - av).dot(to), 0.0, 80.0 * h) * smoothstep(0.0, 0.35, tm) if fd > near else 0.0
		var high := (x[0] - wp).dot(wn) + lerpf(0.10, 0.36, smoothstep(0.75, 1.10, hit)); if high > 0.0 and hit > 0.12 and not fall.is_empty(): kick = -clampf(minf(high * 9.0, 9.0) + (v[0] - wv).dot(wn), 0.0, 110.0 * h) * smoothstep(0.12, 0.35, hit)      # the water falls away below him: he goes down with it, he never hangs in the air
		if pull > 0.0: bv += to * pull * 0.8
		for i in 17:
			var vi := v[i] + wn * kick + to * pull; var p := x[i]; var dep := -(p - wp).dot(wn); var r: float = RAD[i]; var sb := clampf((dep + r) / (2.0 * r), 0.0, 1.0); var a := Vector3(0, -9.81, 0)
			if sb > 0.0:
				var nz := Vector3(_nz(tm * 1.7 + i * 0.35, _seed), _nz(tm * 1.5 + i * 0.35, _seed + 9.3) * 0.8, _nz(tm * 1.9 + i * 0.35, _seed + 21.7)); var rise := (1.10 + 0.2 * smoothstep(0.5, 1.6, tm) if i <= 4 else 1.0) + 0.05 * minf(1.0, dep); a.y += 9.81 * rise * sb; var rel := wv + nz * swirl * 1.6 - vi; a += rel * minf((4.0 + 0.8 * rel.length()) * sb, 0.5 / h)
			v[i] = vi + a * h; x[i] = p + v[i] * h
		var up := smoothstep(1.15, 1.6, hit)       # swim up: head to the top, feet down, hands tread the water
		if up > 0.0:
			x[2].y += clampf(-(x[2] - wp).dot(wn) + 0.22, -0.02, 0.05) * up * h * 14.0; x[13].y -= h * 0.9 * up; x[14].y -= h * 0.9 * up; var ax := x[3] - x[4]; var rt := Vector3(ax.x, 0.001, ax.z).normalized(); var fw := rt.cross(Vector3.UP)
			for i in [7, 8]: var m := 1.0 if i == 7 else -1.0; var f := sin(tm * 4.2 + i); var g := x[i - 4] + rt * m * (0.36 + 0.06 * f) + Vector3(0, -0.10 + 0.10 * f, 0) + fw * (0.20 + 0.10 * cos(tm * 4.2 + i)); x[i] += (g - x[i]) * minf(1.0, h * 5.0) * up
			for i in [11, 12]: x[i] += fw * (h * (0.35 + 0.5 * sin(tm * 3.7 + i * 3.14)) * up)
		_tumble(h, fall)
		var fetch := smoothstep(0.85, 1.35, hit)      # the leash pulls the board back to him
		if fetch > 0.0: var fw2 := (x[3] - x[4]).cross(Vector3.UP); fw2 = Vector3(fw2.x, 0, fw2.z).normalized(); bv += (((x[1] + fw2 * 0.45 - bp) * 5.0).limit_length(7.0) + v[0] - bv) * minf(1.0, h * 7.0) * fetch
		if hold > 0.0: _take_board(h, wp, wn)
		for it in 7:
			for k in _rod_l.size(): _rod(REL[k * 2], REL[k * 2 + 1], _rod_l[k], _rod_s[k])
			for k in range(0, MIN.size(), 3): if x[MIN[k]].distance_to(x[MIN[k + 1]]) < MIN[k + 2]: _rod(MIN[k], MIN[k + 1], MIN[k + 2], 0.6)
			_knee(9, 11, 13); _knee(10, 12, 14); _elbow(3, 5, 7); _elbow(4, 6, 8)
		for i in 17: v[i] = ((x[i] - old[i]) / h).limit_length(30.0)
		_board(h)
func _rod(a: int, b: int, L: float, st: float) -> void:
	var d := x[b] - x[a]; var l := maxf(d.length(), 1e-4); var ma: float = 1.0 / MASS[a]; var mb: float = 1.0 / MASS[b]; d *= (l - L) / l * st / (ma + mb); x[a] += d * ma; x[b] -= d * mb
func _knee(hip: int, k: int, a: int) -> void:
	var f := (x[k] - x[hip]).normalized().cross((x[9] - x[10]).normalized()).normalized(); var d := (x[a] - x[k]).dot(f); if d > -0.02: var c := (d + 0.02) * 0.5; x[a] -= f * c * 0.7; x[k] += f * c * 0.3
func _elbow(_s: int, e: int, w: int) -> void:
	var f := (x[3] - x[4]).normalized().cross((x[1] - x[0]).normalized()); var d := (x[w] - x[e]).dot(f); if d < 0.0: var c := -d * 0.35; x[w] += f * c * 0.7; x[e] -= f * c * 0.3
func _board(h: float) -> void:
	var F := Vector3(0, -9.81, 0); var tq := Vector3.ZERO; var up := bq * Vector3.UP; var wp := _w1.pos; var wn: Vector3 = _wn[1]; var wv: Vector3 = _wv[1]
	for f: Vector3 in [Vector3(0, 0.01, 0.75), Vector3(0, 0.01, -0.7), Vector3(0.19, 0.01, 0.05), Vector3(-0.19, 0.01, 0.05)]:
		var r := bq * f; var s := clampf((-(bp + r - wp).dot(wn) + 0.05) / 0.12, 0.0, 1.0); if s <= 0.0: continue
		var rel := wv - bv - bw.cross(r); var g := Vector3(0, 9.81 * 0.62 * s, 0) + rel * 0.95 * s + up * rel.dot(up) * 2.0 * s; F += g; tq += r.cross(g)
	var d := x[14] - tail(); var l := d.length(); if l > LEASH: var u := d / l * minf((l - LEASH) * 60.0, 70.0); F += u; tq += (tail() - bp).cross(u * 0.5)
	bv = (bv + F * h).limit_length(24.0); var qi := bq.inverse(); var tl := qi * tq; var wl := qi * bw + Vector3(tl.x / 0.30, tl.y / 0.32, tl.z / 0.05) * h; wl *= exp(-h * (0.9 + 1.2 * clampf(-(bp - wp).dot(wn) + 0.3, 0.0, 1.0))); bw = bq * wl.clamp(Vector3.ONE * -11.0, Vector3.ONE * 11.0); bp += bv * h; var an := bw.length() * h
	if an > 1e-6: bq = (Quaternion(bw.normalized(), an) * bq).normalized()
## The end of a fall: the board comes to him on the leash, he lays both forearms over it and rests, head and shoulders out of the water.
func _take_board(h: float, wp: Vector3, wn: Vector3) -> void:
	var rt := x[3] - x[4]; rt = Vector3(rt.x, 0.0, rt.z).normalized(); var fw := rt.cross(Vector3.UP); var top := x[1] - wn * (x[1] - wp).dot(wn); var want := top + fw * 0.36 + wn * 0.06; var k := hold * (1.0 - exp(-h * 11.0))
	bv += (((want - bp) * 7.0).limit_length(7.0) - (bv - v[0])) * minf(1.0, h * 9.0) * hold; bw *= exp(-h * 14.0 * hold); var flat := Basis(-fw, wn, (-fw).cross(wn)).orthonormalized().get_rotation_quaternion(); bq = bq.slerp(flat, k)
	var lift := ((top + wn * 0.20 - x[1]) * k).limit_length(1.6 * h); for i in [1, 2, 3, 4]: x[i] += lift
	for i in [7, 8]: var m := 1.0 if i == 7 else -1.0; x[i] += ((bp + rt * m * 0.20 + fw * 0.10 + wn * 0.085 - x[i]) * minf(1.0, k * 1.4)).limit_length(3.0 * h)
	for i in [5, 6]: var m := 1.0 if i == 5 else -1.0; x[i] += ((bp + rt * m * 0.30 - fw * 0.14 + wn * 0.075 - x[i]) * k).limit_length(3.0 * h)
	x[0] += ((top - fw * 0.16 - wn * 0.42 - x[0]) * k * 0.6).limit_length(1.6 * h)
## The body in the fall, as real ones do it: thrown over the board, one full turn that is quick when the head is down (about 0.25 s), one arm flies out,
## the other covers the head, long legs that trail and scissor. After the turn he looks up and swims.
func _tumble(h: float, fall: Dictionary) -> void:
	var on_ := 1.0 - smoothstep(1.25, 1.7, hit)
	if on_ <= 0.0: return
	if fall.has("spin") and hit >= 0.0: _th = maxf(_th, float(fall.spin))       # the core counts from the hit; he has already begun to turn in the air
	elif hit < 0.0: _th = minf(_th + 2.4 * h, 1.3)
	else: var s := clampf(hit / 1.10, 0.0, 1.0); _th = maxf(_th, TAU * (s - 0.62 / TAU * sin(TAU * s)))
	var up_ := smoothstep(0.80, 1.20, hit); var B := (Basis(_ax, _th) * _b0).orthonormalized(); B = Basis(B.get_rotation_quaternion().slerp(_face.get_rotation_quaternion(), up_)); var kt := (1.0 - exp(-h * 16.0)) * on_ * smoothstep(0.0, 0.12, t); var I := [1, 2, 3, 4, 9, 10]
	for k in 6: x[I[k]] += ((x[0] + B * _tor[k] - x[I[k]]) * kt).limit_length(9.0 * h)
	var ka := (1.0 - exp(-h * 9.0)) * on_ * smoothstep(0.02, 0.15, t); var kl := (1.0 - exp(-h * 7.0)) * on_ * (1.0 - up_ * 0.5); var hc := x[1].lerp(x[2], 0.7); var cover := smoothstep(0.35, 0.60, hit)
	for m: float in [1.0, -1.0]:
		var a := 0 if m > 0.0 else 1; var lead := (1.0 - cover) if m == _side else 0.0; var sh := x[3 + a]; var e := sh + B * Vector3(m * 0.13, 0.20, 0.16); var w := hc + B * Vector3(m * 0.06, 0.10, 0.15)
		e = e.lerp(sh + B * Vector3(m * 0.25, 0.10 + 0.08 * sin(t * 8.0), 0.03), lead); w = w.lerp(sh + B * Vector3(m * 0.45, 0.28 + 0.16 * sin(t * 8.0 + 0.6), 0.10 * cos(t * 7.0)), lead)
		x[5 + a] += ((e - x[5 + a]) * ka).limit_length(9.0 * h); x[7 + a] += ((w - x[7 + a]) * ka).limit_length(10.0 * h)
		var hp := x[9 + a]; var ph := sin(t * 6.5 + (0.0 if a == 0 else PI)); x[11 + a] += ((hp + B * Vector3(m * 0.11, -0.385, 0.10 + 0.17 * ph) - x[11 + a]) * kl).limit_length(9.0 * h); x[13 + a] += ((hp + B * Vector3(m * 0.18, -0.76, -0.13 + 0.24 * ph) - x[13 + a]) * kl).limit_length(9.0 * h)
