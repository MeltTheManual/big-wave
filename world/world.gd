class_name GameWorld extends Node3D
## WORLD - land, plants, surf at the beach, islands, birds, boats, sky, sun, air and the look of the picture.
## Everything on land hangs under `coast`, which follows the camera in x (0.9, with a bounded swing) and Sim.zone in z, so he can ride for ever.
## The sun never moves: light and shadow of the land are baked (world/src), only things near the camera use the shadow map.

const SWING := 400.0                          ## m: the most that the land can be to the left or right of the camera
const SUN := Vector3(1.0, 0.855, 0.66)        ## colour of the late sun, linear
const SUN_ENERGY := 2.7
const VALLEYS := [[-560, 20, 980, 520, 110, 0.30], [-600, 60, 1350, 620, 170, 0.34], [-640, 120, 1750, 700, 220, 0.34], [760, 20, 1000, 480, 110, 0.28], [800, 60, 1450, 600, 170, 0.32], [130, 30, 900, 360, 90, 0.22], [-1100, 30, 1000, 420, 120, 0.26], [-1500, 40, 900, 500, 130, 0.24], [1300, 40, 1150, 520, 110, 0.24], [-60, 160, 1900, 700, 180, 0.26], [330, 180, 2050, 700, 190, 0.26]]      ## x, y, z, width, height, strength
const SKY_LIGHT := Vector3(0.34, 0.46, 0.62)  ## mean light of the sky, linear

@onready var coast: Node3D = $Coast
@onready var far_sea: Node3D = $FarSea
@onready var sun: DirectionalLight3D = $Sun
@onready var env: Environment = $Env.environment
var sky_mat: ShaderMaterial
var _mats: Array[ShaderMaterial] = []
var _plants: Array[MultiMeshInstance3D] = []
var _mist: MultiMeshInstance3D
var _life: WorldLife
var _cam := Vector3.ZERO
const Moods := preload("res://world/moods.gd")
var mood := {}                       ## the light of this moment, see docs/gauntlet/progress_world.md
var _from := {}; var _to := {}; var _name := &"noon"; var _t := 1.0; var _len := 0.0; var _ext := {}

func _init() -> void: add_to_group(&"world")

func _ready() -> void:
	process_priority = -50   # after Sim, before the modules that draw
	RenderingServer.global_shader_parameter_set(&"g_sun_color", Vector4(SUN.x, SUN.y, SUN.z, SUN_ENERGY))
	sun.look_at_from_position(Sim.SUN_DIR * 100.0, Vector3.ZERO); sun.light_color = Color(SUN.x, SUN.y, SUN.z).linear_to_srgb(); sun.light_energy = SUN_ENERGY
	sky_mat = env.sky.sky_material
	_land(); _build_plants(); _surf(); _falls(); _build_mist(); _follow()
	var isl: Node3D = load("res://world/models/islets.glb").instantiate(); far_sea.add_child(isl)
	for i: MeshInstance3D in isl.find_children("*", "MeshInstance3D", true, false): i.material_override = mat("islet"); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_life = WorldLife.new(); _life.name = "Life"; add_child(_life)
	_lights = WorldLights.new(); _lights.name = "Lights"; coast.add_child(_lights)
	_ext = JSON.parse_string(FileAccess.get_file_as_string("res://world/data/moods.json")); _to = Moods.full(&"noon"); _publish_mood(_to, 1.0)
	if Shot.arg("mood") != "": apply_mood(StringName(Shot.arg("mood")), 0.0)
	_tell_late()

## --next=1 : takes the file with _n in its name when there is one (new versions under test)
static func _next(p: String) -> String: var q := p.get_basename() + "_n." + p.get_extension(); return q if Shot.arg("next") != "" and FileAccess.file_exists(q) or Shot.arg("next") != "" and ResourceLoader.exists(q) else p

