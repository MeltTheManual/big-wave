extends Node3D
## THE GIANT IN THE WATER: places the manta of machines/ inside the wave, under the board or beside it, and lets the water show it. ocean.giant
##   ocean.giant.appear(&"wall", 0, 14.0, 0.9)     kind, side (0 = the side of the wave wall, +1 / -1 = left / right), metres ahead of the rider, depth 0..1
##           eye     the same place, but it turns its head to him: one big eye behind the surface. Change kind between wall and eye at any time
##   kinds:  wall    swims level with him inside the face of the wave      under   passes below him      beside   lies next to him on calm water
##   ocean.giant.leave()                         goes down into the deep, then costs nothing
## Properties may change at any time; everything moves softly. Costs 0 when it is away.
var kind := &"wall"
var side := 0                     ## 0 = automatic
var ahead := 14.0                 ## m along the way of the rider: + = in front of him
var depth := 0.0                  ## 0 = deep and far, 1 = directly behind the surface
var glow := 0.5                   ## lines of light 0..1
var eye_open := 0.92
var speed := 0.0                  ## m/s faster than the rider (wall, beside) or its own speed (under)
var size := 0.55                  ## 1 = 60 m from tip to tip
var roll := 0.0                   ## degrees, added to its own bank
var yaw := 0.0                    ## degrees, + = nose toward the rider
var body: Node3D = null           ## the model, class Giant
var amount := 0.0                 ## 0..1 how much of it is there now (read only)

var lamp: OmniLight3D
var _want := false; var _d := 0.0; var _a := 14.0; var _s := 0.55; var _r := 0.0; var _y := 0.0; var _dir := 1.0; var _pass := 0.0; var _anchor := Vector3.ZERO; var _tab := PackedFloat32Array(); var _test := false; var _test_eye := -1.0; var _test_go := false; var _ph := 0.0; var _wave := -1; var _p := Vector3.ZERO; var _fresh := true; var _off := 0.0; var _e := 0.0; var _fr := 0.25

func appear(k: StringName, side_ := 0, ahead_ := 14.0, depth_ := 0.9) -> void:
	kind = k; side = side_; ahead = ahead_; depth = depth_
	if not _want or amount <= 0.01: _a = ahead_ - 6.0; _d = -0.35; _fresh = true; _pass = 0.0; _anchor = Sim.rider.pos; _s = size
	_want = true
func leave() -> void: _want = false
func here() -> bool: return _want or amount > 0.0
## Jumps to the wanted state (pictures, after a cut).
func snap() -> void: _e = 1.0 if kind == &"eye" else 0.0; _d = depth; _a = ahead; _s = size; _r = roll; _y = yaw; amount = 1.0 if _want else 0.0

var _warm := false
## Draws it once far below the sea (loading).
func warm(on: bool) -> void:
	_warm = on; _make()
	if body: body.visible = on; body.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED; body.position = Vector3(Sim.rider.pos.x, -60.0, Sim.rider.pos.z - 60.0)
func _make() -> void:
	if body or not ResourceLoader.exists("res://machines/giant.tscn"): return
	body = (load("res://machines/giant.tscn") as PackedScene).instantiate(); add_child(body); body.visible = false
	for m: Node in body.find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (m as MeshInstance3D).layers = 16
	lamp = OmniLight3D.new(); lamp.light_cull_mask = 16; lamp.shadow_enabled = false; lamp.light_color = Color(0.80, 1.0, 0.90); lamp.light_specular = 0.3; add_child(lamp)          # light that the clear water gathers in front of its eye; it shines only on the giant

# ---------------------------------------------------------------- the wave on the CPU: where is the face at height h (0..1)?
static func _phase_raw(a: float, base: float) -> float:
	if a >= 75.0: return base
	if a >= 28.0: return lerpf(0.37, base, (a - 28.0) / 47.0)
	if a >= 8.0: return lerpf(0.455, 0.37, (a - 8.0) / 20.0)
	if a >= -6.0: return lerpf(0.565, 0.455, (a + 6.0) / 14.0)
	if a >= -21.0: return lerpf(0.72, 0.565, (a + 21.0) / 15.0)
	if a >= -46.0: return lerpf(0.88, 0.72, (a + 46.0) / 25.0)
	return 0.88
