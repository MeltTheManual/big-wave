class_name WorldLife extends Node3D
## LIFE - frigate birds that sail high, terns that fly low over the water, two sailing boats far out, now and then dolphins, and small things on the beach for scale.
## All cheap: a few meshes, no physics, no allocation in _process.

class Bird:
	var node: MeshInstance3D
	var pos := Vector3.ZERO
	var yaw := 0.0
	var bank := 0.0
	var speed := 11.0
	var low := false
	var phase := 0.0
	var beat := 0.0          ## 0 = glides, 1 = flaps
	var next := 0.0
	var centre := Vector3.ZERO
	var radius := 60.0
	var turn := 1.0
	var seed := 0.0

var _birds: Array[Bird] = []
var _boats: Array[Node3D] = []
var _dol: Array[MeshInstance3D] = []
var _dol_t := -18.0
var _dol_pos := Vector3.ZERO
var _dol_dir := Vector3.RIGHT
var _r := RandomNumberGenerator.new()
var _t := 0.0

func _ready() -> void:
	_r.seed = 11
	for i in 5: _birds.append(_bird("frigate", false, i))
	for i in 5: _birds.append(_bird("tern", true, i + 5))
	for i in 2: var b := _thing("boat", 0, 0.45); get_node("../FarSea").add_child(b); b.position = [Vector3(-330, 0, -1250), Vector3(1500, 0, -2500)][i]; _boats.append(b)
	for i in 3: var d := _thing("dolphin", 2, 0.25); add_child(d); d.visible = false; _dol.append(d)
	_beach()

func _mat(kind: int, rough: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = preload("res://world/shaders/life.gdshader"); m.set_shader_parameter(&"kind", kind); m.set_shader_parameter(&"rough", rough); return m

func _mesh(n: String) -> Mesh:
	var s: Node = load("res://world/models/%s.glb" % n).instantiate(); var m: Mesh = (s.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh; s.free(); return m

func _thing(n: String, kind: int, rough: float) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = _mesh(n); i.material_override = _mat(kind, rough); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return i

func _bird(n: String, low: bool, k: int) -> Bird:
	var b := Bird.new(); b.node = _thing(n, 1, 0.8); add_child(b.node); b.low = low; b.seed = k * 1.7; b.phase = k * 2.1; b.turn = 1.0 if k % 2 == 0 else -1.0; b.radius = _r.randf_range(14, 40) if low else _r.randf_range(35, 80); b.speed = 10.0 if low else 9.0
	b.centre = Vector3(_r.randf_range(-150, 150), _r.randf_range(4, 9) if low else _r.randf_range(24, 58), _r.randf_range(-190, 60)); b.pos = b.centre + Vector3(b.radius, 0, 0); b.yaw = _r.randf() * TAU; return b

func _beach() -> void:
	## houses and a tower stand on the ground of the land; heights come from data/spots.json (src/spots.py)
	var coast: Node3D = get_node("../Coast"); var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/data/spots.json"))
	for a: Array in s.houses:
		var h := _thing(a[0], 0, 0.85); h.position = Vector3(a[1], a[2], a[3]); h.rotation.y = a[4]; coast.add_child(h)
	for k in 4:
		var l: Array = s.rocks[k]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _mesh("rock_%d" % k if k < 3 else "driftwood"); mm.instance_count = l.size()
		for i in l.size(): var q: Array = l[i]; mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(q[5], q[4], q[6])).scaled(Vector3.ONE * float(q[3])), Vector3(q[0], q[1], q[2])))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = _mat(0, 0.55 if k < 3 else 0.9); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; coast.add_child(mi)

func _process(d: float) -> void:
	if Sim.paused: return
	_t += d; var cam := Sim.cam_transform.origin
	for b in _birds: _fly(b, d, cam)
	for i in 2:
		var b := _boats[i]; b.position.x += (1.6 if i == 0 else -1.3) * d
		if absf(b.position.x) > 2600.0: b.position.x = -signf(b.position.x) * 2600.0      # out there it is a point in the haze
		b.basis = Basis.from_euler(Vector3(0.025 * sin(_t * 0.7 + i), (PI * 0.5 + 0.25) if i == 0 else -PI * 0.5 - 0.2, (0.16 + 0.035 * sin(_t * 0.53 + i * 2.0)) * (1.0 if i == 0 else -1.0))); b.position.y = 0.3 * sin(_t * 0.6 + i)
	_dolphins(d, cam)