func mat(shader: String, extra := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load(_next("res://world/shaders/%s.gdshader" % shader))
	m.set_shader_parameter(&"noise_tex", preload("res://world/tex/noise.png")); m.set_shader_parameter(&"clear_tex", preload("res://world/tex/sky_clear.hdr")); m.set_shader_parameter(&"sky_light", SKY_LIGHT)
	for k: StringName in extra: m.set_shader_parameter(k, extra[k])
	_mats.append(m); return m

func _land() -> void:
	var m := mat("land", {&"albedo_tex": load("res://world/tex/land_albedo.png"), &"light_tex": load("res://world/tex/land_light.png"), &"detail_tex": load("res://world/tex/foam.png"), &"sand_tex": load("res://world/tex/sand.png")})
	var land: Node3D = load("res://world/land.glb").instantiate(); land.name = "Land"; coast.add_child(land)
	for i: MeshInstance3D in land.find_children("*", "MeshInstance3D", true, false):
		i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED

func _multi(buffer: PackedFloat32Array, mesh: Mesh, m: Material, box: AABB, parent: Node3D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = buffer.size() / 16; mm.buffer = buffer; mm.custom_aabb = box
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(i); return i

func _build_plants() -> void:
	var m := mat("plants", {&"color_tex": load("res://world/tex/trees_color.png"), &"normal_tex": load("res://world/tex/trees_normal.png")})
	var q := QuadMesh.new(); q.size = Vector2.ONE; var qp: QuadMesh = q.duplicate(); qp.subdivide_depth = 3      # palms bend, so they need more points
	m.set_shader_parameter(&"fill", PackedFloat32Array(JSON.parse_string(FileAccess.get_file_as_string("res://world/data/plant_fill.json")) as Array))      # height of each plant in its cell of the atlas
	var f := FileAccess.open(_next("res://world/data/plants.bin"), FileAccess.READ)
	for s in 8:
		var n := f.get_32(); if n == 0: continue
		var b := f.get_buffer(n * 64).to_float32_array(); var lo := Vector3(1e9, 0, 1e9); var hi := Vector3(-1e9, 0, -1e9)
		for i in range(0, b.size(), 16): var p := Vector3(b[i + 3], b[i + 7], b[i + 11]); lo = lo.min(p); hi = hi.max(p)
		var np := 0; while np < n and b[np * 16 + 12] < 4.5: np += 1
		var box := AABB(lo - Vector3(20, 20, 20), hi - lo + Vector3(40, 60, 40)); if np > 0: _multi(b.slice(0, np * 16), qp, m, box, coast)
		if np < n: _plants.append(_multi(b.slice(np * 16), q, m, box, coast))

func _surf() -> void:
	## six rows of waves and one flat sheet of foam. The shader gives them their place, so the mesh has only numbers: UV = along (km), across; UV2 = row, kind
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var ix := PackedInt32Array(); var xs: PackedFloat32Array = []
	var x := -2900.0
	while x < 3700.0: xs.append(x); x += lerpf(1.6, 9.0, clampf((absf(x) - 650.0) / 1600.0, 0.0, 1.0))
	# transparent faces write no depth, so the order of the triangles is the order in the picture: first the flat sheet, then each wave from the land side to the sea side (he always looks from the sea)
	for row: int in [6, 0, 1, 2, 3, 4, 5]:
		var flat := row == 6; var nc := 4 if flat else 12; var base := v.size()
		for a in xs.size():
			for c in nc + 1: v.append(Vector3(xs[a], 0, 420)); uv.append(Vector2(xs[a] / 1000.0, float(c) / nc)); uv2.append(Vector2(row / 6.0, 1.0 if flat else 0.0))
		for c in range(nc - 1, -1, -1):
			for a in xs.size() - 1: var i := base + a * (nc + 1) + c; ix.append_array([i, i + nc + 1, i + 1, i + 1, i + nc + 1, i + nc + 2])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_TEX_UV2] = uv2; arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); am.custom_aabb = AABB(Vector3(-3000, -5, -400), Vector3(6800, 20, 1600))
	var mi := MeshInstance3D.new(); mi.name = "Surf"; mi.mesh = am; mi.material_override = mat("surf", {&"foam_tex": load("res://world/tex/foam.png")}); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; coast.add_child(mi)

