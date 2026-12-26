extends Node3D
## GATE - what the hands do inside the ship. Three teeth of steel strike across the tunnel: one low (he goes up), one high (he goes down), one that lies on the wave (he jumps).
## Each one shows its place first as a blinking bar. A touch costs speed and throws sparks, never a fall. Then the lock before the light: the glove is awake for ONE strong shot
## (left mouse or F, it aims by itself). Who does not shoot in 3 s is helped: the giant breaks the lock.
const TEETH := [[36.0, 1], [62.0, 2], [88.0, 3]]      ## metres past the mouth, kind: 1 low  2 high  3 across the face
const SIGN := 2.0                      ## s before he is there: the bar blinks
const STRIKE := 0.95                   ## s before he is there: the steel comes
const LOCK := 152.0
const SHOOT_FROM := 93.0
const HELP_AT := 135.0                 ## the giant does it now
const PIECES := 4                      ## of one tooth (the third one follows the face)
var S
var ride
var on := false
var phase := &""                       ## "", teeth, lock, flies, open
var _out := [0.0, 0.0, 0.0]
var _done := [false, false, false]
var _said := [false, false, false]
var _struck := [false, false, false]
var _steel: Array = []                 ## [tooth][piece] = [steel, hot edge, sign]
var _hot := StandardMaterial3D.new()
var _ghost := StandardMaterial3D.new()
var _iron := StandardMaterial3D.new()
var _lock := Node3D.new()
var _bars: Array[MeshInstance3D] = []
var _fly: Array[Vector3] = []
var _rest: Array[Transform3D] = []
var _core := MeshInstance3D.new()
var _core_mat := StandardMaterial3D.new()
var _lamp := OmniLight3D.new()
var _t := 0.0
var _shot := -1
var _from := Vector3.ZERO
var _bolts: Array = []                 ## the lights of the giant: [id of fx, place]
var _open := -1.0
var _was := -1000.0

func _ready() -> void:
	_iron.albedo_color = Color(0.13, 0.12, 0.12); _iron.metallic = 0.55; _iron.roughness = 0.42; _iron.albedo_texture = load("res://machines/tex/ship_trim_albedo.png"); _iron.uv1_triplanar = true; _iron.uv1_scale = Vector3.ONE * 0.25
	_hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _hot.albedo_color = Color(4.0, 1.25, 0.25)
	_ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _ghost.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; _ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _ghost.cull_mode = BaseMaterial3D.CULL_DISABLED; _ghost.disable_fog = true
	for k in 3:
		_steel.append([])
		for j in PIECES if k == 2 else 1:
			var set_: Array = []
			for q: Array in [[Vector3(1.0, 1.0, 1.0), _iron], [Vector3(0.16, 0.16, 1.0), _hot], [Vector3(0.75, 0.75, 1.0), _ghost]]:
				var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = q[0]; m.mesh = b; m.material_override = q[1]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visible = false; m.top_level = true; add_child(m); set_.append(m)
			_steel[k].append(set_)
	# the lock: a wheel of bars with a burning core
	add_child(_lock); var ring := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 2.5; tm.outer_radius = 3.2; tm.rings = 28; tm.ring_segments = 6; ring.mesh = tm; ring.rotation = Vector3(PI * 0.5, 0, 0); ring.material_override = _iron; _lock.add_child(ring); _bars.append(ring)
	for a in 6:
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(9.5, 0.8, 0.8); m.mesh = b; m.material_override = _iron; var at := TAU * a / 6.0 + 0.3; m.position = Vector3(cos(at), sin(at), 0) * 7.4; m.rotation = Vector3(0, 0, at); _lock.add_child(m); _bars.append(m)
	for m in _bars: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _fly.append(Vector3.ZERO); _rest.append(m.transform)
	var sm := SphereMesh.new(); sm.radius = 1.5; sm.height = 3.0; sm.radial_segments = 20; sm.rings = 10; _core.mesh = sm; _core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _core.material_override = _core_mat; _core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _lock.add_child(_core)
	_lamp.light_color = Color(1.0, 0.42, 0.12); _lamp.omni_range = 40.0; _lamp.light_energy = 0.0; _lamp.shadow_enabled = false; _lock.add_child(_lamp); away()
