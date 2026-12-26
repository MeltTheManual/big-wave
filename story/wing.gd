extends Node3D
## WING - the giant out of the water. A wing as high as a house rises out of the sea between him and the guns, takes the shots, and goes down again.
## (The giant INSIDE the wave is ocean.giant; this is a second body in the air, drawn only while it is needed.)
const Body := preload("res://machines/giant.tscn")
const SIZE := 0.8
const TURN := 0.62                     ## the wing turns its broad side to the camera
var S
var body: Giant
var _t := -1.0
var _side := 1.0
var _x := 0.0
var _z := 0.0
var _hits := 0
var _splash := 0.0
const Breach := preload("breach.gd")
var breach: Array[Breach] = []         ## one for the way out of the sea, one for the way in
func _ready() -> void:
	body = Body.instantiate() as Giant; add_child(body); for i in 2: breach.append(Breach.new()); add_child(breach[i])
	away()
func warm() -> void:
	body.visible = true; body.process_mode = Node.PROCESS_MODE_INHERIT; body.global_position = Sim.cam_transform * Vector3(0, -5, -70); for i in 4: await get_tree().process_frame
	for b in breach: await b.warm()
	away()
func away() -> void:
	for b in breach: b.away()
	_t = -1.0; _leap = -1.0; body.visible = false; body.process_mode = Node.PROCESS_MODE_DISABLED
func gone() -> bool: return _t < 0.0 or _t > 5.4
func rise(_watch: Node3D) -> void:
	_t = 0.0; _side = Sim.rider.line.get("side", 1.0); _x = Sim.rider.pos.x; _z = Sim.rider.pos.z; _hits = 0; _splash = 0.0; body.visible = true; body.process_mode = Node.PROCESS_MODE_INHERIT
	body.power = 0.15; body.beat_rate = 0.1; body.glow = 0.5; body.wet = 1.0; body.in_water = 0.0; body.eye_open = 0.9; body.detail = 2; _place(0.0); body.snap(); S.get_tree().call_group(&"audio", &"giant", &"call", body.global_position)
## Up in 1.1 s, stands for 2.3 s, sinks in 1.6 s
func _up() -> float: return smoothstep(0.1, 1.2, _t) * (1.0 - smoothstep(3.5, 5.2, _t))
func _place(dt: float) -> void:
	var r := Sim.rider; var k := 1.0 - exp(-dt * 2.0); _x = lerpf(_x + r.vel.x * dt, r.pos.x, k); _z = lerpf(_z + clampf(r.vel.z, 0.0, 15.0) * dt, r.pos.z, k); var u := _up()
	var f := Vector3(_side * cos(TURN), 0, -sin(TURN)); var shore := _shore(); var a := lerpf(0.05, 1.45, u); var up := (Vector3.UP * cos(a) + shore * -sin(a)).normalized()      # its back looks at him, the wing on the shore side goes up
	body.global_transform = Transform3D(Basis(up.cross(f), up, f).scaled(Vector3.ONE * SIZE), Vector3(_x + _side * 21.0, lerpf(-9.0, -3.0, u), _z + 10.5))
# ---------------------------------------------------------------- the last picture: it jumps out of the sea in front of the sun
const LEAP := 5.2                      ## s, slow, as everything that is very big
var _leap := -1.0
var _from := Vector3.ZERO
var _way := Vector3.RIGHT
var _broke := false
var _fell := false
func leap() -> void:
	var sun: Vector3 = S.world.mood.sun_dir if S.world else Sim.SUN_DIR; var f := Vector3(sun.x, 0, sun.z).normalized(); _way = f.cross(Vector3.UP).normalized(); _from = Sim.rider.pos + f * 118.0 - _way * 60.0; _from.y = 0.0; _leap = 0.0; _broke = false; _fell = false
	for m: Node in body.find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (m as MeshInstance3D).layers = 1 | 16      # layer 5 gets the light from behind: a clear edge. Its shadow would end on the sea as a hard line
	body.visible = true; body.process_mode = Node.PROCESS_MODE_INHERIT; body.power = 0.9; body.beat_rate = 0.0; body.beat = 0.95; body.glow = 0.55; body.wet = 1.0; body.in_water = 0.0; body.detail = 2; _fly(0.0); body.snap()
func leaping() -> bool: return _leap >= 0.0
func _fly(dt: float) -> void:
	_leap += dt; var k := _leap / LEAP; var h := 27.0 * 4.0 * k * (1.0 - k) - 13.0; var dh := 27.0 * 4.0 * (1.0 - 2.0 * k) / LEAP; var run := 112.0 / LEAP; var f := (_way * run + Vector3.UP * dh).normalized(); var p := _from + _way * run * _leap + Vector3.UP * h
	var roll := lerpf(-0.35, 1.0, smoothstep(0.1, 0.95, k)); var r := Vector3.UP.cross(f).normalized(); var up := f.cross(r).normalized().rotated(f, roll); body.beat = 0.05 + 0.5 * smoothstep(0.0, 0.45, k) - 0.35 * smoothstep(0.55, 1.0, k); body.dive = lerpf(-0.6, 0.8, k)
	body.global_transform = Transform3D(Basis(up.cross(f), up, f).scaled(Vector3.ONE * 0.95), p)
	var q := Vector3(p.x, 0.0, p.z)
	if not _broke and h > -7.0: _broke = true; breach[0].open(q + _way * 6.0, _way, 34.0, 17.0)
	if not _fell and k > 0.55 and h < 5.0:
		_fell = true; S.C.ride.struck(); breach[1].open(q + _way * 7.0, _way, 58.0, 30.0, -1.0)
		S.get_tree().call_group(&"audio", &"giant", &"call", q)
	if k > 1.15: _leap = -1.0; body.visible = false; body.process_mode = Node.PROCESS_MODE_DISABLED

func update(dt: float) -> void:
	for b in breach: b.update(dt)
	if _leap >= 0.0: _fly(dt)
	if _t < 0.0: return
	_t += dt; if _t > 5.6: away(); return
	_place(dt); var u := _up(); body.glow = 0.30 + 0.30 * u; _splash -= dt
	if S.fx and _splash <= 0.0 and (_t < 1.3 or _t > 3.7) and _t < 5.0:   # the sea opens for the wing and closes behind it
		_splash = 0.24; var p := body.global_position + Vector3(randf_range(-9.0, 9.0), 0.0, 7.0); p.y = S.C.watch.water(p); S.fx.splash_big(p, Sim.rider.vel * 0.5 + Vector3.UP * 2.0, 2.2)
func stops(p: Vector3) -> bool: return _t > 0.7 and _t < 5.0 and (p - body.global_position).dot(_shore()) < 1.2
func _shore() -> Vector3: return Vector3(_side * sin(TURN), 0, cos(TURN))
func struck(p: Vector3, v: Vector3) -> void:
	_hits += 1
	for n in get_tree().get_nodes_in_group(&"audio"): if n.has_method(&"giant_struck"): n.giant_struck(p, _hits)
	S.fx.sparks(p, -v * 0.15 + Vector3.UP * 4.0 + Sim.rider.vel * 0.8, 1.0); S.fx.tide_hit(p, Vector3.BACK, true); body.call_light(1.4)
