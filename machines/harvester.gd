class_name Harvester extends Node3D
## HARVESTER: factory ship of NAUTRA, 180 m. The mouth looks to +Z of this node, y = 0 is the water line. A tunnel goes through the whole ship: he rides in at the mouth (z = 88) and out at the stern (z = -88).
## mouth_open 0..1 (jaw with teeth and two side jaws), suck 0..1 (rings in the tunnel turn, light runs inwards), lights 0..1, broken 0..1 (lights go out in sections from the stern, it leans and sinks slowly).
## The way through: tunnel_length, tunnel_point(d), tunnel_dir(d), tunnel_half_width(d), tunnel_height(d), all in world space; d = metres from the mouth. The point lies on the calm water line.
## Marker3D in `falls` (water that falls: meta "width" in metres along the ship, or -1 = end of a drinking pipe at the water) and in `smoke` (tops of the organ pipes).

@export_range(0.0, 1.0) var lights := 1.0
@export_range(0.0, 1.0) var mouth_open := 1.0
@export_range(0.0, 1.0) var suck := 0.0
@export_range(0.0, 1.0) var broken := 0.0
@export var real_lights := true                     ## four real lamps in the mouth and tunnel (only when the camera is nearer than 250 m)
@export var far_distance := 420.0
@export var detail := 0                             ## 0 automatic, 1 far, 2 near
const PIVOT := {"jaw": Vector3(0, 24, 66), "cheek_l": Vector3(22.5, 0, 86), "cheek_r": Vector3(-22.5, 0, 86)}
var falls: Array[Marker3D] = []; var smoke: Array[Marker3D] = []; var tunnel_length := 176.0; var ship := Node3D.new()
var _p := {}; var _rest := {}; var _mats: Array[ShaderMaterial] = []; var _lamp_mats: Array[ShaderMaterial] = []; var _far: MeshInstance3D; var _path := PackedVector4Array(); var _omni: Array[OmniLight3D] = []; var _t := 0.0; var _run := 0.0; var _spin := 0.0; var _sec := PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1]); var _rotors: Array = []

func _ready() -> void:
	add_to_group("harvester"); add_child(ship); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://machines/model/harvester.json")); var src := (load("res://machines/model/harvester.glb") as PackedScene).instantiate()
	for c in src.find_children("*", "MeshInstance3D", true, false):
		var m := c as MeshInstance3D; var n := String(m.name); m.get_parent().remove_child(m); m.owner = null; ship.add_child(m); _p[n] = m; _rest[n] = m.position
		for i in m.mesh.get_surface_count(): var steel: bool = d.steel[n][i]; m.set_surface_override_material(i, _material(steel, m.position))
	src.free(); _far = _p["far"]; _p.erase("far"); _rotors = d.rotors
	for q: Array in d.path: _path.append(Vector4(q[0], q[1], q[2], q[3]))
	for q: Array in d.falls: var k := Marker3D.new(); k.name = "fall_%d" % falls.size(); k.position = Vector3(q[0], q[1], q[2]); k.set_meta("width", float(q[3])); ship.add_child(k); falls.append(k)
	var by := {}
	for q: Array in d.lamps:
		var kind := int(q[5]); var host: String = {4: "crane_a", 5: "crane_b", 6: "jaw", 7: "cheek_l", 8: "cheek_r"}.get(kind, "")
		if not by.has(host): by[host] = []
		(by[host] as Array).append(q)
		if kind == 3 and float(q[3]) == 0.9: var k := Marker3D.new(); k.name = "smoke_%d" % smoke.size(); k.position = Vector3(q[0], q[1], q[2]); ship.add_child(k); smoke.append(k)
	for h: String in by: _lamps(by[h], h)
	_text(); for i in 4: var o := OmniLight3D.new(); o.light_color = Color(1.0, 0.45, 0.13); o.omni_range = 34.0 if i else 46.0; o.position = [Vector3(0, 7, 93), Vector3(0, 6, 60), Vector3(-1, 6, 8), Vector3(0, 6, -56)][i]; o.omni_attenuation = 1.1; ship.add_child(o); _omni.append(o)
	update(0.0)

func _material(steel: bool, at: Vector3) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://machines/ship.gdshader"); var f := "ship_hull" if steel else "ship_trim"
	for n: String in ["albedo", "orm", "normal"]: m.set_shader_parameter("t_" + n, load("res://machines/tex/%s_%s.png" % [f, n]))
	m.set_shader_parameter("origin", at); m.set_shader_parameter("has_lights", 0.0 if steel else 1.0); _mats.append(m); return m

func _lamps(list: Array, host: String) -> void:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var o: Vector3 = _rest[host] if host != "" else Vector3.ZERO; var i := 0
	for q: Array in list:
		for k in 4: v.append(Vector3(q[0], q[1], q[2]) - o); uv.append(Vector2(k & 1, k >> 1)); u2.append(Vector2(float(q[3]), 0)); c.append(Color(clampf((float(q[4]) + 90.0) / 180.0, 0.0, 0.999), fposmod(i * 0.618, 1.0), 0))
		ix.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4 + 1, i * 4 + 3, i * 4 + 2]); i += 1
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = u2; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var sm := ShaderMaterial.new(); sm.shader = load("res://machines/ship_lamp.gdshader"); _lamp_mats.append(sm)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = sm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.extra_cull_margin = 20.0; mi.name = "lamps"; (ship if host == "" else _p[host] as Node3D).add_child(mi)