func face(w: int, x: float, h: float) -> Vector3:      # x = height of the wave, y = z of the face, z = phase
	if _tab.is_empty(): _tab = Sim.table0.get_image().get_data().to_float32_array()
	var A := Sim.wave_a; var B := Sim.wave_b; var a := OceanMesh.peak_dist(x - A[w * 4 + 2]) - A[w * 4 + 3]; var b := 0.0
	for e: Array in [[-7.0, 1.0], [-3.5, 2.0], [0.0, 2.0], [3.5, 2.0], [7.0, 1.0]]: b += _phase_raw(a + e[0], B[w * 4]) * float(e[1]) / 8.0
	var row := clampi(int(b / 2.0 * 191.0), 0, 191) * 512; var H := A[w * 4 + 1]; var reach := 11.0 * pow(clampf(H / 7.0, 0.0, 1.0), 1.5); var z := 0.0
	for i in range(330, 200, -1):          # from the foot of the face upwards
		var o := (row + i) * 4
		if _tab[o + 1] >= h: z = (i / 511.0 - 0.5) * 104.0 + reach * _tab[o]; break
	return Vector3(H, A[w * 4] + OceanMesh.bend(x) + z, b)

## other shaders only while they are needed, or for the whole chapter (ocean.prepare)
func live(ocean: Node) -> bool: return ocean.pinned or here() or _warm or ocean.night_glow > 0.001 or ocean._spot_n > 0 or Sim.time < light_until

func step(dt: float, ocean: Node, cam: Camera3D) -> void:
	if not _test and Shot.arg("giant") != "":
		_test = true; var g := Shot.arg("giant").split(","); _test_eye = float(g[8]) if g.size() > 8 else -1.0; _test_go = g.size() > 9; size = float(g[4]); roll = float(g[5]); yaw = float(g[6]); glow = float(g[7]); appear(StringName(g[0]), int(g[1]), float(g[2]), float(g[3]))
		if not _test_go: snap()
	if _test_eye > 0.0 and _ph > _test_eye: kind = &"eye"; ahead = 9.0; _test_eye = -1.0
	if Shot.arg("giantleave") != "" and _want and _ph > float(Shot.arg("giantleave")): leave()
	if ocean._swap.size() > 0: (ocean._swap.pop_front() as Callable).call()
	elif live(ocean) != ocean.with_giant: ocean._set_version(live(ocean))
	if not here():
		if body and body.visible and not _warm: body.visible = false; body.process_mode = Node.PROCESS_MODE_DISABLED; ocean._all("gi_on", 0.0)
		return
	_make()
	if body == null: return
	if not body.visible: body.visible = true; body.process_mode = Node.PROCESS_MODE_INHERIT; body.call("snap")
	var r := Sim.rider; var k := func(t: float) -> float: return 1.0 - exp(-dt / t)
	amount = move_toward(amount, 1.0 if _want else 0.0, dt / (1.6 if _want else 2.4)); _d = lerpf(_d, depth if _want else -0.5, k.call(1.3)); ahead += speed * dt if kind != &"under" else 0.0; _a = lerpf(_a, ahead, k.call(1.0)); _s = lerpf(_s, size, k.call(1.5)); _r = lerpf(_r, roll, k.call(0.9)); _y = lerpf(_y, yaw, k.call(0.9)); _ph += dt; _e = move_toward(_e, 1.0 if kind == &"eye" else 0.0, dt / 2.2); var e := _e * _e * (3.0 - 2.0 * _e); var sz := lerpf(_s, 0.80, e)
	if absf(r.vel.x) > 3.0: _dir = signf(r.vel.x)
	var pos := r.pos; var fwd := Vector3(_dir, 0, 0); var up := Vector3.UP
	match kind:
		&"wall", &"eye":
			var w := -1; var best := 40.0
			for i in 8:
				var dz := r.pos.z - (Sim.wave_a[i * 4] + OceanMesh.bend(r.pos.x))
				if Sim.wave_a[i * 4 + 1] > 3.0 and absf(dz) < best: best = absf(dz); w = i
			if w < 0: w = _wave
			if w < 0: return
			_wave = w; var x := r.pos.x + _dir * _a; var H := face(w, x, 0.4).x; var big := smoothstep(4.0, 9.0, H); var y := lerpf(-16.0, (0.19 + 0.05 * e) * H * big - 5.0 * (1.0 - big), _d) + 0.4 * sin(_ph * 0.45); var f := face(w, x, clampf(y / H, 0.1, 0.7))
			# level with him, its back to the face, one wing up into the crest and one down into the deep, the head turned a little toward him (found with src/giant_pose.py)
			var off := f.y - Sim.wave_a[w * 4]; _off = off if _fresh else lerpf(_off, off, k.call(0.7)); _fresh = false; pos = Vector3(x, y, Sim.wave_a[w * 4] + _off - lerpf(30.0, lerpf(19.0 * _s, 15.5, e), _d))
			var yw := deg_to_rad(lerpf(46.0, 97.0, e) + _y); fwd = Vector3(_dir * cos(yw), 0, sin(yw)); var sd := Vector3.UP.cross(fwd).normalized(); var bk := deg_to_rad(lerpf(60.0, -18.0, e) * big + _r); up = (Vector3.UP * cos(bk) + sd * sin(bk) * signf(sd.z if absf(sd.z) > 0.02 else 1.0)).normalized() if e < 0.001 else (Vector3.UP * cos(bk) + sd * sin(bk) * _dir).normalized(); body.set("turn", 0.15 * -_dir); body.set("bank_in_turn", 0.0)
		&"under":
			_pass += dt * maxf(speed, 3.0); var s := Vector3(-r.basis.x.x, 0, -r.basis.x.z).normalized() * (1.0 if side >= 0 else -1.0); fwd = Vector3(r.basis.z.x, 0, r.basis.z.z).normalized().rotated(Vector3.UP, deg_to_rad(_y)); pos = Vector3(r.pos.x, lerpf(-34.0, -5.0, _d), r.pos.z) + fwd * (_a + (_pass - 40.0 if not _test else 0.0)) + s * 0.0; up = Vector3.UP.rotated(fwd, deg_to_rad(_r))
		&"beside":
			fwd = Vector3(r.basis.z.x, 0, r.basis.z.z).normalized(); var s2 := fwd.cross(Vector3.UP) * (1.0 if side >= 0 else -1.0); pos = Vector3(r.pos.x, lerpf(-30.0, -0.9, _d), r.pos.z) + fwd * _a + s2 * (12.0 * _s + 5.0); up = Vector3.UP.rotated(fwd, deg_to_rad(_r)); fwd = fwd.rotated(Vector3.UP, deg_to_rad(_y))
	fwd = (fwd - up * up.dot(fwd)).normalized(); body.global_transform = Transform3D(Basis(up.cross(fwd), up, fwd).scaled(Vector3.ONE * sz), pos)
	body.set("glow", glow * amount); body.set("eye_open", eye_open); body.set("fins_open", lerpf(0.3, 0.0, e)); body.set("detail", 2 if e > 0.01 else 0); body.set("look_at_player", true); body.set("look_target", cam.global_position.lerp(r.pos, 0.35)); body.set("power", 0.45); body.set("wet", 0.0); body.set("in_water", 1.0); body.set("water_view", 0.0)          # dull skin with moving light; the haze comes from the water shader
	var el: Vector3 = body.get("eye_l"); var er: Vector3 = body.get("eye_r"); var cp := cam.global_position; var mid := (el + er) * 0.5; var ey := el if (el - mid).dot(cp - mid) > 0.0 else er; var out := (ey - mid).normalized(); var facing := smoothstep(0.1, 0.6, out.dot((cp - ey).normalized())) * eye_open * amount
	lamp.global_position = ey + out * 2.4 * sz + (cp - ey).normalized() * 1.2; lamp.omni_range = 9.0 * sz; lamp.light_energy = 7.0 * facing * lerpf(0.45, 1.0, e); ocean._all("gi_eye", Vector4(ey.x, ey.y, ey.z, facing))
	ocean._all("gi_c", Vector4(pos.x, pos.y, pos.z, 40.0 * sz)); ocean._all("gi_on", amount)