func warm() -> void:
	_lock.visible = true; _lock.global_position = Sim.cam_transform * Vector3(0, -4, -40); _lamp.light_energy = 0.1
	for k in 3: for q: Array in _steel[k]: for m: MeshInstance3D in q: m.visible = true; m.global_position = Sim.cam_transform * Vector3(k * 2.0, -4, -30)
	for i in 4: await get_tree().process_frame
	away()
func away() -> void:
	on = false; phase = &""; _lock.visible = false; _lamp.light_energy = 0.0
	for k in 3: for q: Array in _steel[k]: for m: MeshInstance3D in q: m.visible = false
	if S and S.fx and _shot >= 0: S.fx.tide_end(_shot)
	_shot = -1; _bolts.clear()
func start() -> void:
	away(); on = true; phase = &"teeth"; _t = 0.0; _open = -1.0; _was = ride.d; _out = [0.0, 0.0, 0.0]; _done = [false, false, false]; _said = [false, false, false]; _struck = [false, false, false]
	_lamp.light_color = Color(1.0, 0.42, 0.12)
	for i in _bars.size(): _bars[i].transform = _rest[i]; _bars[i].visible = true
	_lock.visible = true; _core.visible = true

## The sounds have names, audio may take them: ship_tooth(place, "sign" / "strike" / "touch"), ship_lock(place, "shot" / "giant" / "open")
func _sound(what: StringName, place: Vector3, how: StringName) -> void:
	for n in get_tree().get_nodes_in_group(&"audio"): if n.has_method(what): n.call(what, place, how)

func update(dt: float) -> void:
	if not on: return
	_t += dt; var d: float = ride.d; var r := Sim.rider; if d < 108.0: Sim.waves.keep(2.5)      # also after a touch the wave is good until the lock
	var up: String = "A" if ride.side > 0.0 else "D"; var down: String = "D" if up == "A" else "A"
	for k in 3:
		var at: float = TEETH[k][0]; var kind: int = TEETH[k][1]; var along := at - d; var eta := along / maxf(ride.side * r.vel.x, 10.0)
		if eta < SIGN and not _said[k]:
			_said[k] = true; _sound(&"ship_tooth", ride.ship.tunnel_point(at), &"sign")
			S.C._shout(["", "Steel low:  %s = up" % up, "Steel high:  %s = down" % down, "Steel on the wave:  Space = jump"][kind], 1.7)
		if along < 0.0 and _was < at and not _done[k]: _done[k] = true; _pass(kind, at)
		var want := 1.0 if eta < STRIKE and along > -0.8 else 0.0; _out[k] = move_toward(_out[k], want, dt / (0.16 if want > 0.0 else 0.22))
		if _out[k] >= 1.0 and not _struck[k]: _struck[k] = true; _strike(k)
		_draw_tooth(k, kind, along, eta)
	_was = d; _place_lock(d); _do_lock(dt, d, r)

## Did he go the right way? A jump is always over the low steel, never under the high one
func _pass(kind: int, at: float) -> void:
	var r := Sim.rider; var air: bool = r.mode == &"air"; var h: float = r.line.get("height", 0.36); var ok := true
	match kind:
		1: ok = air or h > 0.44
		2: ok = not air and h < 0.31
		3: ok = air
	print("TOOTH %d at %.0f m, %.2f s: %s, height %.2f, %s" % [kind, at, Sim.time, "passed" if ok else "touched", h, r.mode])
	if ok: return
	S.result.touched += 1; Sim.push(Vector3(-ride.side * 8.0, 0, 1.5 if kind == 1 else 0.0)); Sim.hit_stop(0.07, 0.3); var p: Vector3 = r.pos + Vector3.UP * 1.2; _sound(&"ship_tooth", p, &"touch")
	if S.fx: for i in 3: S.fx.sparks(p, Vector3(r.vel.x * 0.5, 4.0 + i * 2.0, 3.0 - 3.0 * i), 1.0)