## Letters follow the side of the ship. r = place in ship_text.png (0..1)
func _text() -> void:
	var beam := func(z: float) -> float: return 23.5 - 4.5 * (1.0 - smoothstep(-90.0, -40.0, z)) + 0.5 * sin(z * 0.05)
	for q: Array in [[-68.0, 32.0, 9.9, 7.9, Rect2(24 / 2048.0, 8 / 1024.0, 2000 / 2048.0, 490 / 1024.0)], [74.5, 9.0, 11.0, 9.0, Rect2(20 / 2048.0, 532 / 1024.0, 480 / 2048.0, 480 / 1024.0)]]:
		for s: float in [1.0, -1.0]:
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r: Rect2 = q[4]
			for i in 9:
				var k := i / 8.0; var z: float = q[0] + (0.5 - k) * q[1] * s; var x: float = (beam.call(z) + 0.14) * s
				for j in 2: st.set_color(Color((z + 90.0) / 180.0, 1, 0)); st.set_normal(Vector3(s, 0, 0)); st.set_uv(Vector2(r.position.x + r.size.x * k, r.position.y + r.size.y * j)); st.add_vertex(Vector3(x, q[2] + (0.5 - j) * q[3], z))
			for i in 8:
				for t: int in [0, 2, 1, 1, 2, 3]: st.add_index(i * 2 + t)
			_label(st.commit(), Color(0.62, 0.62, 0.60), 0.30)
	var g := QuadMesh.new(); g.size = Vector2(9.5, 9.5); var l := _label(g, Color(1.0, 0.36, 0.06), 2.4); l.transform = Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(4.5, 60.2, -58.35)); var rr := Rect2(700 / 2048.0, 516 / 1024.0, 500 / 2048.0, 500 / 1024.0); var mdt := SurfaceTool.new(); mdt.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 4: mdt.set_color(Color(0.13, 1, 0)); mdt.set_normal(Vector3(0, 0, 1)); mdt.set_uv(rr.position + rr.size * Vector2(k & 1, k >> 1)); mdt.add_vertex(Vector3(((k & 1) - 0.5) * 9.0, (0.5 - (k >> 1)) * 9.0, 0))
	for t: int in [0, 1, 2, 1, 3, 2]: mdt.add_index(t)
	l.mesh = mdt.commit()