func _falls() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var k := 0; var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://world/data/falls.json"))
	for path: Array in all:
		var pts: Array[Vector3] = []; var sun_: Array[float] = []
		for i in range(0, path.size(), 3): var p: Array = path[i]; pts.append(Vector3(p[0], p[1], p[2])); sun_.append(p[3])
		for s in 3: for i in range(1, pts.size() - 1): pts[i] = (pts[i - 1] + pts[i] * 2.0 + pts[i + 1]) * 0.25
		var len_ := 0.0; var total := 0.0
		for i in range(1, pts.size()): total += pts[i].distance_to(pts[i - 1])
		for i in pts.size():
			var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized(); var out := Vector3(-pts[i].x, 0, -pts[i].z).normalized(); out = (out - t * out.dot(t)).normalized(); var side := t.cross(out).normalized(); var w := lerpf(1.0, 3.2, float(i) / pts.size()) * (0.8 + 0.5 * fposmod(k * 0.37, 1.0))
			if i > 0: len_ += pts[i].distance_to(pts[i - 1])
			for e: float in [-1.0, 1.0]: st.set_color(Color(sun_[i], len_ / total, fposmod(k * 0.31, 1.0))); st.set_uv(Vector2(e * 0.5 + 0.5, len_)); st.add_vertex(pts[i] + side * e * w + out * 1.8 + Vector3(0, 1.0, 0))
			if i > 0: var b := k + i * 2; for q: int in [b - 2, b - 1, b, b, b - 1, b + 1]: st.add_index(q)
		k += pts.size() * 2
	if k == 0: return
	var mi := MeshInstance3D.new(); mi.name = "Falls"; mi.mesh = st.commit(); mi.material_override = mat("falls"); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; coast.add_child(mi)

static func shore_z(x: float) -> float:
	var w := smoothstep(-1050.0, -1900.0, x); var e := maxf(-x - 2350.0, 0.0); var k := smoothstep(1650.0, 2350.0, x); var f := maxf(x - 3000.0, 0.0)
	return 420.0 + (16.0 * sin(x * 0.0061 + 0.8) + 9.0 * sin(x * 0.0147 + 2.0) + 4.0 * sin(x * 0.041)) * (1.0 - 0.6 * w) - 640.0 * w + e * e * 0.0009 + e * 0.55 - 400.0 * k + f * f * 0.0009 + f * 0.3

func _build_mist() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 5; var b := PackedFloat32Array(); var x := -2650.0
	while x < 3000.0:
		var hd := smoothstep(-1250.0, -1750.0, x); var w := r.randf_range(130, 260); var h := r.randf_range(14, 34) * (1.0 + 0.7 * hd)
		b.append_array([w, 0, 0, x, 0, h, 0, -1.0, 0, 0, 1, shore_z(x) - r.randf_range(2, 26), r.randf(), r.randf_range(0.10, 0.28) * (1.0 + 0.4 * hd), 0, 0]); x += r.randf_range(45, 95)
	for v: Array in VALLEYS:   # still air full of light in the big valleys, one card behind the other
		b.append_array([v[3], 0, 0, v[0], 0, v[4], 0, v[1], 0, 0, 1, v[2], r.randf(), v[5] * 1.5, 1.0, 0])
	var q := QuadMesh.new(); q.size = Vector2.ONE; _mist = _multi(b, q, mat("mist"), AABB(Vector3(-3000, -5, -400), Vector3(6200, 460, 2600)), coast); _mist.name = "Mist"; _mist.sorting_offset = -50.0

func _process(d: float) -> void:
	_follow()
	if _rim and _rim.visible: _aim_rim()
	if _t < 1.0 and not Sim.paused:
		_t = minf(_t + d / maxf(_len, 0.01), 1.0); var k := _t * _t * (3.0 - 2.0 * _t); _publish_mood(Moods.blend(_from, _to, k), k)
		if _t >= 1.0: _settle()

# ------------------------------------------------ moods of the day
func _files(n: StringName) -> Array: return ["res://world/tex/sky_clear.hdr", "res://world/tex/sky_clouds.png", "res://world/tex/noon_mirror.hdr"] if n == &"noon" else ["res://world/tex/%s_clear.hdr" % n, "res://world/tex/%s_clouds.png" % n, "res://world/tex/%s_mirror.hdr" % n]
var _tex := {}                       ## name -> the three textures; only the present and the next mood stay loaded
## Loads the pictures of a mood in another thread. Call it some seconds before apply_mood.
func prepare_mood(n: StringName) -> void:
	if not _tex.has(n): for f: String in _files(n): if ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE: ResourceLoader.load_threaded_request(f)
