class_name Hound extends Node3D
## HOUND: gunboat of NAUTRA, 14 m. The bow looks to +Z of this node, y = 0 is the water line at rest. Place, heading and lean come from the node transform.
## All angles are radians in the space of the boat: yaw > 0 = to its left (+X), pitch > 0 = up. aim_at(p) and search_at(p) set them for a world place.
## engine_open 0..1 opens the doors over the engine: the hot heart inside is the place to hit (Marker3D "core", radius about 1.1 m).
## broken 0..1: up to 0.3 soot and flicker, then the doors, the radar and the mast go, the turret hangs, the boat lists and its stern sinks.
## Marker3D in `mark`: muzzle (its +Z is the way of the shot), core, lamp, smoke_1..4, spray_bow_l/r, spray_side_l/r, jet_l/r (their -Z is the way of the water).

@export var turret_yaw := 0.0                       ## -2.6 .. 2.6
@export var turret_pitch := 0.0                     ## -0.16 .. 0.7
@export_range(0.0, 1.0) var warning := 0.0          ## ring around the turret and gun sight, before the shot
@export_range(0.0, 1.0) var recoil := 0.0           ## 1 = barrel is all the way back
@export_range(0.0, 1.0) var engine_open := 0.0
@export_range(0.0, 1.0) var searchlight := 0.0      ## real light cone and glowing cone
@export var search_yaw := 0.0                       ## -0.9 .. 0.9: the eye slides in its slit
@export var search_pitch := -0.08                   ## -0.5 .. 0.3
@export var search_shadow := false                  ## the real cone throws shadows (costs more)
@export_range(0.0, 1.0) var light := 0.7            ## mast and deck lamps
@export_range(-1.0, 1.0) var steer := 0.0           ## jets turn
@export_range(0.0, 1.0) var throttle := 0.5
@export_range(0.0, 1.0) var broken := 0.0
@export_range(0.0, 1.0) var wet := 0.9
@export var far_distance := 110.0
@export var detail := 0                             ## 0 automatic, 1 far, 2 near
const MARKS := {"muzzle": Vector3(0, 1.56, 6.52), "core": Vector3(0, 0.95, -4.75), "lamp": Vector3(0, 1.725, 1.62), "smoke_1": Vector3(0, 1.3, -4.8), "smoke_2": Vector3(0.7, 2.3, -1.6), "smoke_3": Vector3(0.1, 1.9, 3.1), "smoke_4": Vector3(-1.5, 1.1, -5.9), "spray_bow_l": Vector3(0.95, 0.10, 4.0), "spray_bow_r": Vector3(-0.95, 0.10, 4.0), "spray_side_l": Vector3(1.60, -0.05, -1.5), "spray_side_r": Vector3(-1.60, -0.05, -1.5), "jet_l": Vector3(0.62, -0.10, -7.32), "jet_r": Vector3(-0.62, -0.10, -7.32)}
const HOST := {"gun": "turret", "barrel": "gun", "radar": "mast"}
var mark := {}; var mat: ShaderMaterial; var hot: ShaderMaterial; var red: ShaderMaterial; var lens: ShaderMaterial
var _p := {}; var _rest := {}; var _far: MeshInstance3D; var _hull := Node3D.new(); var _t := 0.0; var _spot := SpotLight3D.new(); var _cone := MeshInstance3D.new(); var _glow := OmniLight3D.new(); var _spin := 0.0