func _label(m: Mesh, c: Color, e: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = m; var sm := ShaderMaterial.new(); sm.shader = load("res://machines/ship_text.gdshader"); sm.set_shader_parameter("t_text", load("res://machines/tex/ship_text.png")); sm.set_shader_parameter("color", c); sm.set_shader_parameter("self_light", e); mi.material_override = sm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ship.add_child(mi); _lamp_mats.append(sm); return mi

func _at(d: float) -> Vector4: var k := clampf(d / 2.0, 0.0, _path.size() - 1.001); var i := int(k); return _path[i].lerp(_path[i + 1], k - i)      # z, centre x, half width, top
func tunnel_point(d: float) -> Vector3: var q := _at(d); return ship.global_transform * Vector3(q.y, 0, q.x)
func tunnel_dir(d: float) -> Vector3: return (tunnel_point(d + 1.0) - tunnel_point(d - 1.0)).normalized()
## free half width at the water line: ribs, and the blades of the turning rings, are already taken off
func tunnel_half_width(d: float) -> float:
	var q := _at(d); var w := q.z - 1.4
	for r: float in _rotors: w = minf(w, 8.9 + maxf(absf(q.x - r) - 2.5, 0.0) * 1.5)
	return w
func tunnel_height(d: float) -> float:
	var q := _at(d); var h := q.w - 1.2
	for r: float in _rotors: h = minf(h, 11.0 + maxf(absf(q.x - r) - 2.5, 0.0) * 1.5)
	return h
func _process(dt: float) -> void: update(dt)

func update(dt: float) -> void:
	_t += dt; _run += dt * (0.35 + 1.0 * suck); _spin += dt * (0.12 + 1.5 * suck) * (1.0 - broken); var near := true; var dist := 0.0; var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam: dist = cam.global_position.distance_to(global_position); near = dist * tan(deg_to_rad(cam.fov * 0.5)) / 0.52 < far_distance
	if detail > 0: near = detail == 2
	_far.visible = not near; for n: String in _p: (_p[n] as MeshInstance3D).visible = near
	var b := broken; var sink := smoothstep(0.35, 1.0, b); ship.transform = Transform3D(Basis(Vector3.BACK, 0.20 * sink) * Basis(Vector3.RIGHT, -0.085 * sink), Vector3(0, -15.0 * sink * sink + 0.12 * sin(_t * 0.4), 0))
	for i in 8:       # sections die from the stern to the bow, each one flickers first
		var th := 0.08 + 0.085 * ((i * 3) % 8 * 0.35 + i * 0.65); var x := (b - th) / 0.07; var on := 1.0 if x < 0.0 else 0.0 if x > 1.0 else float(sin(_t * 31.0 + i * 4.0) + sin(_t * 13.0 + i) > 1.6 * x - 0.6); _sec[i] = lights * on
	var tremble := suck * 0.004 * sin(_t * 23.0); var jw := lerpf(0.33, -0.05, clampf(mouth_open, 0.0, 1.0)) + 0.22 * sink + tremble; _put("jaw", Basis(Vector3.RIGHT, jw)); var ck := (1.0 - mouth_open) * 0.95; _put("cheek_l", Basis(Vector3.UP, -ck + tremble)); _put("cheek_r", Basis(Vector3.UP, ck - tremble))
	for i in 3: _put("rotor_%d" % i, Basis(Vector3.BACK, _spin * (1.0 if i % 2 == 0 else -1.0)))
	_put("crane_a", Basis(Vector3.UP, 0.05 * sin(_t * 0.11)) * Basis(Vector3.RIGHT, 0.55 * smoothstep(0.55, 0.85, b))); _put("crane_b", Basis(Vector3.UP, 0.04 * sin(_t * 0.09 + 1.0)) * Basis(Vector3.BACK, -0.7 * smoothstep(0.45, 0.8, b)))
	for m in _mats: m.set_shader_parameter("sec", _sec); m.set_shader_parameter("suck", suck); m.set_shader_parameter("run", _run)
	for m in _lamp_mats: m.set_shader_parameter("sec", _sec); m.set_shader_parameter("flick", smoothstep(0.05, 0.4, b))
	for i in 4: var o := _omni[i]; o.light_energy = [11.0, 5.0, 5.0, 5.0][i] * _sec[[7, 6, 4, 1][i]] * (1.0 + 0.5 * suck); o.visible = real_lights and near and dist < 250.0 and o.light_energy > 0.02
func _put(n: String, b: Basis) -> void: (_p[n] as Node3D).transform = Transform3D(b, _rest[n])

func test_view(v: String, st: Node3D) -> void:       # pictures for test_machines.gd
	lights = 1.0; mouth_open = 1.0; suck = 0.3; broken = 0.0; detail = 0; st.sea.visible = true; var night := func() -> void: st._stage(3, Vector3(-0.75, 0.30, -0.45), 0.45, 260.0, Color(0.62, 0.75, 1.0))
	var dawn := func() -> void: st._stage(1, Vector3(-0.80, 0.09, -0.52), 3.0, 260.0, Color(1.0, 0.60, 0.38))
	match v:
		"far_night": night.call(); st._look(Vector3(620, 3.0, 640), Vector3(0, 34, 0), 22.0)
		"far_dawn": dawn.call(); st._look(Vector3(620, 3.0, 640), Vector3(0, 34, 0), 22.0)
		"side_night": night.call(); st._look(Vector3(185, 9, 60), Vector3(0, 27, -2), 56.0)
		"side_dawn": dawn.call(); st._look(Vector3(185, 9, 60), Vector3(0, 27, -2), 56.0)
		"side_day": st._stage(2, Vector3(0.6, 0.55, 0.5), 3.0, 260.0); st._look(Vector3(185, 40, 60), Vector3(0, 27, -2), 56.0)
		"bow_night": night.call(); suck = 1.0; st._look(Vector3(-46, 5, 175), Vector3(1, 21, 70), 56.0)
		"bow_dawn": dawn.call(); st._look(Vector3(38, 4, 190), Vector3(0, 22, 60), 50.0)
		"mouth": night.call(); suck = 1.0; st._look(Vector3(2, 3.4, 128), Vector3(0, 8.5, 80), 66.0)
		"closed": night.call(); mouth_open = 0.0; st._look(Vector3(-30, 6, 160), Vector3(0, 12, 85), 50.0)
		"tunnel": night.call(); suck = 1.0; st._look(Vector3(1, 3.0, 70), Vector3(0, 3.8, 20), 74.0)
		"exit": dawn.call(); st._look(Vector3(-1.0, 3.0, -40), Vector3(0, 4.0, -90), 74.0)
		"stern": dawn.call(); st._look(Vector3(-70, 8, -190), Vector3(0, 26, -60), 50.0)
		"deck": st._stage(1, Vector3(-0.80, 0.22, -0.52), 3.0, 260.0, Color(1.0, 0.66, 0.45)); st._look(Vector3(44, 46, 74), Vector3(0, 28, 14), 52.0)
		"hull": dawn.call(); st._look(Vector3(62, 5, 20), Vector3(22, 14, -20), 56.0)
		"broken1": night.call(); broken = 0.42; st._look(Vector3(185, 9, 90), Vector3(0, 25, 0), 56.0)
		"broken2": dawn.call(); broken = 1.0; st._look(Vector3(185, 9, 90), Vector3(0, 22, 0), 56.0)
	for i in 3: update(0.05)
	await st._snap(v, 8)
