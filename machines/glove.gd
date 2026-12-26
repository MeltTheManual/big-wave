class_name TideGlove extends Node3D
## TIDE GLOVE for the right forearm of the surfer. Own axes: +Z from the elbow to the hand, +Y = back of the arm, origin = elbow joint (bone "foreR").
## lights 0..5 (life: burning lamps, 4.5 = the fifth is weak), tide 0..1 (water in the glass), awake 0..1 (0 = dark, asleep), shot 0..1 (flash, set 1 at a shot: it dies by itself).
## Place: put this node under a BoneAttachment3D of bone "foreR" with transform = ON_ARM. The hand plate follows the wrist: set hand_turn = turn of bone "handR" against "foreR" (in the space of ON_ARM.basis), or call follow(skeleton).
## Marker3D in `mark`: muzzle (its +Z is the way of the shot), lamp_0 .. lamp_4, core.

@export_range(0.0, 5.0) var lights := 5.0
@export_range(0.0, 1.0) var tide := 0.4
@export_range(0.0, 1.0) var awake := 1.0
@export_range(0.0, 1.0) var shot := 0.0
@export_range(0.0, 1.0) var wet := 0.6
var hand_turn := Basis.IDENTITY
const WRIST := Vector3(0, 0, 0.2627)
## from glove space to the rest pose of the surfer, seen from the elbow joint
const ON_ARM := Transform3D(Vector3(0.816694, 0.0, 0.577322), Vector3(-0.278240, 0.876202, 0.393607), Vector3(-0.505778, -0.481949, 0.715482), Vector3.ZERO)
var mark := {}; var _p := {}; var _mat: ShaderMaterial; var _lamp: Array[ShaderMaterial] = []; var _core: ShaderMaterial; var _muz: ShaderMaterial; var _glass: ShaderMaterial; var _t := 0.0

func _ready() -> void:
	add_to_group("tide_glove"); var src := (load("res://machines/model/glove.glb") as PackedScene).instantiate(); _mat = _metal(); _core = ShaderMaterial.new(); _core.shader = load("res://machines/glove_core.gdshader"); _muz = ShaderMaterial.new(); _muz.shader = _core.shader; _muz.set_shader_parameter("muzzle", true); _glass = ShaderMaterial.new(); _glass.shader = load("res://machines/glove_glass.gdshader")
	for c in src.find_children("*", "MeshInstance3D", true, false):
		var m := c as MeshInstance3D; var n := String(m.name); m.get_parent().remove_child(m); m.owner = null
		if n == "far": m.free(); continue
		add_child(m); _p[n] = m; m.material_override = _core if n == "core" else _muz if n == "muzzle" else _glass if n == "glass" else _mat
	src.free()
	for i in 5: var m := _metal(); (_p["lamp_%d" % i] as MeshInstance3D).material_override = m; _lamp.append(m)
	for q: Array in [["muzzle", Vector3(0.0085, 0.0430, 0.346) - WRIST, "plate"], ["core", Vector3(0.0, 0.053, 0.14), ""]]: _mark(q[0], q[1], q[2])
	for i in 5: _mark("lamp_%d" % i, (_p["lamp_%d" % i] as MeshInstance3D).mesh.get_aabb().get_center(), "")
	update(0.0)
func _metal() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://machines/mech.gdshader"); m.set_shader_parameter("light_color", Color(0.10, 0.95, 0.78)); m.set_shader_parameter("t_drops", load("res://machines/tex/drops.png")); m.set_shader_parameter("drop_scale", 34.0)
	for n: String in ["albedo", "orm", "normal"]: m.set_shader_parameter("t_" + n, load("res://machines/tex/glove_%s.png" % n))
	return m
func _mark(n: String, p: Vector3, host: String) -> void: var k := Marker3D.new(); k.name = "at_" + n; (self if host == "" else _p[host] as Node3D).add_child(k); k.position = p; mark[n] = k
## Hand plate follows the wrist of the surfer.
func follow(sk: Skeleton3D) -> void:
	var a := sk.get_bone_global_pose(sk.find_bone("foreR")).basis.orthonormalized(); var b := sk.get_bone_global_pose(sk.find_bone("handR")).basis.orthonormalized(); hand_turn = ON_ARM.basis.inverse() * (a.inverse() * b) * ON_ARM.basis
func _process(dt: float) -> void: update(dt)
func update(dt: float) -> void:
	_t += dt; shot = maxf(0.0, shot - dt * 5.0); var h := Transform3D(hand_turn, WRIST); (_p["plate"] as Node3D).transform = h; (_p["muzzle"] as Node3D).transform = h; _mat.set_shader_parameter("wet", wet); _mat.set_shader_parameter("light", 1.2 * awake)
	for i in 5:
		var on := clampf(lights - i, 0.0, 1.0)
		if on > 0.0 and on < 1.0: on *= 0.45 + 0.55 * float(sin(_t * 21.0) > -0.2)
		_lamp[i].set_shader_parameter("light", awake * on * 4.0 + 0.02); _lamp[i].set_shader_parameter("wet", 0.0)
	for m: ShaderMaterial in [_core, _muz]: m.set_shader_parameter("tide", tide); m.set_shader_parameter("awake", awake); m.set_shader_parameter("shot", shot)
	_glass.set_shader_parameter("glow", awake * tide)

func test_view(v: String, st: Node3D) -> void:       # pictures for test_machines.gd: on the resting arm of the surfer
	if st.get_node_or_null("man") == null:
		var man := (load("res://surfer/model/surfer.glb") as PackedScene).instantiate(); man.name = "man"; st.add_child(man)
		for c in man.find_children("*", "MeshInstance3D", true, false): var m := c as MeshInstance3D; var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.50, 0.31, 0.21); sm.roughness = 0.55; m.material_override = sm; m.visible = String(m.name) == "body"
	transform = Transform3D(ON_ARM.basis, Vector3(-0.38348, 1.21847, 0.02026)); lights = 5.0; tide = 0.6; awake = 1.0; shot = 0.0; st.sea.position.y = -3.0; st._stage(2, Vector3(-0.75, 0.62, 0.35), 3.0, 5.0); var c := transform * Vector3(0, 0.02, 0.17); var g := transform.basis
	match v:
		"top": st._look(c + g * Vector3(0.10, 0.42, -0.05), c, 40.0)
		"out": st._look(c + g * Vector3(0.36, 0.24, 0.10), c, 40.0)
		"front": st._look(c + g * Vector3(0.12, 0.16, 0.42), c + g * Vector3(0, 0, 0.04), 40.0)
		"in": st._look(c + g * Vector3(-0.38, 0.18, 0.02), c, 40.0)
		"close": st._look(c + g * Vector3(0.12, 0.17, 0.03), c + g * Vector3(0.0, 0.03, -0.02), 44.0)
		"low": lights = 2.5; tide = 0.15; st._look(c + g * Vector3(0.24, 0.30, 0.06), c, 40.0)
		"asleep": awake = 0.0; st._look(c + g * Vector3(0.24, 0.30, 0.06), c, 40.0)
		"night": st._stage(3, Vector3(-0.4, 0.55, 0.5), 0.8, 5.0, Color(0.7, 0.82, 1)); tide = 1.0; st._look(c + g * Vector3(0.24, 0.30, 0.10), c, 40.0)
		"dusk": st._stage(1, Vector3(-0.72, 0.20, 0.45), 3.0, 5.0, Color(1, 0.60, 0.38)); st._look(c + g * Vector3(0.26, 0.26, 0.14), c, 40.0)
	for i in 3: update(0.0)
	await st._snap(v, 8)