func _ready() -> void:
	add_to_group("hound"); add_child(_hull); var src := (load("res://machines/model/hound.glb") as PackedScene).instantiate(); var made: Array[ShaderMaterial] = []
	for i in 4: var m := ShaderMaterial.new(); m.shader = load("res://machines/mech.gdshader"); m.set_shader_parameter("light_color", Color(1.0, 0.38, 0.06)); m.set_shader_parameter("t_drops", load("res://machines/tex/drops.png")); m.set_shader_parameter("drop_scale", 2.6); m.set_shader_parameter("soot_scale", 1.1); made.append(m); for n: String in ["albedo", "orm", "normal"]: m.set_shader_parameter("t_" + n, load("res://machines/tex/hound_%s.png" % n))
	mat = made[0]; hot = made[1]; red = made[2]; lens = made[3]; lens.set_shader_parameter("lens", true); lens.set_shader_parameter("light_color", Color(1.0, 0.62, 0.28))
	for c in src.find_children("*", "MeshInstance3D", true, false):
		var m := c as MeshInstance3D; var n := String(m.name); m.get_parent().remove_child(m); m.owner = null; m.material_override = hot if n == "engine" else red if n == "turret" else lens if n == "eye" else mat
		if n == "far": _far = m; _hull.add_child(m)
		else: _p[n] = m; _rest[n] = m.position
	for n: String in _p: var host: Node3D = _p[HOST[n]] if HOST.has(n) else _hull; host.add_child(_p[n]); (_p[n] as Node3D).position = (_rest[n] as Vector3) - ((_rest[HOST[n]] as Vector3) if HOST.has(n) else Vector3.ZERO)
	src.free()
	for n: String in MARKS:
		var k := Marker3D.new(); k.name = n; var h := "barrel" if n == "muzzle" else "eye" if n == "lamp" else "nozzle_l" if n == "jet_l" else "nozzle_r" if n == "jet_r" else "turret" if n == "smoke_3" else ""; var host: Node3D = _p[h] if h != "" else _hull; host.add_child(k); k.position = (MARKS[n] as Vector3) - ((_rest[h] as Vector3) if h != "" else Vector3.ZERO); mark[n] = k
	_spot.light_color = Color(1.0, 0.72, 0.42); _spot.spot_range = 75.0; _spot.spot_angle = 8.5; _spot.spot_attenuation = 0.55; _spot.spot_angle_attenuation = 0.7; _spot.rotation = Vector3(0, PI, 0); _spot.position = Vector3(0, 0, 0.2); (_p["eye"] as Node3D).add_child(_spot)
	var cm := CylinderMesh.new(); cm.top_radius = 0.11; cm.bottom_radius = 5.2; cm.height = 36.0; cm.cap_top = false; cm.cap_bottom = false; cm.radial_segments = 40; cm.rings = 6; _cone.mesh = cm; var sm := ShaderMaterial.new(); sm.shader = load("res://machines/cone.gdshader"); _cone.material_override = sm; _cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _cone.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0, 18.1)); (_p["eye"] as Node3D).add_child(_cone)
	_glow.light_color = Color(1.0, 0.36, 0.06); _glow.omni_range = 6.0; _glow.position = Vector3(0, 1.55, -4.75); _hull.add_child(_glow); update(0.0)

func aim_at(p: Vector3) -> void: var q := _hull.global_transform.affine_inverse() * p - Vector3(0, 1.56, 3.35); turret_yaw = atan2(q.x, q.z); turret_pitch = atan2(q.y, Vector2(q.x, q.z).length())
func search_at(p: Vector3) -> void: var q := _hull.global_transform.affine_inverse() * p - Vector3(0, 1.725, 1.5); search_yaw = atan2(q.x, q.z); search_pitch = atan2(q.y, Vector2(q.x, q.z).length())
func _process(dt: float) -> void: update(dt)

func update(dt: float) -> void:
	_t += dt; _spin += dt * 1.9 * (1.0 - broken); var fly := maxf(broken - 0.3, 0.0) / 0.7; var sh := throttle * 0.002 * (1.0 - fly); var near := true; var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam and detail == 0: near = cam.global_position.distance_to(global_position) * tan(deg_to_rad(cam.fov * 0.5)) / 0.52 < far_distance
	elif detail == 1: near = false
	near = near or broken > 0.3; _far.visible = not near
	for n: String in _p: (_p[n] as MeshInstance3D).visible = near or n == "eye" or n == "turret"
	if not near: (_p["turret"] as Node3D).visible = false; (_p["eye"] as MeshInstance3D).visible = true
	_hull.transform = Transform3D(Basis(Vector3.BACK, 0.34 * fly * fly) * Basis(Vector3.RIGHT, -0.20 * fly * fly), Vector3(sin(_t * 71.0) * sh, sin(_t * 63.0) * sh - 1.15 * fly * fly, 0))
	var ty := clampf(turret_yaw, -2.6, 2.6); var tp := clampf(turret_pitch, -0.16, 0.7); _place("turret", Basis(Vector3.UP, ty) * Basis(Vector3.BACK, 0.22 * fly), Vector3(0, 0.10 * fly, 0)); _place("gun", Basis(Vector3.RIGHT, -tp + 0.30 * fly)); _place("barrel", Basis.IDENTITY, Vector3(0, 0, -0.62 * recoil))
	var o := maxf(engine_open, 0.12 * smoothstep(0.1, 0.3, broken)) * 1.75; _place("cover_l", Basis(Vector3.BACK, -o - 2.6 * fly), Vector3(1.6, 2.6 - 5.0 * fly, -0.6) * fly * 1.5); _place("cover_r", Basis(Vector3.BACK, o + 1.4 * fly) * Basis(Vector3.RIGHT, 2.1 * fly), Vector3(-1.1, 3.4 - 5.6 * fly, 0.8) * fly * 1.5)
	_place("nozzle_l", Basis(Vector3.UP, -steer * 0.36)); _place("nozzle_r", Basis(Vector3.UP, -steer * 0.36)); _place("mast", Basis(Vector3.RIGHT, -0.75 * smoothstep(0.2, 0.9, fly)) * Basis(Vector3.BACK, 0.35 * fly)); _place("radar", Basis(Vector3.UP, _spin))
	var sy := clampf(search_yaw, -0.9, 0.9); var sp := clampf(search_pitch, -0.5, 0.3); var slide := Vector3(0.66 * sin(sy) / sin(0.9), 0, -0.10 * absf(sin(sy))); _place("lamp", Basis(Vector3.UP, sy * 0.35), slide); _place("eye", Basis(Vector3.UP, sy) * Basis(Vector3.RIGHT, -sp), slide)
	var on := 1.0 - smoothstep(0.35, 0.6, broken); if broken > 0.03 and broken < 0.6: on *= 0.3 + 0.7 * float(sin(_t * 47.0) + sin(_t * 17.0) > 0.0)
	var pul := 0.7 + 0.3 * sin(_t * (8.0 + 22.0 * warning)); mat.set_shader_parameter("light", on * light * 3.0); red.set_shader_parameter("light", on * (0.5 * light + 11.0 * warning * pul)); var heat := clampf(engine_open * 1.4, 0.0, 1.0) * (0.85 + 0.15 * sin(_t * 13.0)) + 0.6 * fly * (1.0 - fly); hot.set_shader_parameter("light", 0.4 + 3.0 * heat); hot.set_shader_parameter("heat", heat); _glow.light_energy = 3.2 * heat; _glow.visible = heat > 0.02
	var s := searchlight * on; lens.set_shader_parameter("light", 0.35 * on + 3.0 * s); lens.set_shader_parameter("warning", clampf(s * 1.2, 0.0, 1.0)); _spot.visible = s > 0.01; _spot.light_energy = 70.0 * s; _spot.shadow_enabled = search_shadow; _cone.visible = s > 0.01; (_cone.material_override as ShaderMaterial).set_shader_parameter("power", 0.62 * s)
	for m: ShaderMaterial in [mat, hot, red]: m.set_shader_parameter("broken", broken); m.set_shader_parameter("wet", wet if m != hot else wet * 0.3)

