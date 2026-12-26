class_name Giant extends Node3D
## THE GIANT: old manta ray, 60 m wide. Its nose looks to +Z of this node, its left wing to +X, the middle of its body is the origin.
## Set the properties below at any time, they may jump: the body follows softly. The place, the heading and the bank of the whole animal come from the node transform.
## Public points in world space (after the last frame): eye_l, eye_r, tip_l, tip_r, brow, mouth, tail_tip. bend(p) gives the world place of any point of the resting body.

@export_group("Flight")
## Place in the wing beat, 0..1 = one beat (0.05 wings low, 0.55 wings high). It runs by itself with beat_rate; set beat_rate = 0 to drive it.
@export var beat := 0.0
@export var beat_rate := 0.13                          ## beats per second (calm 0.10 to 0.16, hurried 0.3)
@export_range(0.0, 1.0) var power := 0.6               ## size of the beat: 0 = gliding, 1 = full power
@export_range(-1.0, 1.0) var turn := 0.0               ## 1 = tight turn to its left (+X): the body bends, the inner wing goes down
@export_range(-1.0, 1.0) var dive := 0.0               ## 1 = nose down, -1 = nose up
@export var bank_in_turn := 0.35                       ## own roll at turn = 1, radians. 0 when the node is banked from outside
@export_range(0.0, 1.0) var fins_open := 0.25          ## head fins: 0 rolled in like horns, 1 wide open
@export_group("Light and eye")
@export_range(0.0, 1.0) var glow := 0.0                ## lines of light in the skin
@export_range(0.0, 1.0) var eye_open := 1.0            ## both eyes, 0 = closed
@export var blink := true                              ## closes the eyes for a moment now and then
@export var look_at_player := false                    ## both eyes follow look_target
@export var look_target := Vector3.ZERO                ## world place it looks at
@export_range(0.0, 1.0) var pupil := 0.6
@export_group("Water")
@export_range(0.0, 1.0) var in_water := 0.0            ## 1 = haze of the water and moving light on the back (only when no water shader does it already)
@export var water_color := Color(0.05, 0.60, 0.60)
@export var water_view := 0.018                        ## share of the light that is lost per metre
@export_range(0.0, 1.0) var wet := 1.0                 ## wet, shining skin
@export_group("Detail")
@export var near_distance := 130.0                     ## nearer than this: fine body
@export var detail := 0                                ## 0 automatic, 1 always far, 2 always near

const EYE := Vector3(5.02, 0.50, 7.75)
const EYE_OUT := Vector3(0.975900, 0.097590, 0.195180)
const M := 33
const K := 40
const STEP := 1.5
var eye_l := Vector3.ZERO; var eye_r := Vector3.ZERO; var tip_l := Vector3.ZERO; var tip_r := Vector3.ZERO; var brow := Vector3.ZERO; var mouth := Vector3.ZERO; var tail_tip := Vector3.ZERO
var skin: ShaderMaterial; var eye_mat: Array[ShaderMaterial] = []
var _near: MeshInstance3D; var _far: MeshInstance3D; var _eyes: Array[MeshInstance3D] = []
var _wl := PackedVector4Array(); var _wr := PackedVector4Array(); var _sp := PackedVector4Array(); var _sq := PackedVector4Array()
var _t := 0.0; var _flow := 0.0; var _turn := [0.0, 0.0, 0.0]; var _dive := [0.0, 0.0, 0.0]; var _pow := 0.6; var _fins := 0.25; var _open := 1.0; var _next_blink := 4.0; var _blink := 0.0; var _gaze: Array[Vector3] = [Vector3(0, 0, 1), Vector3(0, 0, 1)]; var _dart := Vector2.ZERO; var _next_dart := 1.0; var _pulse := Vector4(9, 0, 9, 0); var _rng := RandomNumberGenerator.new(); var _use_near := true