func _fly(b: Bird, d: float, cam: Vector3) -> void:
	# the place that he circles moves with the rider, slowly for the high ones; a bird that is left too far behind comes back in front, out of sight
	var c := b.centre + Vector3(cam.x + 30.0 * sin(_t * 0.05 + b.seed), 6.0 * sin(_t * 0.09 + b.seed * 2.0) * (0.3 if b.low else 1.0), Sim.zone + 25.0 * cos(_t * 0.04 + b.seed)); var to := c - b.pos; var dist := Vector2(to.x, to.z).length()
	if dist > 420.0: b.pos = c + Vector3(signf(Sim.rider.vel.x) * 300.0, 0, -120.0); to = c - b.pos; dist = Vector2(to.x, to.z).length()
	var want := atan2(to.x, to.z) + b.turn * PI * 0.5 * clampf(b.radius / maxf(dist, 1.0), 0.0, 1.25); var e := wrapf(want - b.yaw, -PI, PI); var rate := clampf(e * 0.9, -0.55, 0.55); b.yaw += rate * d; b.bank = lerpf(b.bank, -rate * (1.0 if b.low else 1.15), 1.0 - exp(-2.5 * d))
	var sp := b.speed + clampf((dist - 110.0) * 0.12, 0.0, 14.0); b.pos += Vector3(sin(b.yaw), 0, cos(b.yaw)) * sp * d; var ground := 1.5
	if b.low: ground = 2.4
	var wa := Sim.wave_a      # crest z, height: every bird stays over the waves
	for i in range(0, wa.size() - 3, 4): var q := (b.pos.z - wa[i]) / 34.0; ground = maxf(ground, 2.4 + 1.25 * wa[i + 1] * exp(-q * q))
	b.pos.y = lerpf(b.pos.y, maxf(c.y, ground), 1.0 - exp(-(2.2 if b.pos.y < ground else 0.7) * d)); b.next -= d
	if b.next < 0.0: b.next = _r.randf_range(1.5, 4.5) if b.low else _r.randf_range(4.0, 12.0); b.beat = 1.0 if _r.randf() < (0.7 if b.low else 0.25) else 0.0
	var amp: float = lerpf(b.node.get_instance_shader_parameter(&"amp") if b.node.get_instance_shader_parameter(&"amp") != null else 0.0, b.beat * (0.9 if b.low else 0.75), 1.0 - exp(-3.0 * d)); b.phase += d * (17.0 if b.low else 8.5)
	b.node.set_instance_shader_parameter(&"amp", amp); b.node.set_instance_shader_parameter(&"phase", fposmod(b.phase, TAU)); b.node.global_transform = Transform3D(Basis.from_euler(Vector3(-0.05, b.yaw, b.bank), EULER_ORDER_YXZ), b.pos)

func _dolphins(d: float, cam: Vector3) -> void:
	_dol_t += d; const JUMP := 1.25; const GAP := 0.75
	if _dol_t > 13.0:   # next visit, on the sea side, far away
		_dol_t = -_r.randf_range(35.0, 80.0); var f := -Sim.cam_transform.basis.z; var a := atan2(f.x, -f.z) + _r.randf_range(-0.4, 0.4); a = clampf(a, -1.3, 1.3); var r := _r.randf_range(130.0, 230.0); _dol_pos = cam + Vector3(sin(a), 0, -cos(a)) * r; _dol_dir = Vector3(signf(_r.randf() - 0.5), 0, _r.randf_range(-0.35, 0.2)).normalized()
	for i in 3:
		var t := _dol_t - i * 0.55; var n := floorf(t / (JUMP + GAP)); var q := (t - n * (JUMP + GAP)) / JUMP; var on := t > 0.0 and n < 4.0 and q < 1.0 and Sim.rider.alert < 0.8; _dol[i].visible = on
		if not on: continue
		var y := 7.0 * q * (1.0 - q) * (0.85 + 0.15 * sin(i * 3.0 + n)) - 0.9; var fw := (_dol_dir * 6.5 + Vector3(0, 7.0 * (1.0 - 2.0 * q) / JUMP, 0)).normalized()
		_dol[i].global_transform = Transform3D(Basis.looking_at(-fw), _dol_pos + _dol_dir * (t * 6.2) + Vector3(-_dol_dir.z, 0, _dol_dir.x) * (i * 2.6 - 2.6) + Vector3(0, y, 0)); _dol[i].set_instance_shader_parameter(&"phase", _dol_t * 9.0 + i); _dol[i].set_instance_shader_parameter(&"amp", 0.7)

var _awake := true; var _level := 2
func birds(awake: bool) -> void: if awake != _awake: _awake = awake; apply_quality(_level)      ## at night they sleep
func apply_quality(level: int) -> void:
	_level = level
	for i in _birds.size(): _birds[i].node.visible = _awake and (level > 0 or i % 2 == 0)