func _strike(k: int) -> void:
	var p: Vector3 = _tip[k]; _sound(&"ship_tooth", p, &"strike"); if S.fx: S.fx.sparks(p, Vector3(0, 5, 0), 1.0)

var _tip := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
## The line of the steel: points in world space from the wall to its tip
func _line(k: int, kind: int, along: float) -> PackedVector3Array:
	var at: float = TEETH[k][0]; var c: Vector3 = ride.ship.tunnel_point(at); var w: float = ride.ship.tunnel_half_width(at) + 1.6; var l := PackedVector3Array(); var x := c.x
	var f := func(h: float, out: float) -> Vector3:
		var q: Dictionary = Sim.face_point(along, h); if q.is_empty(): return Vector3(x, Sim.rider.pos.y + (h - 0.36) * 9.0, Sim.rider.pos.z - (h - 0.36) * 6.0)
		return Vector3(x, q.pos.y, q.pos.z) + q.normal * out
	match kind:
		1: var p: Vector3 = f.call(0.38, 0.5); l.append(Vector3(x, p.y + 0.5, c.z + w)); l.append(p + Vector3(0, 0.4, -0.6))
		2: var p: Vector3 = f.call(0.50, 0.4); l.append(Vector3(x, c.y + ride.ship.tunnel_height(at) + 1.6, p.z + 1.5)); l.append(p)
		3: for j in PIECES + 1: l.append(f.call(0.04 + 0.80 * j / PIECES, 0.35))
	_tip[k] = l[l.size() - 1]; return l
func _draw_tooth(k: int, kind: int, along: float, eta: float) -> void:
	var show: bool = along < 55.0 and along > -7.0 and (_out[k] > 0.0 or along > -1.0); var blink := 0.5 + 0.5 * cos(maxf(SIGN - eta, 0.0) * 19.0); var l := _line(k, kind, along) if show else PackedVector3Array(); var thick: float = [0.0, 0.8, 1.0, 0.45][kind]
	_ghost.albedo_color = Color(1.0, 0.34, 0.06, 1.0) * 0.6
	for j in _steel[k].size():
		var q: Array = _steel[k][j]; if not show: for m: MeshInstance3D in q: m.visible = false
		if not show: continue
		var n := float(_steel[k].size()); var a := l[j]; var b := l[j + 1]; var part := clampf((maxf(_out[k], 0.16) * n - j), 0.0, 1.0); var way := b - a; var tall := way.length(); if tall < 0.05: continue
		way /= tall; var side := Vector3.RIGHT; var up := way.cross(side).normalized(); var basis_ := Basis(side, up, way) if side.cross(up).dot(way) > 0.0 else Basis(side, -up, way)
		(q[0] as Node3D).visible = part > 0.0; (q[1] as Node3D).visible = part > 0.0
		if part > 0.0: (q[0] as Node3D).global_transform = Transform3D(basis_.scaled_local(Vector3(thick, thick, tall * part)), a + way * tall * part * 0.5); (q[1] as Node3D).global_transform = Transform3D(basis_.scaled_local(Vector3(1.0, 1.0, tall * part + 0.2)), a + way * tall * part * 0.5 - side * ride.side * (thick * 0.5 + 0.03))
		(q[2] as Node3D).visible = eta < SIGN and eta > 0.0 and _out[k] < 1.0 and blink > 0.35
		if (q[2] as Node3D).visible: (q[2] as Node3D).global_transform = Transform3D(basis_.scaled_local(Vector3(1.0, 1.0, tall)), a + way * tall * 0.5)

# ---------------------------------------------------------------- the lock
func _place_lock(_d: float) -> void:
	var p: Vector3 = ride.ship.tunnel_point(LOCK); _lock.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * 1.55), p + Vector3(0, 7.0, 4.5))
