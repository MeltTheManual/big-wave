class_name RiderSki extends Node3D
## RIDER: jet ski of the NAUTRA guard, 3.2 m. The bow looks to +Z of this node, y = 0 is the water line at rest. Place, heading and lean come from the node transform.
## steer -1..1 (1 = to its left, +X: bar and jet turn), throttle 0..1 (jet, shaking), light 0..1, warning 0..1 (lights flash before it rams), broken 0..1 (soot, then the hood and the arch fly off).
## Marker3D children for the guard and for the water: hand_l, hand_r (turn with the bar), foot_l, foot_r, seat, look (between the eyes of the guard); spray_bow_l, spray_bow_r, spray_side_l, spray_side_r, jet (its -Z is the way of the water).

@export_range(-1.0, 1.0) var steer := 0.0
@export_range(0.0, 1.0) var throttle := 0.5
@export_range(0.0, 1.0) var light := 0.7
@export_range(0.0, 1.0) var warning := 0.0
@export_range(0.0, 1.0) var broken := 0.0
@export_range(0.0, 1.0) var wet := 0.9
@export var beams := true                          ## two real light cones in front (switch them off at noon)
@export var far_distance := 45.0
@export var detail := 0                            ## 0 automatic, 1 far, 2 near
var mat: ShaderMaterial; var mark := {}
const MARKS := {"hand_l": Vector3(0.318, 0.965, 0.180), "hand_r": Vector3(-0.318, 0.965, 0.180), "foot_l": Vector3(0.370, 0.085, 0.02), "foot_r": Vector3(-0.370, 0.085, 0.02), "seat": Vector3(0, 0.695, -0.30), "look": Vector3(0, 1.48, -0.12), "spray_bow_l": Vector3(0.30, 0.02, 1.02), "spray_bow_r": Vector3(-0.30, 0.02, 1.02), "spray_side_l": Vector3(0.47, -0.05, -0.55), "spray_side_r": Vector3(-0.47, -0.05, -0.55), "jet": Vector3(0, -0.115, -1.71)}
var _p := {}; var _rest := {}; var _far: MeshInstance3D; var _t := 0.0; var _s := 0.0; var _beam: Array[SpotLight3D] = []

func _ready() -> void:
	add_to_group("rider_ski"); var src := (load("res://machines/model/rider.glb") as PackedScene).instantiate(); mat = ShaderMaterial.new(); mat.shader = load("res://machines/mech.gdshader"); mat.set_shader_parameter("light_color", Color(1.0, 0.40, 0.07)); mat.set_shader_parameter("t_drops", load("res://machines/tex/drops.png")); mat.set_shader_parameter("drop_scale", 6.0); mat.set_shader_parameter("soot_scale", 4.0)
	for n: String in ["albedo", "orm", "normal"]: mat.set_shader_parameter("t_" + n, load("res://machines/tex/rider_%s.png" % n))
	for c in src.find_children("*", "MeshInstance3D", true, false):
		var m := c as MeshInstance3D; var n := String(m.name); m.get_parent().remove_child(m); m.owner = null; add_child(m); m.material_override = mat
		if n == "far": _far = m
		else: _p[n] = m; _rest[n] = m.position
	src.free()
	for n: String in MARKS:
		var k := Marker3D.new(); k.name = n; var host: Node3D = _p["bars"] if n.begins_with("hand") else _p["nozzle"] if n == "jet" else self; host.add_child(k); k.position = MARKS[n] - (host.position if host != self else Vector3.ZERO); mark[n] = k
	for s: float in [1.0, -1.0]: var b := SpotLight3D.new(); b.light_color = Color(1.0, 0.55, 0.22); b.spot_range = 26.0; b.spot_angle = 17.0; b.spot_attenuation = 0.8; b.position = Vector3(0.14 * s, 0.60, 1.42); b.rotation = Vector3(-0.09, PI - 0.05 * s, 0); add_child(b); _beam.append(b)
	update(0.0)

func _process(dt: float) -> void: update(dt)