func _pictures(n: StringName) -> Array:
	if not _tex.has(n):
		var l := []
		for f: String in _files(n): l.append(ResourceLoader.load_threaded_get(f) if ResourceLoader.load_threaded_get_status(f) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE else load(f))
		_tex[n] = l
	return _tex[n]
## Changes the light of the whole world: noon, dawn, sunset, night, sunrise. seconds = 0: at once.
func apply_mood(n: StringName, seconds: float) -> void:
	assert(Moods.MOODS.has(n)); prepare_mood(n)
	if seconds > 0.0: for f: String in _files(n): while not _tex.has(n) and ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await get_tree().process_frame
	if _t < 1.0: _t = 1.0; _publish_mood(_to, 1.0); _settle()          # a change that still runs jumps to its end
	if n == _name and mood.name == n and seconds > 0.0: return
	var a := _pictures(_name); var b := _pictures(n); _from = _to; _to = Moods.full(n); _was = _name; _name = n; _len = seconds
	for m in _mats: m.set_shader_parameter(&"clear_tex", a[0]); m.set_shader_parameter(&"clear_b", b[0])
	sky_mat.set_shader_parameter(&"clear_tex", a[0]); sky_mat.set_shader_parameter(&"cloud_tex", a[1]); sky_mat.set_shader_parameter(&"clear_b", b[0]); sky_mat.set_shader_parameter(&"cloud_b", b[1]); sky_mat.set_shader_parameter(&"gap_a", _from.gap); sky_mat.set_shader_parameter(&"gap_b", _to.gap); sky_mat.set_shader_parameter(&"gain_a", _from.sky_gain); sky_mat.set_shader_parameter(&"gain_b", _to.sky_gain)
	if seconds <= 0.0: _t = 1.0; _publish_mood(_to, 1.0); _settle()
	else: _t = 0.0; env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL    # the light of the sky follows in small steps, no hitch
var _was := &"noon"
## the change is done: the new sky is the only one, the old pictures go
func _settle() -> void:
	var b := _pictures(_name); for m in _mats: m.set_shader_parameter(&"clear_tex", b[0]); m.set_shader_parameter(&"sky_k", 0.0)
	sky_mat.set_shader_parameter(&"clear_tex", b[0]); sky_mat.set_shader_parameter(&"cloud_tex", b[1]); sky_mat.set_shader_parameter(&"cloud_b", null); sky_mat.set_shader_parameter(&"gap_a", _to.gap); sky_mat.set_shader_parameter(&"gain_a", _to.sky_gain); sky_mat.set_shader_parameter(&"sky_k", 0.0); env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	for n: StringName in _tex.keys(): if n != _name: _tex.erase(n)