func _ready() -> void:
	_rng.seed = 7; add_to_group("giant"); _wl.resize(M); _wr.resize(M); _sp.resize(K); _sq.resize(K)
	var src := (load("res://machines/model/giant.glb") as PackedScene).instantiate(); skin = ShaderMaterial.new(); skin.shader = load("res://machines/giant_skin.gdshader")
	for n: String in ["albedo", "normal", "mask", "detail"]: skin.set_shader_parameter("t_" + n, load("res://machines/tex/giant_%s.png" % n))
	_near = _take(src, "near"); _far = _take(src, "far"); _near.material_override = skin; _far.material_override = skin; var ball := _take(src, "eye"); remove_child(ball)
	for i in 2:
		var e := MeshInstance3D.new(); e.name = "eye_l" if i == 0 else "eye_r"; e.mesh = ball.mesh; var m := ShaderMaterial.new(); m.shader = load("res://machines/giant_eye.gdshader"); m.set_shader_parameter("t_iris", load("res://machines/tex/giant_iris.png")); e.material_override = m; eye_mat.append(m); _eyes.append(e); add_child(e)
	ball.free(); src.free(); update(0.0)

func _take(src: Node, n: String) -> MeshInstance3D:
	var m := src.find_child(n, true, false) as MeshInstance3D; m.get_parent().remove_child(m); m.owner = null; add_child(m); m.transform = Transform3D.IDENTITY; m.custom_aabb = AABB(Vector3(-34, -30, -44), Vector3(68, 60, 66)); return m

func _process(dt: float) -> void: update(dt)

## A wave of light runs from its heart to the wing tips. strength 0..2
func call_light(strength := 1.0) -> void:
	if _pulse.x > _pulse.z: _pulse.x = 0.0; _pulse.y = strength
	else: _pulse.z = 0.0; _pulse.w = strength

## Jumps to the wanted state without soft change (after a cut or for pictures).
func snap() -> void:
	for i in 3: _turn[i] = turn; _dive[i] = dive
	_pow = power; _fins = fins_open; _open = eye_open; _blink = 0.0; _aim(1000.0); update(0.0)

func update(dt: float) -> void:
	_t += dt; beat = fposmod(beat + beat_rate * dt, 1.0); var follow := [2.2, 0.9, 0.45]
	for i in 3: var a := turn if i == 0 else float(_turn[i - 1]); var b := dive if i == 0 else float(_dive[i - 1]); var k := 1.0 - exp(-dt * float(follow[i])); _turn[i] += (a - float(_turn[i])) * k; _dive[i] += (b - float(_dive[i])) * k
	_pow += (power - _pow) * (1.0 - exp(-dt * 1.2)); _fins += (fins_open - _fins) * (1.0 - exp(-dt * 1.0)); _open += (eye_open - _open) * (1.0 - exp(-dt * 5.0))
	_next_blink -= dt; if blink and _next_blink < 0.0: _blink = 1.0; _next_blink = _rng.randf_range(5.0, 12.0)
	_blink = maxf(0.0, _blink - dt * 1.1); var open := _open * (1.0 - sin(PI * _blink) * smoothstep(0.0, 0.2, _blink)); _flow += dt; _pulse.x += dt * 0.42; _pulse.z += dt * 0.42
	_shape(); _aim(dt); var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam and detail == 0: var d := cam.global_position.distance_to(global_position) * tan(deg_to_rad(cam.fov * 0.5)) / 0.52; _use_near = d < near_distance * (1.06 if _use_near else 0.94)
	elif detail > 0: _use_near = detail == 2
	_near.visible = _use_near; _far.visible = not _use_near
	skin.set_shader_parameter("wing_l", _wl); skin.set_shader_parameter("wing_r", _wr); skin.set_shader_parameter("spine_p", _sp); skin.set_shader_parameter("spine_q", _sq); var curl := 1.0 - _fins; skin.set_shader_parameter("fin", Vector4(0.12 + 0.88 * curl + 0.10 * _turn[0], 0.12 + 0.88 * curl - 0.10 * _turn[0], 0.045 + 0.05 * curl, _t * 1.1))
	skin.set_shader_parameter("eye_open", open); skin.set_shader_parameter("glow", glow); skin.set_shader_parameter("pulse", _pulse); skin.set_shader_parameter("flow", _flow); skin.set_shader_parameter("wet", wet)
	for m: ShaderMaterial in [skin, eye_mat[0], eye_mat[1]]: m.set_shader_parameter("in_water", in_water); m.set_shader_parameter("water_color", water_color); m.set_shader_parameter("water_view", water_view)
	var g := global_transform if is_inside_tree() else transform; eye_l = g * _eyes[0].position; eye_r = g * _eyes[1].position; tip_l = bend(Vector3(29.8, 0, -4.2)); tip_r = bend(Vector3(-29.8, 0, -4.2)); brow = bend(Vector3(0, 2.0, 8.5)); mouth = bend(Vector3(0, -0.6, 10.8)); tail_tip = bend(Vector3(0, 0.15, -38.0))
	for i in 2: eye_mat[i].set_shader_parameter("gaze", _gaze[i]); eye_mat[i].set_shader_parameter("pupil", pupil); eye_mat[i].set_shader_parameter("glow", glow); eye_mat[i].set_shader_parameter("eye_open", open); _eyes[i].visible = _use_near