func _do_lock(dt: float, d: float, r) -> void:
	var p := _lock.global_position; var pulse := 0.5 + 0.5 * sin(_t * 11.0)
	match phase:
		&"teeth":
			_core_mat.albedo_color = Color(2.2, 0.7, 0.16) * (0.7 + 0.3 * sin(_t * 3.0)); _lamp.light_energy = 1.2
			if d > SHOOT_FROM: phase = &"lock"; if S.action: S.action.wake_glove()
			if phase == &"lock": S.C._shout("Your glove! The lock:  F = shoot", 2.6); _sound(&"ship_lock", p, &"sign"); if S.hands: S.hands.read("lock")
		&"lock":
			_core_mat.albedo_color = Color(5.0, 1.6, 0.4).lerp(Color(1.4, 0.4, 0.1), pulse); _lamp.light_energy = 2.0 + 3.0 * (1.0 - pulse)
			if InputMap.has_action(&"shoot") and Input.is_action_pressed(&"shoot"): _shoot(r, p)
			elif d > HELP_AT: _help(r)
		&"flies":
			var all := true
			for b: Array in _bolts:
				b[2] -= dt; if b[2] > 0.0: all = false; continue
				if b[0] < 0 and S.fx: b[0] = S.fx.tide_shot(b[1], (p - b[1]).normalized() * b[3], true)
				var to: Vector3 = p - b[1]; var step: float = b[3] * dt; if to.length() > step: b[1] += to.normalized() * step; all = false; if S.fx: S.fx.tide_move(b[0], b[1], to.normalized() * b[3])
				else: b[1] = p
			if all: _burst(p)
		&"open":
			_open += dt; _lamp.light_energy = 30.0 * exp(-_open * 2.4)
			for i in _bars.size(): var m := _bars[i]; _fly[i].y -= 9.0 * dt; m.global_position += _fly[i] * dt; m.rotate_x(dt * (2.0 + i * 0.4)); m.rotate_y(dt * (1.0 + i * 0.3)); m.visible = _open < 2.2
func _shoot(r, _p: Vector3) -> void:
	phase = &"flies"; S.tip(""); var hand: Vector3 = S.action._hand() if S.action else r.pos + Vector3.UP * 1.3; _bolts = [[-1, hand, 0.0, 95.0]]; _sound(&"ship_lock", hand, &"shot"); print("LOCK shot at %.0f m, %.2f s" % [ride.d, Sim.time])
	if S.action: S.action.muzzle = 1.0; S.action.event.emit(&"shot", {})
## Too late or he does not want to: the sea before him opens and her light breaks the lock
func _help(r) -> void:
	phase = &"flies"; S.tip(""); _bolts.clear(); print("LOCK broken by the giant at %.0f m, %.2f s" % [ride.d, Sim.time])
	for i in 6: var q: Dictionary = Sim.face_point(6.0 + i * 1.5, 0.15 + 0.1 * i); _bolts.append([-1, q.pos if not q.is_empty() else r.pos + Vector3(ride.side * 8.0, 0, 2), 0.05 * i, 70.0])
	var w: Vector3 = _bolts[0][1]; if S.fx: S.fx.splash_big(w, r.vel * 0.7 + Vector3.UP * 5.0, 2.4)
	get_tree().call_group(&"audio", &"giant", &"call", w); _sound(&"ship_lock", w, &"giant"); _by_giant = true
var _by_giant := false
func _burst(p: Vector3) -> void:
	phase = &"open"; _open = 0.0; _core.visible = false; _lamp.light_color = Color(0.45, 1.0, 0.90); Sim.hit_stop(0.10, 0.25); _sound(&"ship_lock", p, &"open")
	for i in _bars.size(): var out: Vector3 = _bars[i].global_position - p; _fly[i] = out.normalized() * 9.0 + Vector3(ride.side * 14.0, 5.0 + i, 0)
	if S.fx:
		for b: Array in _bolts: if b[0] >= 0: S.fx.tide_end(b[0])
		S.fx.ring_light(p); for i in 3: S.fx.tide_hit(p + Vector3(0, 3.0 * (i - 1), 2.5 * (i - 1)), Vector3(-ride.side, 0, 0), true)
		for i in 4: S.fx.sparks(p, Vector3(-ride.side * 5.0, 6.0, 0).rotated(Vector3.RIGHT, i * 1.5), 1.0)
	_bolts.clear(); S.cinema = true; S.nalu("She did it for you." if _by_giant else "Ha! My old glove.", 2.0)
	_by_giant = false