func update(dt: float) -> void:
	_t += dt; _s += (steer - _s) * (1.0 - exp(-dt * 9.0)) if dt > 0.0 else steer - _s; var near := true; var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam and detail == 0: near = cam.global_position.distance_to(global_position) * tan(deg_to_rad(cam.fov * 0.5)) / 0.52 < far_distance
	elif detail == 1: near = false
	near = near or broken > 0.4; _far.visible = not near; var fly := maxf(broken - 0.4, 0.0) / 0.6; var sh := throttle * 0.0012
	for n: String in _p:
		var m := _p[n] as MeshInstance3D; m.visible = near; var bs := Basis.IDENTITY; var pos: Vector3 = _rest[n]
		if n == "bars": var ax := Vector3(0, 0.90, -0.42).normalized(); bs = Basis(ax, _s * 0.42); pos += Vector3(sin(_t * 91.0), sin(_t * 83.0), 0) * sh
		elif n == "nozzle": bs = Basis(Vector3.UP, -_s * 0.38)
		elif n == "hood": pos += Vector3(0, sin(_t * 97.0), 0) * sh * 0.6 + Vector3(0.5, 2.6 - 3.2 * fly, 0.7) * fly * 1.2; bs = Basis(Vector3(0.9, 0.2, 0.35).normalized(), fly * 4.5)
		elif n == "arch": pos += Vector3(-0.7, 1.9 - 2.8 * fly, -1.2) * fly; bs = Basis(Vector3(0.8, -0.3, 0.5).normalized(), -fly * 5.5)
		m.transform = Transform3D(bs, pos)
	var on := 1.0 - smoothstep(0.3, 0.55, broken); if broken > 0.03 and broken < 0.55: on *= 0.3 + 0.7 * float(sin(_t * 51.0) + sin(_t * 19.0) > 0.0)
	var fl := lerpf(1.0, 0.25 + 1.5 * float(fposmod(_t * 5.0, 1.0) < 0.55), warning); mat.set_shader_parameter("light", on * light * fl * (3.2 + 4.0 * warning)); mat.set_shader_parameter("broken", broken); mat.set_shader_parameter("wet", wet)
	for b in _beam: b.visible = beams and light * on > 0.02; b.light_energy = 7.0 * light * on * fl

func test_view(v: String, st: Node3D) -> void:       # pictures for test_machines.gd
	broken = 0.0; warning = 0.0; steer = 0.0; throttle = 0.0; detail = 2; beams = false; position = Vector3(0, 0.05, 0); rotation = Vector3(-0.05, 0, 0); st.sea.position.y = 0.0; st._stage(2, Vector3(-0.5, 0.55, 0.65), 3.2, 20.0)
	match v:
		"front": st._look(Vector3(2.1, 1.35, 3.3), Vector3(0.05, 0.42, 0.1), 38.0)
		"side": st._look(Vector3(4.6, 1.1, 0.1), Vector3(0, 0.50, 0.0), 36.0)
		"back": st._look(Vector3(-1.9, 1.9, -3.2), Vector3(0, 0.45, -0.1), 38.0)
		"top": st._look(Vector3(0.9, 4.0, -0.9), Vector3(0, 0.4, 0.05), 40.0)
		"bow": warning = 1.0; _t = 0.02; st._look(Vector3(0.75, 0.72, 2.75), Vector3(0.02, 0.45, 1.2), 36.0)
		"bars": steer = 0.7; st._look(Vector3(-0.55, 1.65, -0.85), Vector3(0.0, 0.88, 0.35), 46.0)
		"dusk": beams = true; light = 1.0; st._stage(1, Vector3(-0.72, 0.12, -0.5), 3.0, 20.0, Color(1, 0.62, 0.40)); st._look(Vector3(1.9, 0.75, 3.4), Vector3(0, 0.45, 0.2), 40.0)
		"far": detail = 1; st._look(Vector3(2.1, 1.35, 3.3), Vector3(0.05, 0.42, 0.1), 38.0)
		"under": position.y = 3.0; st._look(Vector3(1.4, 1.6, 2.4), Vector3(0, 3.0, 0.0), 46.0)
		"broken1", "broken2": broken = 0.35 if v == "broken1" else 0.6; st._look(Vector3(2.8, 2.0, 4.0), Vector3(0, 0.9, 0.0), 42.0)
	for i in 3: update(0.0)
	await st._snap(v, 8)