## Samples of wings and spine. A beat starts at the shoulder and runs outwards; the tip and the back edge come later, as in real flight.
func _shape() -> void:
	var ph := TAU * beat; ph += 0.22 * sin(ph + 0.6); var p := _pow; var tn: float = _turn[0]
	for side in 2:
		var s := 1.0 if side == 0 else -1.0; var arr := _wl if side == 0 else _wr; var x := 0.0; var y := 0.0; var a0 := 0.0; var amp := p * (1.0 + 0.22 * tn * -s)
		for i in M:
			var u := i / 30.0; var r := smoothstep(0.19, 0.54, u); var w := ph - 2.35 * u; var a := r * (amp * (0.50 + 0.40 * u) * sin(w) + 0.05 + 0.05 * u - 0.20 * tn * s * (0.6 + 0.6 * u)); a -= 0.13 * r * u * u * (1.0 - 0.5 * p)
			var tw := amp * 0.30 * r * (0.35 + 0.65 * u) * cos(w - 0.25) + 0.05 * r * sin(_t * 0.7 + s + u * 3.0) * u
			if i > 0: var am := (a + a0) * 0.5; x += cos(am); y += sin(am)
			a0 = a; arr[i] = Vector4(x, y, a, tw)
		if side == 0: _wl = arr
		else: _wr = arr
	# spine: from the middle (sample 12, z = 0) to the head and to the tail
	var q0 := Quaternion.IDENTITY; var mid := Vector3(0, -0.95 * p * sin(ph - 0.25), 0)
	for dirn in 2:
		var pos := mid; var prev := Vector3.ZERO; var i := 12
		while i >= 0 and i < K:
			var z := 18.0 - STEP * i; var b := maxf(-z - 11.0, 0.0); var e := clampf(b / 26.0, 0.0, 1.0); var t2: float = lerpf(float(_turn[0]), lerpf(float(_turn[1]), float(_turn[2]), e), clampf(-z / 14.0, 0.0, 1.0)); var d2: float = lerpf(float(_dive[0]), lerpf(float(_dive[1]), float(_dive[2]), e), clampf(-z / 14.0, 0.0, 1.0))
			var yaw := t2 * (0.021 * z if z > -13.0 else -0.273 + 0.008 * (z + 13.0)) + e * (0.05 * sin(_t * 0.55 - b * 0.12) + 0.03 * p * sin(ph * 0.5 - b * 0.1)); var pitch := -d2 * (0.16 + 0.012 * z if z > -13.0 else 0.004 - 0.004 * (z + 13.0)) + 0.055 * p * sin(ph + 0.9 + 0.05 * z) * clampf(0.35 + absf(z) / 16.0, 0.0, 1.0) + 0.13 * p * e * sin(ph - 0.9 - b * 0.13) + 0.035 * e
			var f := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)); var q := Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, -pitch) * Quaternion(Vector3.BACK, bank_in_turn * -float(_turn[0]) * lerpf(1.0, 0.4, e))
			if i != 12: pos += (f + prev).normalized() * STEP * (1.0 if dirn == 0 else -1.0)
			prev = f; if q0.dot(q) < 0.0: q = -q
			_sp[i] = Vector4(pos.x, pos.y, pos.z, 0); _sq[i] = Vector4(q.x, q.y, q.z, q.w); i += -1 if dirn == 0 else 1