# ---------------------------------------------------------------- the line of light that his hand draws
## Rest coordinate of a world point near the surface of a wave.
func rest_of(p: Vector3) -> Vector2:
	if _tab.is_empty(): _tab = Sim.table0.get_image().get_data().to_float32_array()
	for w in 8:
		var a0 := Sim.wave_a[w * 4] + OceanMesh.bend(p.x); var H := face(w, p.x, 0.3)
		if H.x < 1.5 or absf(p.z - a0) > 30.0: continue
		var row := clampi(int(H.z / 2.0 * 191.0), 0, 191) * 512; var reach := 11.0 * pow(clampf(H.x / 7.0, 0.0, 1.0), 1.5); var best := 1e9; var zr := p.z
		for i in range(120, 420, 2):
			var o := (row + i) * 4; var r := (i / 511.0 - 0.5) * 104.0 + a0; var d := Vector2(r + reach * _tab[o] - p.z, H.x * _tab[o + 1] - p.y).length_squared()
			if d < best: best = d; zr = r
		return Vector2(p.x, zr)
	return Vector2(p.x, p.z)
var _tl := Vector2.INF
## Call in each frame while his hand touches the water. strength 0..1. The line fades in about 3 s.
func trail(p: Vector3, strength := 1.0) -> void:
	var r := rest_of(p); var o: Node = get_parent(); var n := 1 if _tl == Vector2.INF or _tl.distance_to(r) > 4.0 else clampi(int(_tl.distance_to(r) / 0.25), 1, 8)
	for i in n: o.buffers.add_light(_tl.lerp(r, float(i + 1) / n) if n > 1 else r, 0.17, strength)
	_tl = r; light_until = Sim.time + 6.0
var light_until := -1.0