func _publish_mood(m: Dictionary, k: float) -> void:
	mood = m.duplicate(); mood.name = _name; mood.from = _was; mood.k = k; var rs := RenderingServer; var c: Vector3 = m.sun_color; var sd: Vector3 = m.sun_dir
	rs.global_shader_parameter_set(&"g_sun_color", Vector4(c.x, c.y, c.z, m.sun_energy)); rs.global_shader_parameter_set(&"g_sun_dir", Vector4(sd.x, sd.y, sd.z, 0.0)); sun.look_at_from_position(sd * 100.0, Vector3.ZERO); sun.light_color = Color(c.x, c.y, c.z).linear_to_srgb(); sun.light_energy = m.sun_energy
	for q in _mats: q.set_shader_parameter(&"sky_k", k if k < 1.0 else 0.0); q.set_shader_parameter(&"haze_amount", m.haze); q.set_shader_parameter(&"haze_tint", m.haze_tint); q.set_shader_parameter(&"land_sun", m.land_sun); q.set_shader_parameter(&"land_tone", m.land_tone); q.set_shader_parameter(&"sky_light", m.land_sky); q.set_shader_parameter(&"tint", m.islet); q.set_shader_parameter(&"amount", m.mist)
	for q: String in ["disc", "disc_size", "stars", "sea_light", "sea_glow"]: sky_mat.set_shader_parameter(q, m[q])
	sky_mat.set_shader_parameter(&"moon", m.night); sky_mat.set_shader_parameter(&"sky_k", k if k < 1.0 else 0.0)
	_rim_of(m)
	if _lights: _lights.set_power(m.lamps)
	if _life: _life.birds(m.birds > 0.5)
	env.tonemap_exposure = m.exposure; env.tonemap_agx_contrast = m.contrast; env.tonemap_agx_white = m.white; env.adjustment_saturation = m.saturation; env.glow_intensity = m.glow; env.glow_hdr_threshold = m.glow_from; env.fog_density = m.fog_density; env.fog_light_color = Color(m.fog_color.x, m.fog_color.y, m.fog_color.z).linear_to_srgb()
	var fresh := _name == &"noon" and _was == &"noon"; mood.sky_a = null if fresh else _pictures(_was)[2] if k < 1.0 else _pictures(_name)[2]; mood.sky_b = null if fresh else _pictures(_name)[2]; mood.sky_mix = 0.0 if fresh or k >= 1.0 else k; mood.amb = PackedVector3Array()
	if not fresh: for i in 6: var p: Array = _ext[String(_was)].amb[i]; var q: Array = _ext[String(_name)].amb[i]; mood.amb.append(Vector3(p[0], p[1], p[2]).lerp(Vector3(q[0], q[1], q[2]), k))
	get_tree().call_group(&"mood_user", &"set_mood", mood)

func _follow() -> void:
	var c := get_viewport().get_camera_3d(); _cam = c.global_position if c else Sim.cam_transform.origin
	coast.position = Vector3(_cam.x - SWING * sin(_cam.x * 0.1 / SWING), 0.0, Sim.zone)
	far_sea.position = Vector3(_cam.x - 900.0 * sin(_cam.x * 0.03 / 900.0), 0.0, Sim.zone)

## 0 low, 1 medium, 2 high, 3 ultra
func apply_quality(level: int) -> void:
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	# the splits end at fixed places: 4.8 m (close views), 12.5 m (the rider in the chase view is 5.6 to 11 m away), 40 m (wave), then the rest
	var far_: float = [60.0, 90.0, 120.0, 160.0][level]; sun.directional_shadow_max_distance = far_; RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][level], true)
	sun.directional_shadow_split_1 = (12.5 if level == 0 else 4.8) / far_; sun.directional_shadow_split_2 = 12.5 / far_; sun.directional_shadow_split_3 = 40.0 / far_
	env.ssao_enabled = false; env.glow_enabled = true
	for p in _plants: p.multimesh.visible_instance_count = int(p.multimesh.instance_count * [0.35, 0.7, 1.0, 1.0][level])
	if _mist: _mist.visible = level > 0
	if _life: _life.apply_quality(level)
## modules that were loaded after the world get the present light too
func _tell_late() -> void:
	for i in 3: await get_tree().process_frame
	get_tree().call_group(&"mood_user", &"set_mood", mood)

## second light, only for the rider and the machines: always from behind them, a little toward the sun, so their edge glows against dark water
var _rim: DirectionalLight3D
const WorldLights := preload("res://world/lights.gd")
var _lights: Node3D
func _rim_of(m: Dictionary) -> void:
	if m.rim <= 0.001:
		if _rim: _rim.visible = false
		return
	if _rim == null: _rim = DirectionalLight3D.new(); _rim.name = "Rim"; _rim.light_cull_mask = 2 | 16; _rim.shadow_enabled = false; _rim.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(_rim)
	_rim.visible = true; _rim.light_color = Color(m.rim_color.x, m.rim_color.y, m.rim_color.z).linear_to_srgb(); _rim.light_energy = m.rim; _aim_rim()
func _aim_rim() -> void:
	var f := -Sim.cam_transform.basis.z; f.y = 0.0; f = f.normalized(); var s: Vector3 = mood.sun_dir; s.y = 0.0; _rim.look_at_from_position((f * 1.0 + s.normalized() * 0.55 + Vector3(0, 0.50, 0)) * 50.0, Vector3.ZERO)