func _spine(z: float) -> Transform3D:
	var k := clampf((18.0 - z) / STEP, 0.0, K - 1.001); var i := int(k); var t := k - i; var t2 := t * t; var t3 := t2 * t; var a := _sp[i]; var b := _sp[i + 1]; var qa := Quaternion(_sq[i].x, _sq[i].y, _sq[i].z, _sq[i].w); var qb := Quaternion(_sq[i + 1].x, _sq[i + 1].y, _sq[i + 1].z, _sq[i + 1].w); var v := _sq[i].lerp(_sq[i + 1], t).normalized()
	return Transform3D(Basis(Quaternion(v.x, v.y, v.z, v.w)), Vector3(a.x, a.y, a.z) * (2 * t3 - 3 * t2 + 1) + Vector3(b.x, b.y, b.z) * (3 * t2 - 2 * t3) + qa * Vector3(0, 0, -STEP) * (t3 - 2 * t2 + t) + qb * Vector3(0, 0, -STEP) * (t3 - t2))

## World place of a point of the resting body (same sums as the shader, without head fins and lids).
func bend(p: Vector3) -> Vector3:
	var s := 1.0 if p.x >= 0.0 else -1.0; var v := Vector3(absf(p.x), p.y, p.z); var arr := _wl if s > 0.0 else _wr
	if v.x > 1.0: var q := minf(v.x, 31.9); var i := int(q); var w := arr[i].lerp(arr[i + 1], q - i); var za := v.z + 0.5; var tw := w.w * (1.0 + 0.10 * maxf(-za, 0.0)); var h := v.y * cos(tw) + za * sin(tw); v = Vector3(w.x - sin(w.z) * h, w.y + cos(w.z) * h, za * cos(tw) - v.y * sin(tw) - 0.5)
	return (global_transform if is_inside_tree() else transform) * (_spine(v.z) * Vector3(v.x * s, v.y, 0))

func _aim(dt: float) -> void:
	_next_dart -= dt; if _next_dart < 0.0: _next_dart = _rng.randf_range(0.8, 3.2); _dart = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * 0.035
	for i in 2:
		var s := 1.0 if i == 0 else -1.0; var o := Vector3(EYE_OUT.x * s, EYE_OUT.y, EYE_OUT.z); var f := (Vector3(0, 0, 1) - o * o.z).normalized(); var up := f.cross(o) * s; var tr := _spine(EYE.z); var c := tr * Vector3(EYE.x * s, EYE.y, 0); var b := tr.basis * Basis(up.cross(o), up, o); _eyes[i].transform = Transform3D(b, c); var want := Vector3(0.10 * -s * -1.0, 0.0, 1.0).normalized()
		if look_at_player: want = (_eyes[i].global_transform.affine_inverse() * look_target).normalized() if is_inside_tree() else want
		want = (want + Vector3(_dart.x, _dart.y, 0)).normalized(); var ang := want.angle_to(Vector3(0, 0, 1)); var lim := deg_to_rad(27.0)
		if ang > lim: want = Vector3(0, 0, 1).slerp(want, lim / ang) if ang < 3.1 else Vector3(0, 0, 1)
		_gaze[i] = _gaze[i].slerp(want, 1.0 - exp(-dt * 7.0)).normalized()