func _place(n: String, b: Basis, off := Vector3.ZERO) -> void: var h := (_rest[HOST[n]] as Vector3) if HOST.has(n) else Vector3.ZERO; (_p[n] as Node3D).transform = Transform3D(b, (_rest[n] as Vector3) - h + off)

func test_view(v: String, st: Node3D) -> void:       # pictures for test_machines.gd
	broken = 0.0; warning = 0.0; turret_yaw = 0.0; turret_pitch = 0.05; recoil = 0.0; engine_open = 0.0; searchlight = 0.0; search_yaw = 0.0; search_pitch = -0.08; throttle = 0.0; detail = 2; light = 0.7; position = Vector3(0, 0.05, 0); rotation = Vector3(-0.04, 0, 0); st.sea.visible = true; st._stage(2, Vector3(-0.5, 0.55, 0.65), 3.2, 60.0)
	match v:
		"front": st._look(Vector3(7.5, 3.6, 13.5), Vector3(0.1, 1.1, 0.8), 40.0)
		"side": st._look(Vector3(19, 3.0, 0.2), Vector3(0, 1.3, 0.0), 42.0)
		"back": st._look(Vector3(-7.5, 5.6, -13.0), Vector3(0, 1.1, -1.0), 40.0)
		"top": st._look(Vector3(2.5, 17, -4.0), Vector3(0, 0.8, 0.2), 48.0)
		"face": searchlight = 0.6; search_yaw = 0.35; warning = 1.0; st._look(Vector3(2.6, 1.75, 9.4), Vector3(0.0, 1.55, 2.4), 40.0)
		"turret": turret_yaw = 0.7; turret_pitch = 0.25; warning = 1.0; recoil = 0.5; st._look(Vector3(-2.9, 3.3, 6.4), Vector3(0.2, 1.45, 3.3), 44.0)
		"engine": engine_open = 1.0; st._look(Vector3(-2.6, 4.6, -8.8), Vector3(0, 1.0, -4.6), 46.0)
		"cabin": st._look(Vector3(4.2, 2.9, 3.6), Vector3(0.2, 1.8, -0.4), 46.0)
		"night": searchlight = 1.0; search_yaw = 0.45; search_pitch = -0.06; light = 1.0; warning = 0.7; engine_open = 0.6; st._stage(3, Vector3(-0.6, 0.45, -0.5), 1.3, 80.0, Color(0.66, 0.78, 1.0)); st._look(Vector3(-8.5, 4.2, 15.0), Vector3(2.2, 1.3, 2.0), 48.0)
		"dusk": searchlight = 0.7; search_yaw = -0.3; st._stage(1, Vector3(-0.72, 0.10, -0.5), 3.0, 60.0, Color(1, 0.56, 0.34)); st._look(Vector3(7.0, 2.4, 14.0), Vector3(-0.6, 1.4, 0.8), 42.0)
		"far": detail = 1; st._look(Vector3(7.5, 3.6, 13.5), Vector3(0.1, 1.1, 0.8), 40.0)
		"broken1", "broken2", "broken3": broken = {"broken1": 0.28, "broken2": 0.55, "broken3": 0.95}[v]; st._look(Vector3(9.5, 5.6, 15.0), Vector3(0, 1.3, 0.0), 44.0)
	for i in 3: update(0.0)
	await st._snap(v, 8)
