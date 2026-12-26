extends Node3D
## LIGHTS of the land: windows of the houses, a few lamps, and the lighthouse of Nalu on the cape with its turning beam. Child of `coast`. Cheap: 1 MultiMesh, 1 tower, 2 beams.
const TURN := 9.0                         ## s for one turn of the lamp
var tower := Vector3(-2010, 60, 60)       ## foot of the lighthouse, from data/spots.json
var power := 0.0
var _m: ShaderMaterial
var _b: ShaderMaterial
var _beam: Node3D

func _ready() -> void:
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/data/spots.json")); if s.has("lighthouse"): var t: Array = s.lighthouse; tower = Vector3(t[0], t[1], t[2])
	_m = ShaderMaterial.new(); _m.shader = preload("res://world/shaders/lamp.gdshader"); _b = ShaderMaterial.new(); _b.shader = preload("res://world/shaders/beam.gdshader")
	var pts: Array[Vector4] = []; var r := RandomNumberGenerator.new(); r.seed = 3
	for h: Array in s.houses: if h[0] != "tower": for i in 3: pts.append(Vector4(h[1] + (i - 1) * 2.6, float(h[2]) + 2.6, float(h[3]) - 4.6, r.randf_range(1.0, 1.5)))
	for l: Array in s.get("lamps", []): pts.append(Vector4(l[0], l[1], l[2], r.randf_range(0.7, 1.3)))
	var q := QuadMesh.new(); q.size = Vector2.ONE; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = pts.size() + 1
	for i in pts.size(): mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(pts[i].x, pts[i].y, pts[i].z))); mm.set_instance_custom_data(i, Color(pts[i].w, r.randf(), 0.0, 0.0))
	mm.set_instance_transform(pts.size(), Transform3D(Basis.IDENTITY, tower + Vector3(0, 21.5, 0))); mm.set_instance_custom_data(pts.size(), Color(1.0, 0.0, 1.0, 0.0)); mm.custom_aabb = AABB(Vector3(-3200, -10, -500), Vector3(6600, 500, 1800))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = _m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.sorting_offset = 30.0; add_child(mi)
	var tw := StandardMaterial3D.new(); tw.albedo_color = Color(0.62, 0.60, 0.58); tw.roughness = 0.9
	for a: Array in [[2.1, 3.0, 18.0, 9.0], [2.9, 2.9, 0.7, 18.3], [1.5, 1.5, 3.4, 20.3], [0.2, 2.0, 1.8, 22.9]]: var c := CylinderMesh.new(); c.top_radius = a[0]; c.bottom_radius = a[1]; c.height = a[2]; c.radial_segments = 20; c.rings = 1; var i := MeshInstance3D.new(); i.mesh = c; i.material_override = tw; i.position = tower + Vector3(0, a[3], 0); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i)
	_beam = Node3D.new(); _beam.position = tower + Vector3(0, 21.5, 0); add_child(_beam)
	for k in 2:   # two long thin fans, one behind the other: a crossed pair looks like a cone of light in thin mist
		for v in 2: var p := QuadMesh.new(); p.size = Vector2(1, 1); p.subdivide_depth = 28; var i := MeshInstance3D.new(); i.mesh = p; i.material_override = _b; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-2600, -200, -2600), Vector3(5200, 400, 5200)); i.rotation = Vector3(0, PI * k, 0); i.set_instance_shader_parameter(&"up", float(v)); _beam.add_child(i)

func set_power(p: float) -> void: power = p; visible = p > 0.01; _m.set_shader_parameter(&"power", p); _b.set_shader_parameter(&"power", p)
func _process(_d: float) -> void:
	if visible: var a := fposmod(Sim.time / TURN, 1.0) * TAU; _beam.rotation.y = a; _m.set_shader_parameter(&"turn", a)
