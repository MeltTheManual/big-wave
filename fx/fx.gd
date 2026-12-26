extends Node3D
## FX - everything that flies: spray of the waves, plume, splashes, drops, and water on the lens.
## All flight is worked out on the graphics card from closed formulas. The CPU writes only short records: one per jet, one per moment of the rail, one per crown.
## Fight: splash_big, tide_shot / tide_move / tide_end, tide_hit, orange_ball / ball_move / ball_end / ball_back, sparks, smoke, spray_blade, dash, ring_light (all at the end of this file, code in act.gd). No call = no cost.
## For the integrator: await warm_up() behind the loading screen; apply_quality(level); lens_strength 0..1; refresh_light() after a change of the sky.

const JETS := 256
const COLS := 192
const CROWNS := 12
@export_range(0.0, 1.0) var lens_strength := 0.8
@export_range(0.0, 1.5) var density := 1.0

var _mats: Array[ShaderMaterial] = []      # all 3D materials
var _jet: MultiMeshInstance3D
var _jet_drop: MultiMeshInstance3D
var _plume: MultiMeshInstance3D
var _crown: MultiMeshInstance3D
var _veil: MultiMeshInstance3D
var _wave: MultiMeshInstance3D
var _wave_drop: MultiMeshInstance3D
var _lens: MultiMeshInstance2D
var _wash: ColorRect
var _img_jet: Image
var _tex_jet: ImageTexture
var _img_rail: Image
var _tex_rail: ImageTexture
var _img_crown: Image
var _tex_crown: ImageTexture
var _dirty_jet := false
var _dirty_crown := false
var _head := 0
var _col := 0
var _crown_i := 0
var _t := 1.0                             # own clock, see fx_time in spray.gdshaderinc
var _last_time := 0.0
var _rng := RandomNumberGenerator.new()
var _live_until := 0.0
var _plume_until := 0.0
var _crown_until := 0.0

var _pow := 0.0                           # power of the plume, sign = side
var _dir := Vector3.ZERO
var _wv := Vector3.ZERO                   # speed of the water under him, smooth
var _turn := 0.0
var _rail_s := 0.0
var _rail_p := Vector3.ZERO
var _col_t := 0.0
var _acc_jet := 0.0
var _acc_low := 0.0
var _acc_hand := 0.0
var _acc_drip := 0.0
var _acc_boil := 0.0
var _boil_foam := 0.0
var _deep := 0.0                          # greatest depth in this fall, m
var _drip := 0.0                          # s: how long water still runs from his body
var _spit := 0.0                          # s: the tube blows its air and mist out behind him
var _acc_spit := 0.0

var _rain_t := 0.0                        # the thrown water falls back and leaves foam: seconds since the hit, place (rest coordinate), reach, how many patches are left
var _rain_at := Vector2.ZERO
var _rain_reach := 0.0
var _rain_n := 0
var _ocean: Node = null
var _sit := 1.0
var _mode := &""
var _cam := Vector3.ZERO
var _slots := Vector4i(0, 1, 2, 3)
var _ev := PackedVector4Array([Vector4(-99, 0, 0, 0), Vector4(-99, 0, 0, 0), Vector4(-99, 0, 0, 0), Vector4(-99, 0, 0, 0)])
var _ev_i := 0
var _lens_t := 0.0
var _lens_last := -9.0
var _wash_t := -1.0
var _wash_amount := 0.0
var _wash_seed := 0.0
var _surfer: Node = null
var _level := 2
const Act := preload("res://fx/act.gd")
const Wreck := preload("res://fx/wreck.gd")
var act: Act
var _wreck: Wreck
var _tube_ago := 9.0                      # s since he was in the tube
var _mass := 0.0                          # s: the tube falls down on him, white water rolls over him
var _mass_acc := 0.0
var _mass_way := Vector3.ZERO
var _mass_way_z := 13.0
var _foot := 0.0
var _over: MultiMeshInstance3D            # the white water that goes over the camera
var _over_t := -1.0                       # s since the fall, -1 = off
var _over_out := -1.0                     # s since it opens
var _over_from := 0.12                    # s: from here it comes in
var _over_flow := 0.0
var _over_wait := -1.0                    # s: he has fallen in the tube or under the lip, the water comes when the wave closes over the camera
var _over_late := false
var _over_way := Vector2(0, -1)
var _over_seed := 0.0
var _calm := Shot.arg("calm") != ""       # reduced motion
var _sun := Vector3(2.7, 2.3085, 1.782)   # light of the noon, as measured in the joined game
var _up := Vector3(0.349129, 0.410019, 0.633438)
var _low := Vector3(0.369957, 0.482002, 0.606613)
var _glow := 0.0

func _ready() -> void:
	_rng.seed = 90210
	_img_jet = Image.create_empty(JETS, 6, false, Image.FORMAT_RGBAF); _tex_jet = ImageTexture.create_from_image(_img_jet)
	_img_rail = Image.create_empty(COLS, 4, false, Image.FORMAT_RGBAF); _tex_rail = ImageTexture.create_from_image(_img_rail)
	_img_crown = Image.create_empty(CROWNS, 5, false, Image.FORMAT_RGBAF); _tex_crown = ImageTexture.create_from_image(_img_crown)
	var strip := _grid(2, 6, -1.0, 1.0); var quad := _grid(2, 2, 0.0, 1.0); var veil := _grid(2, 9, -1.0, 1.0)
	_wave = _add("wave_sprite", strip, 0); _veil = _add("veil", veil, 1); _wave_drop = _add("wave_drop", quad, 2)
	_plume = _add("sheet", _grid(COLS - 2, 18, 0.0, float(COLS - 3)), 3); _crown = _add("sheet", _grid(97, 16, 0.0, 72.0), 4); _jet = _add("jet", strip, 5); _jet_drop = _add("jet_drop", quad, 6)
	_over = _add("over", quad, 127); _over.multimesh.instance_count = 1; _identity(_over.multimesh); _over.visible = false
	for n in ["foam_a", "foam_n"]: _mat(_over).set_shader_parameter(n, load("res://ocean/tex/%s.png" % n))
	if get_tree().root.has_meta(&"settings"): apply_settings(get_tree().root.get_meta(&"settings"))
	_mat(_plume).set_shader_parameter(&"hist", _tex_rail); _mat(_crown).set_shader_parameter(&"hist", _tex_crown); _mat(_crown).set_shader_parameter(&"crown", true)
	_mat(_jet).set_shader_parameter(&"rec", _tex_jet); _mat(_jet_drop).set_shader_parameter(&"rec", _tex_jet)
	_jet.multimesh.instance_count = JETS * 6
	_identity(_jet.multimesh)
	act = Act.new(); act.build(self); _wreck = Wreck.new(); _wreck.F = self
	var crest := _crest_table()
	for m in _mats: m.set_shader_parameter(&"tex_crest", crest)
	add_to_group(&"mood_user"); _make_lens(); apply_quality(2); refresh_light(); Sim.event.connect(_on_event); _clear()

func _mat(m: MultiMeshInstance3D) -> ShaderMaterial: return m.material_override as ShaderMaterial

## Grid of nx x ny points; VERTEX.x runs x0..x1, VERTEX.y runs 0..1.
func _grid(nx: int, ny: int, x0: float, x1: float) -> ArrayMesh:
	var v := PackedVector3Array(); var idx := PackedInt32Array()
	for y in ny:
		for x in nx: v.append(Vector3(lerpf(x0, x1, float(x) / (nx - 1)), float(y) / (ny - 1), 0.0))
	for y in ny - 1:
		for x in nx - 1: var i := y * nx + x; idx.append_array([i, i + 1, i + nx, i + 1, i + nx + 1, i + nx])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

func _add(shader: String, mesh: Mesh, order: int) -> MultiMeshInstance3D:
	var i := MultiMeshInstance3D.new(); i.name = "Fx" + str(order) + shader; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.custom_aabb = AABB(Vector3(-1e5, -1e4, -1e5), Vector3(2e5, 2e4, 2e5)); i.multimesh = mm
	var m := ShaderMaterial.new(); m.shader = load("res://fx/shaders/%s.gdshader" % shader); m.render_priority = order; i.material_override = m; i.layers = 8; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; i.extra_cull_margin = 16384.0
	for p in ["finger_p", "finger_n", "clump_p", "clump_n", "mist_p", "mist_n"]: if shader in ["jet", "wave_sprite"]: m.set_shader_parameter(p, load("res://fx/tex/%s.png" % p))
	if shader in ["jet", "wave_sprite"]: m.set_shader_parameter(&"tex_detail", load("res://fx/tex/sheet.png"))
	if shader in ["sheet", "veil"]: m.set_shader_parameter(&"tex_sheet", load("res://fx/tex/sheet.png"))
	_mats.append(m); add_child(i); return i

func _identity(mm: MultiMesh) -> void:
	var b := PackedFloat32Array(); b.resize(mm.instance_count * 12)
	for i in mm.instance_count: b[i * 12] = 1.0; b[i * 12 + 5] = 1.0; b[i * 12 + 10] = 1.0
	mm.buffer = b

## By breaking phase: where the highest point and the tip of the lip are on the profile. Taken from the shared wave table.
func _crest_table() -> ImageTexture:
	var o := Image.create_empty(192, 1, false, Image.FORMAT_RGBAF); var t: Image = Sim.table0.get_image() if Sim.table0 else null
	if t == null: return ImageTexture.create_from_image(o)
	var d := t.get_data().to_float32_array(); var tip := roundi((0.5 - 1.2 * 11.0 / 104.0) * 511.0)
	for r in 192:
		var m := 0; var best := -1.0
		for i in range(80, 300): var y := d[(r * 512 + i) * 4 + 1]; if y > best + 1e-5: best = y; m = i
		o.set_pixel(r, 0, Color(m / 511.0, best, d[(r * 512 + tip) * 4], d[(r * 512 + tip) * 4 + 1]))
	for r in range(44, -1, -1): if o.get_pixel(r, 0).g < 0.02: o.set_pixel(r, 0, o.get_pixel(r + 1, 0))
	return ImageTexture.create_from_image(o)

# ------------------------------------------------------------ the wave goes over the camera
func apply_settings(v: Dictionary) -> void: _calm = bool(v.get(&"calm", false)) or Shot.arg("calm") != ""

## Is there water over this place, or is it in the water?
func _under(p: Vector3) -> bool:
	if Sim.native == null: return false
	var c: PackedVector2Array = Sim.native.column(p.x, p.z); return c.size() > 0 and c[0].x > p.y

func _phase(p: Vector3) -> float: return float((Sim.native.surface(p.x, p.z) as Dictionary).get("b", 0.0)) if Sim.native else 0.0

func _over_start(from: float) -> void:
	_over_t = 0.0; _over_out = -1.0; _over_from = from; _over_flow = 0.0; _over_late = _over_wait > 0.05; _over_wait = -1.0; _mat(_over).set_shader_parameter(&"over", Vector4(0, 0, 0, _r()))
	var v := Sim.cam_transform.basis.inverse() * Vector3(0.0, -0.9, 0.55); var w := Vector2(v.x, v.y); _over_way = w.normalized() if w.length() > 0.2 else Vector2(0, -1); _over_seed = _r()

## Full from 0.35 s after the fall to 1.1 s; a little longer if the camera is still in the water, and later if he falls before the tube is closed. Then it opens in 0.25 s. While it is full, the other effects need not be drawn.
func _over_frame(d: float) -> void:
	var fell := Sim.rider.mode == &"wipeout"; var cam := Sim.cam_transform.origin
	if _over_wait >= 0.0: # the tube closes over the camera at the phase 0.85. The water comes a little before, so that this moment is never seen
		if _under(cam) and _phase(cam) > 0.80: _over_start(0.12 if _over_wait < 0.05 else 0.0)
		else: _over_wait = _over_wait + d if fell or _over_wait < 0.1 else -1.0
	if _over_t < 0.0: return
	_over_t += d; _over_flow += d * (0.10 if _calm else 1.0)
	if _over_out < 0.0 and ((not fell and _over_t > 0.1) or _over_t > 1.7 or (_over_t > 1.1 and not _under(cam)) or (_over_late and _over_t > 0.6 and _phase(cam) > 1.05)): _over_out = 0.0
	elif _over_out >= 0.0: _over_out += d
	var gone := _over_out / (0.4 if _calm else 0.25); var full := clampf((_over_t - _over_from) / 0.23, 0.0, 1.0); var m := _mat(_over)
	if gone >= 1.0: _over_t = -1.0; _over.visible = false; return
	_over.visible = full > 0.0; m.set_shader_parameter(&"over", Vector4(_over_flow, full, maxf(gone, 0.0), _over_seed)); m.set_shader_parameter(&"way", Vector4(_over_way.x, _over_way.y, 1.0 if _calm else 0.0, smoothstep(0.55, 1.25, _over_t)))
	if full >= 1.0 and gone < 0.0: for q: MultiMeshInstance3D in [_wave, _wave_drop, _veil, _jet, _jet_drop, _plume, _crown]: q.visible = false

# ------------------------------------------------------------ public
## 0 low, 1 medium, 2 high, 3 ultra
func apply_quality(level: int) -> void:
	_level = level; var share: float = [0.3, 0.5, 0.65, 1.2][level]; var per := int(3200 * share); var n1 := int(1700 * share); var n2 := int(1050 * share); var drops := int([8000, 20000, 46000, 90000][level]); var pj: int = [30, 80, 170, 300][level]; var pl: int = [2, 3, 5, 8][level]; var cl: int = [2, 2, 2, 3][level]
	_wave.multimesh.instance_count = per * 3; _wave_drop.multimesh.instance_count = drops * 5 / 4; _veil.multimesh.instance_count = 760 * 3; _jet_drop.multimesh.instance_count = JETS * pj
	_mat(_veil).set_shader_parameter(&"one_layer", level < 3); _mat(_crown).set_shader_parameter(&"near_fade", [7.0, 6.5, 6.0, 2.0][level]); _mat(_wave).set_shader_parameter(&"near_size", [0.16, 0.18, 0.20, 0.5][level])
	_mat(_jet).set_shader_parameter(&"parts", [3, 4, 4, 5][level]); _mat(_jet).set_shader_parameter(&"near_size", [0.18, 0.20, 0.21, 0.31][level]); _plume.multimesh.instance_count = pl; _crown.multimesh.instance_count = CROWNS * cl; _mat(_plume).set_shader_parameter(&"layers", pl); _mat(_crown).set_shader_parameter(&"layers", cl)
	for m: MultiMeshInstance3D in [_wave, _wave_drop, _veil, _jet_drop, _plume, _crown]: _identity(m.multimesh)
	_mat(_wave).set_shader_parameter(&"per_wave", per); _mat(_wave).set_shader_parameter(&"n1", n1); _mat(_wave).set_shader_parameter(&"n2", n2); _mat(_wave_drop).set_shader_parameter(&"per_wave", drops); _mat(_jet_drop).set_shader_parameter(&"per_jet", pj)
	for m in _mats: m.set_shader_parameter(&"amount", density * [1.5, 1.25, 1.0, 0.85][level])

## Takes the light of the scene: the first directional light, and the light of the sky from above and from the side.
func refresh_light() -> void:
	var world := get_tree().get_first_node_in_group(&"world")
	if world and world.get(&"mood") is Dictionary and not (world.get(&"mood") as Dictionary).is_empty(): set_mood(world.get(&"mood")); return
	var sun := Vector3(1.0, 0.92, 0.78) * 1.3; var up := Vector3(0.36, 0.48, 0.66); var low := Vector3(0.30, 0.36, 0.42)
	for l: DirectionalLight3D in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		if l.visible: var c := l.light_color.srgb_to_linear() * l.light_energy; sun = Vector3(c.r, c.g, c.b); break
	var w := get_world_3d(); var e: Environment = w.environment if w else null
	if e:
		var im := RenderingServer.environment_bake_panorama(e.get_rid(), true, Vector2i(32, 16))
		if im and not im.is_empty():
			var a := Color(0, 0, 0); var b := Color(0, 0, 0)
			for x in 32: a += im.get_pixel(x, 2) / 32.0; b += im.get_pixel(x, 9) / 32.0
			if a.get_luminance() > 0.001: up = Vector3(a.r, a.g, a.b) * e.ambient_light_energy; low = Vector3(b.r, b.g, b.b) * e.ambient_light_energy
	if Shot.arg("mem") != "": print("LIGHT sun ", sun, " up ", up, " low ", low)
	for m in _mats: m.set_shader_parameter(&"sun_light", sun); m.set_shader_parameter(&"sky_up", up); m.set_shader_parameter(&"sky_low", low)

## The light of the part of the story: world calls this while a mood changes (docs/gauntlet/progress_world.md). Noon = exactly the light as before.
func set_mood(m: Dictionary) -> void:
	var c: Vector3 = m.sun_color; var sun: Vector3 = c * float(m.sun_energy) * (m.foam_sun as Vector3); var tint: Vector3 = m.foam_tint; var up: Vector3 = _up * (m.sky_up as Vector3) / Vector3(0.34, 0.46, 0.62) * tint; var low: Vector3 = _low * (m.sky_low as Vector3) / Vector3(0.60, 0.70, 0.82) * tint
	for q in _mats: q.set_shader_parameter(&"sun_light", sun); q.set_shader_parameter(&"sky_up", up); q.set_shader_parameter(&"sky_low", low); q.set_shader_parameter(&"night", float(m.night))

## Draws every system for some frames in front of the camera, so that no shader is built during play. Call it behind the loading screen.
func warm_up() -> void:
	for i in 3: await get_tree().process_frame
	refresh_light(); var c := get_viewport().get_camera_3d(); var p := (c.global_position - c.global_basis.z * 8.0) if c else Vector3(0, 2, 0)
	for i in 6:
		jet(p, Vector3.UP, 4.0, Vector3.ZERO, 1.0, 0.3, 1.0, 0.1, Vector3.ZERO, 1.0); crown(p, Vector3.UP, Vector3.FORWARD, Vector3.ZERO, 4.0, 0.8); _wash_t = 0.2; _wash_amount = 0.3; _lens_add(0.3); act.warm(p); _over.visible = true; _mat(_over).set_shader_parameter(&"over", Vector4(0, 1, 0, 0)); await get_tree().process_frame
	_clear()

# ------------------------------------------------------------ records
## One jet: water that leaves p along dir with speed sp (fastest part), carried by the velocity `carry`.
func jet(p: Vector3, dir: Vector3, sp: float, carry: Vector3, life: float, spread: float, mass: float, dur := 0.03, src := Vector3.ZERO, drops := 0.6, drag := 0.7, mist := 1.0, radius := 0.12, late := 0.0, form := 0) -> void:
	var i := _head; _head = (_head + 1) % JETS; var m := _img_jet
	m.set_pixel(i, 0, Color(p.x, p.y, p.z, _t + late)); m.set_pixel(i, 1, Color(dir.x, dir.y, dir.z, sp)); m.set_pixel(i, 2, Color(carry.x, carry.y, carry.z, life)); m.set_pixel(i, 3, Color(spread, mass, dur, _rng.randf())); m.set_pixel(i, 4, Color(src.x, src.y, src.z, drops)); m.set_pixel(i, 5, Color(drag, form, mist, radius))
	_dirty_jet = true; _live_until = maxf(_live_until, _t + late + life * 1.8 + dur)

## A crown: the ring of water around a hit.
func crown(p: Vector3, up: Vector3, fwd: Vector3, carry: Vector3, sp: float, mass: float, size := 1.0, life := 1.0, fan := 0.0, blade := 0.0) -> void:
	var i := _crown_i; _crown_i = (_crown_i + 1) % CROWNS; var m := _img_crown
	m.set_pixel(i, 0, Color(p.x, p.y, p.z, _t)); m.set_pixel(i, 1, Color(up.x, up.y, up.z, sp)); m.set_pixel(i, 2, Color(carry.x, carry.y, carry.z, mass)); m.set_pixel(i, 3, Color(fwd.x, fwd.y, fwd.z, _rng.randf())); m.set_pixel(i, 4, Color(size, life, fan, blade)); _dirty_crown = true; _crown_until = maxf(_crown_until, _t + 1.4 * life)

func _clear() -> void:
	_img_jet.fill(Color(0, 0, 0, -1e4)); _img_crown.fill(Color(0, 0, 0, 0)); _img_rail.fill(Color(0, -5000, 0, 0))
	for i in COLS: _img_rail.set_pixel(i, 0, Color(0, -5000, 0, -1e4)); _img_rail.set_pixel(i, 2, Color(0, 0, 0, 0))
	for i in JETS: _img_jet.set_pixel(i, 3, Color(0, 0, 0, 0))
	_dirty_jet = true; _dirty_crown = true; _pow = 0.0; _drip = 0.0; _spit = 0.0; _rain_n = 0; _live_until = 0.0; _plume_until = 0.0; _crown_until = 0.0; _wash_t = -1.0; _rail_p = Vector3.ZERO; _acc_jet = 0.0; _tex_rail.update(_img_rail)
	for i in 4: _ev[i] = Vector4(-99, 0, 0, 0)
	_lens_last = -9.0; _lens_t = 0.0; if act: act.clear()
	_mass = 0.0; _over_t = -1.0; _over_wait = -1.0; if _over: _over.visible = false
	if _wreck: _wreck.clear()

func _g() -> float: return (_rng.randf() + _rng.randf() + _rng.randf() - 1.5) * 0.82
func _r() -> float: return _rng.randf()

# ------------------------------------------------------------ every frame
func _process(delta: float) -> void:
	if Sim.paused: return
	var d := Sim.time - _last_time; _last_time = Sim.time
	if d < -0.001 or d > 0.5: _clear(); d = 0.0; _cam = Sim.cam_transform.origin; _mode = Sim.rider.mode
	d = maxf(d, 0.0); _t += d
	if _t > 1500.0 and _t > _live_until and _t > _plume_until: _clear(); _t = 1.0
	_board(d); _slot_waves(); act.update(d); _wreck.update(d); _avalanche(d); _foot_foam(d)
	var gn := float(_ocean.get(&"night_glow")) if _get_ocean() and _ocean.get(&"night_glow") != null else 0.0
	if gn != _glow: _glow = gn; for m in _mats: m.set_shader_parameter(&"glow_n", gn)
	if _dirty_jet: _tex_jet.update(_img_jet); _dirty_jet = false
	if _dirty_crown: _tex_crown.update(_img_crown); _dirty_crown = false
	var cv := (Sim.cam_transform.origin - _cam) / maxf(d, 0.001); _cam = Sim.cam_transform.origin
	if Sim.cam_cut or cv.length() > 80.0: cv = Vector3.ZERO
	var r := Sim.rider; var see := 0.96; var k := r.pos + r.basis.y * 0.85
	if r.mode == &"wipeout": # the board flies away from him: keep the man visible, but the water may still pass in front of him
		see = 0.97; var hp: Variant = _surfer.get(&"hips") if _surfer and is_instance_valid(_surfer) else null; if hp is Vector3: k = hp
	see *= 1.0 - smoothstep(0.0, 0.25, _mass - 0.75)   # for a moment the white water may cover him
	var kv := Vector4(k.x, k.y, k.z, see)
	var tube_in := smoothstep(0.05, 0.6, float(r.tube.get("inside", 0.0)))
	for m in _mats: m.set_shader_parameter(&"fx_time", _t); m.set_shader_parameter(&"keep", kv); m.set_shader_parameter(&"cam_vel", cv); m.set_shader_parameter(&"tube_in", tube_in)
	_jet.visible = _t < _live_until; _jet_drop.visible = _jet.visible; _plume.visible = _t < _plume_until; _crown.visible = _t < _crown_until
	if _rain_n > 0: _rain(d)
	_lens_frame(delta); _over_frame(d)

## He falls in the tube: the roof comes down on him. A thick cloud round him and a wall of foam that rolls from the wave over him, while the wave changes behind it.
func _avalanche(d: float) -> void:
	var r := Sim.rider; _tube_ago = 0.0 if float(r.tube.get("inside", 0.0)) > 0.3 else _tube_ago + d
	if _mass <= 0.0: return
	_mass -= d; _mass_way = _mass_way.lerp(r.vel, 1.0 - exp(-d * 3.0)); var big := _level > 2; var on := smoothstep(0.35, 0.9, _mass); _mass_acc = minf(_mass_acc + d * (40.0 if big else 30.0) * on, 13.0); var c := Vector3(_mass_way.x * 0.88, 0.0, 10.0)
	while _mass_acc >= 1.0:
		_mass_acc -= 1.0; var q := _r(); var p: Vector3; var size: float
		if q < 0.62: p = r.pos + Vector3(signf(_mass_way.x) * (5.0 * _r() - 3.4), 0.1 + 1.3 * _r(), 1.3 * _g() + 0.3); size = 1.1 + 0.8 * _r()   # round him
		else: p = r.pos + Vector3(signf(_mass_way.x) * (10.0 * _r() - 5.5), 0.3 + 1.8 * _r(), -0.8 - 3.2 * _r()); size = 1.6 + 1.2 * _r()   # the wall that comes from the wave
		p.y = clampf(p.y, act.floor_at(p) + 0.2, r.pos.y + 3.2)
		jet(p, Vector3(0.5 * _g(), 1.0, 0.45 + 0.4 * _g()).normalized(), 3.0 + 4.5 * _r(), c, 0.95 + 0.5 * _r(), 0.2, 1.15, 0.03, c, 0.55, 0.9, 1.0, size, 0.0, 13)
		if _r() < 0.55: jet(p + Vector3.UP * 0.5, Vector3(0.7 * _g(), 1.1, 0.5 + 0.6 * _g()).normalized(), 7.0 + 6.0 * _r(), c, 0.95, 0.22, 3.6, 0.05, c, 1.0, 0.7, 0.3, 0.7)
		_tell_foam(p, 2.6, 1)

func _tell_foam(p: Vector3, reach: float, n: int) -> void:
	if not _get_ocean(): return
	var q := act._rest(p); for i in n: _ocean.call(&"add_foam", q + Vector2.from_angle(TAU * _r()) * reach * sqrt(_r()), reach * (0.45 + 0.4 * _r()), 1.0)

## The foot of a breaking wave near him: the water that the lip has hit is white.
func _foot_foam(d: float) -> void:
	_foot += d; if _foot < 0.10 or Sim.native == null: return
	_foot = 0.0; var a := Sim.wave_a; if a.size() < 32 or not _get_ocean(): return
	var i := _slots.x; if a[i * 4 + 1] < 4.0 or absf(a[i * 4] - Sim.rider.pos.z) > 60.0: return
	for n in 3:
		var x := Sim.rider.pos.x + 44.0 * (_r() - 0.5); var z := a[i * 4] + 5.0 * sin(x * 0.0113) + 3.0 * sin(x * 0.0271 + 1.3); var s: Dictionary = Sim.native.surface(x, z); var b := float(s.get("b", 0.0))
		if b > 0.84 and b < 1.12: _ocean.call(&"add_foam", Vector2(x, z + 5.5 + 4.0 * _r()), 1.3 + 1.5 * _r(), 0.85)

func _get_ocean() -> bool:
	if _ocean == null or not is_instance_valid(_ocean): _ocean = get_tree().get_first_node_in_group(&"ocean")
	return _ocean != null and _ocean.has_method(&"add_foam")

## Foam patches on the sea where a splash comes down again, the near ones first.
func _rain(d: float) -> void:
	_rain_t += d
	if _rain_t < 0.30 + 0.05 * (12 - _rain_n): return
	if not _get_ocean(): _rain_n = 0; return
	var q := 1.0 - _rain_n / 12.0; _ocean.call(&"add_foam", _rain_at + Vector2.from_angle(TAU * _r()) * _rain_reach * (0.25 + 0.75 * q) * (0.7 + 0.5 * _r()), 0.35 + 0.75 * _r(), 0.75 - 0.35 * q); _rain_n -= 1

## Which waves are big and near: at most three are drawn.
func _slot_waves() -> void:
	var a := Sim.wave_a; if a.size() < 32: return
	var n := 0; var s := [_slots.x, _slots.y, _slots.z] ; var best0 := 1e9; var best1 := 1e9; var best2 := 1e9; var i0 := 0; var i1 := 0; var i2 := 0; var z := Sim.cam_transform.origin.z
	for i in Sim.NWAVES:
		if a[i * 4 + 1] < 3.0: continue
		var q := absf(a[i * 4] - z); if q > 1100.0: continue
		n += 1
		if q < best0: best2 = best1; i2 = i1; best1 = best0; i1 = i0; best0 = q; i0 = i
		elif q < best1: best2 = best1; i2 = i1; best1 = q; i1 = i
		elif q < best2: best2 = q; i2 = i
	n = mini(n, 3); var v := Vector4i(i0, i1, i2, 0)
	if v != _slots or _wave.multimesh.visible_instance_count < 0:
		_slots = v
		for m: MultiMeshInstance3D in [_wave, _veil, _wave_drop]: _mat(m).set_shader_parameter(&"slots", v)
	_count(_wave, n, 3); _count(_veil, n, 3); _wave_drop.visible = n > 0

func _count(m: MultiMeshInstance3D, n: int, of: int) -> void:
	m.visible = n > 0; var c := m.multimesh.instance_count / of * n; if m.multimesh.visible_instance_count != c: m.multimesh.visible_instance_count = c

func _board(d: float) -> void:
	var r := Sim.rider; var v := r.vel; var up := r.basis.y; var nose := r.basis.z; var left := r.basis.x; var n := r.water_normal; _wv += (r.water_vel - _wv) * (1.0 - exp(-d * 6.0)); var w := _wv; var riding := r.mode == &"ride" or r.mode == &"tube"
	if d <= 0.0: return
	if r.mode != _mode:
		if r.mode == &"air": _drip = 1.4
		if _mode == &"wipeout": _drip = 1.2
		_mode = r.mode; _dir = Vector3.ZERO
	# how hard he turns: sideways acceleration of his path over the water
	var fl := Vector3(v.x, 0, v.z - w.z); var h := fl.normalized() if fl.length() > 0.5 else Vector3.ZERO; var tr := 0.0
	if _dir != Vector3.ZERO and h != Vector3.ZERO: tr = _dir.cross(h).y / d
	_dir = h; _turn += (clampf(tr, -4.0, 4.0) - _turn) * (1.0 - exp(-d * 10.0))
	var fast := smoothstep(3.0, 14.0, r.speed); var side := signf(r.steer) if absf(r.steer) > 0.05 else (signf(r.slip) if absf(r.slip) > 0.3 else signf(_pow)); if side == 0.0: side = 1.0
	var want := clampf(r.carve * (0.45 + 0.75 * absf(r.steer)) + absf(r.slip) * 0.05 + absf(_turn) * r.speed * 0.018 + absf(r.steer) * 0.22 - 0.09, 0.0, 1.0) * fast if riding else 0.0
	_pow += (side * want - _pow) * (1.0 - exp(-d * (13.0 if want > absf(_pow) else 7.0))); var pw := absf(_pow); var sg := signf(_pow) if pw > 0.001 else side; var out := (left - n * left.dot(n)).normalized() * sg
	# ---- the plume: one moment of the rail per 1/60 s
	var rail := r.pos - nose * 0.55 + left * (0.2 * sg) - up * 0.02; var tip := lerpf(2.6, 18.5, pow(pw, 0.75)); var carry := v * 0.36 + w * 0.45
	if riding:
		if _rail_p == Vector3.ZERO or _rail_p.distance_to(rail) > 4.0: _rail_p = rail; _col = (_col + 1) % COLS; _rail_put(rail, out, 0.0, carry, 0.0, n)
		_rail_s += _rail_p.distance_to(rail); _rail_p = rail; _col_t += d
		if _col_t >= 1.0 / 60.0 - 0.001: _col_t = minf(_col_t - 1.0 / 60.0, 1.0 / 60.0); _col = (_col + 1) % COLS
		_rail_put(rail, out, tip, carry, smoothstep(0.04, 0.55, pw) * (0.35 + 0.65 * pw), n)
		if pw > 0.04: _plume_until = _t + 1.3
	elif _rail_p != Vector3.ZERO: _col = (_col + 1) % COLS; _rail_put(_rail_p, out, 0.0, carry, 0.0, n); _rail_p = Vector3.ZERO
	if _t < _plume_until: _tex_rail.update(_img_rail); _mat(_plume).set_shader_parameter(&"head", _col)
	if riding:
		# ---- single jets of very different length over the sheet
		_acc_jet = minf(_acc_jet + d * lerpf(0.0, 24.0, pw) * float(pw > 0.05), 4.0)
		while _acc_jet >= 1.0:
			_acc_jet -= 1.0; var el := 0.46 + 0.44 * pw + 0.30 * _g() + 0.12 * _r(); var l := 0.35 + 0.95 * pow(_r(), 1.5); var dr := (out * cos(el) + (n * 0.55 + Vector3.UP * 0.45) * sin(el) + nose * (-0.12 + 0.35 * _g())).normalized()
			jet(rail - v * (d * _r()) + nose * (0.45 * _r() - 0.2), dr, tip * 0.95 * l, carry, lerpf(0.42, 0.95, pw) * (0.7 + 0.4 * l), lerpf(0.13, 0.22, pw) * (0.7 + 0.6 * _r()), lerpf(0.35, 2.6, pw) * (0.5 + 0.6 * l), 0.05, v, 0.25 + 0.6 * pw, 0.55, 0.12 + 0.2 * pw)
		# ---- bow and tail: low short water, always there at speed
		_acc_low = minf(_acc_low + d * 44.0 * fast, 3.0)
		while _acc_low >= 1.0:
			_acc_low -= 1.0; var tail := _r() < 0.45; var sd := -1.0 if _r() < 0.5 else 1.0; var sp := (2.0 + 2.6 * _r()) * (0.5 + 0.5 * fast)
			if tail: jet(r.pos - nose * 0.88 + left * (0.1 * _g()), (n * 0.9 - nose * 0.4 + left * (0.7 * _g())).normalized(), sp * 1.25, v * 0.5 + w * 0.3, 0.48, 0.26, 0.55, 0.04, v, 0.8, 0.8, 0.15, 0.12)
			else: jet(r.pos + nose * (0.35 - 0.5 * _r()) + left * (sd * 0.22), (left * sd * 0.9 + n * 0.5 + nose * 0.15).normalized(), sp, v * 0.62 + w * 0.2, 0.38, 0.28, 0.24, 0.04, v, 0.8, 0.9, 0.1, 0.08)
	# ---- hand in the water
	if _surfer == null or not is_instance_valid(_surfer): _surfer = get_tree().get_first_node_in_group(&"surfer") if Engine.get_process_frames() % 60 == 0 else null
	if _surfer and riding and r.speed > 4.0:
		var hw: Variant = _surfer.get(&"hand_water")
		if hw is float and hw > 0.05:
			_acc_hand = minf(_acc_hand + d * 34.0 * hw * fast, 3.0)
			while _acc_hand >= 1.0:
				_acc_hand -= 1.0; var hl: Vector3 = _surfer.get(&"hand_l"); var hr: Vector3 = _surfer.get(&"hand_r"); var q := hl if (hl - r.pos).dot(n) < (hr - r.pos).dot(n) else hr
				jet(q, (n * 0.8 + left * (0.5 * _g()) - v.normalized() * 0.35).normalized(), 2.6 + 3.0 * _r(), v * 0.42 + w * 0.4, 0.50, 0.24, 0.55 * hw, 0.03, v, 0.45, 0.8, 0.2, 0.06)
	# ---- water runs from his body after the start of a jump, a fall, or when he stands up
	if _sit > 0.6 and r.sit <= 0.6: _drip = maxf(_drip, 1.5)
	if _sit < 0.35 and r.sit >= 0.35 and riding: _sit_down(r)
	_sit = r.sit; _drip = maxf(0.0, _drip - d)
	if _drip > 0.0:
		_acc_drip = minf(_acc_drip + d * 26.0 * minf(_drip, 1.0), 2.0)
		while _acc_drip >= 1.0: _acc_drip -= 1.0; jet(r.pos + up * (0.2 + 1.0 * _r()) + left * (0.25 * _g()), Vector3(_g(), 0.25, _g()).normalized(), 0.9, v * 0.96, 0.62, 1.0, 0.0001, 0.05, v, 0.34, 0.4, 0.0, 0.25)
	if _spit > 0.0: # the tube blows its air out: a fast, thin stream of mist and drops. It swells for a quarter of a second and gets thin again
		_spit -= d; var on := smoothstep(0.0, 0.30, 0.95 - _spit) * smoothstep(0.0, 0.45, _spit); _acc_spit = minf(_acc_spit + d * 70.0, 4.0); var toward := Vector3(signf(v.x), 0, 0)
		while _acc_spit >= 1.0:
			_acc_spit -= 1.0; var q := r.pos + toward * (3.0 * _r() - 2.5) + Vector3(0, 0.5 + 2.4 * _r(), 1.2 * _g() + 1.3); var go := (toward + Vector3(0, 0.12 * _g() + 0.03, 0.12 * _g())).normalized(); var ca := Vector3(v.x * 0.55, 0.3, 13.0); var sr := Vector3(v.x * 0.5, 0, 13.0)
			if _r() < 0.6: jet(q, go, 12.0 + 18.0 * _r(), ca, 0.6 + 0.6 * _r(), 0.13, 0.36 * on, 0.07, sr, on, 0.6, 0.1, 0.9)   # hundreds of drops
			else: jet(q, go, 9.0 + 16.0 * _r(), ca, 0.55 + 0.35 * _r(), 0.09, 0.75 * on, 0.06, sr, 0.0, 0.9, 1.7, 0.8, 0.0, 2)   # thin mist between them
	var fall: Dictionary = r.get("fall") if r.get("fall") is Dictionary else {}
	if fall.is_empty(): _deep = 0.0
	elif float(fall.get("depth", 0.0)) > _deep: _deep = float(fall.get("depth", 0.0))
	elif _deep > 0.35 and float(fall.get("depth", 0.0)) < 0.18 and float(fall.get("hit", 0.0)) > 0.5: _deep = -9.0; _surface(r.pos, v)
	if r.mode == &"wipeout" and r.mode_time < 1.6 and (fall.is_empty() or (float(fall.get("hit", -1.0)) >= 0.0 and float(fall.get("depth", 0.0)) < 0.7)):   # he is pulled through the water: it boils
		_acc_boil = minf(_acc_boil + d * (46.0 if _level > 2 else 30.0) * smoothstep(1.1, 0.0, r.mode_time), 3.0)
		while _acc_boil >= 1.0: # drops and small jets where a part of him cuts the water, foam that wells up
			_acc_boil -= 1.0; jet(r.pos + Vector3(_g() * 1.0, 0.05, _g() * 1.0), Vector3(0.7 * _g(), 1.1, 0.7 * _g()).normalized(), 2.0 + 4.5 * _r(), v * 0.5 + w * 0.4, 0.6, 0.42, 0.30, 0.08, v * 0.4, 0.9, 0.7, 0.1, 0.35)
		_boil_foam += d
		if _boil_foam > 0.09 and _get_ocean(): _boil_foam = 0.0; _ocean.call(&"add_foam", r.rest + Vector2(0.8 * _g(), 0.8 * _g()), 0.5 + 0.8 * _r(), 0.8)

func _rail_put(p: Vector3, out: Vector3, tip: float, carry: Vector3, power: float, n: Vector3) -> void:
	var m := _img_rail; var u := (n * 0.55 + Vector3.UP * 0.45).normalized()
	m.set_pixel(_col, 0, Color(p.x, p.y, p.z, _t)); m.set_pixel(_col, 1, Color(out.x, out.y, out.z, tip)); m.set_pixel(_col, 2, Color(carry.x, carry.y, carry.z, power)); m.set_pixel(_col, 3, Color(u.x, u.y, u.z, _rail_s))

# ------------------------------------------------------------ events
func _on_event(type: StringName, e: Dictionary) -> void:
	match type:
		&"land": _splash(_v(e, "pos", Sim.rider.pos), _v(e, "vel", Sim.rider.vel), clampf((float(e.get("impact", 8.0)) - 2.0) / 14.0, 0.15, 1.25) * (1.25 if e.get("quality", "") == "rough" else 1.0))
		&"takeoff": _takeoff(e)
		&"wipeout":
			_drip = 1.0; if _tube_ago < 0.9 or (Sim.rider.H > 4.0 and Sim.rider.b > 0.55): _mass = 1.45; _mass_acc = 12.0; _mass_way = _v(e, "vel", Sim.rider.vel); _over_wait = 0.0
			if Sim.native == null: _burst(_v(e, "pos", Sim.rider.pos), _v(e, "vel", Sim.rider.vel))   # a recorded ride has no wipeHit
		&"lipHit":
			var p := _v(e, "pos", Sim.rider.pos)
			for i in 9: jet(p, Vector3(_g(), 0.9, _g()).normalized(), 5.0 + 7.0 * _r(), Sim.rider.vel * 0.35 + Vector3.UP, 0.7, 0.22, 1.3, 0.05, Sim.rider.vel * 0.4, 0.6)
		&"tubeOut": if e.get("spit", true): _spit = 0.95
		&"lens": lens(float(e.get("amount", 0.5)))
		&"wipeHit": _burst(_v(e, "pos", Sim.rider.pos), _v(e, "vel", Sim.rider.vel), clampf(float(e.get("power", 0.8)), 0.0, 1.0), float(e.get("white", 0.0))); _drip = 1.0
		&"respawn": _clear()

func _v(e: Dictionary, k: String, def: Vector3) -> Vector3:
	var a: Variant = e.get(k)
	if a is Vector3: return a
	if a is Array and a.size() >= 3: return Vector3(a[0], a[1], a[2])
	return def

## A hit on the water: a crown, a few groups of tall jets of very different length, a low skirt, and a cloud that stays. No two are alike.
func _splash(p: Vector3, vel: Vector3, power: float, late := 0.0) -> void:
	var r := Sim.rider; var n := r.water_normal; var w := r.water_vel; var rel := vel - w; rel -= n * minf(0.0, rel.dot(n)); var sp := rel.length(); var u := (n + Vector3.UP * 0.7).normalized(); var side := u.cross(rel.normalized() if sp > 0.5 else r.basis.z).normalized(); var fwd := side.cross(u); var fast := clampf(sp / 16.0, 0.0, 1.0)
	var s := (0.45 + 0.72 * power) * (0.9 + 0.2 * _r()); var base := w * 0.8 + rel * 0.22; var src := w * 0.8 + rel * 0.85
	if late <= 0.0:
		_rain_t = 0.0; _rain_at = r.rest; _rain_reach = 4.2 * s; _rain_n = 12
		crown(p, u, fwd, base, 12.5 * s, 0.6 + 0.5 * power)
		if _level > 2 or power < 1.0: crown(p + src * 0.05, u, fwd, base * 1.1, 8.5 * s, 0.6 + 0.4 * power)
	p -= rel * 0.045   # most of it stands in his track, so that he comes out of it
	var az := TAU * _r(); var groups := 4 + int(_r() * 2.0 + power)
	for g in groups:
		az += TAU / groups * (0.6 + 0.8 * _r()); var tall := g == 0; var len := 0.78 + 0.30 * _r() if tall else 0.35 + 0.9 * pow(_r(), 1.6); var el0 := 1.0 + 0.35 * _r() if tall else 0.45 + 0.7 * _r(); var when := late + (0.0 if tall else 0.10 * _r() * _r())
		for i in 2 + int(_r() * 2.0 + power * (1.0 if _level > 2 else 0.4)):
			var a := az + 0.5 * _g(); var el := clampf(el0 + 0.28 * _g(), 0.25, 1.45); var f := cos(a); var dr := (fwd * (f * cos(el)) + side * (sin(a) * cos(el)) + u * sin(el)).normalized()
			jet(p + src * when + dr * 0.25, dr, 15.0 * s * len * (0.65 + 0.5 * _r()) * (1.0 + 0.25 * f * fast), base + rel * (0.12 * maxf(f, 0.0)), 0.80 + 0.5 * len * s, 0.24 + 0.12 * _r(), (1.3 + 1.3 * len) * s, 0.05, src, 1.0, 0.6, 0.15, 0.25, when)
	for i in 5 + int(3 * minf(power, 1.0)):   # skirt
		var a := TAU * _r(); var el := 0.18 + 0.4 * _r(); var dr := (fwd * (cos(a) * cos(el)) + side * (sin(a) * cos(el)) + u * sin(el)).normalized(); var when := late + 0.14 * _r(); jet(p + src * when + dr * 0.4, dr, (6.0 + 6.0 * _r()) * s, base, 0.75, 0.30, 1.5 * s, 0.05, src, 0.5, 1.0, 0.7, 0.4, when)

## A fall: ONE burst from the point where the body hits. White core, a closed ragged crown around it, jets that grow out of the core, and mist that hangs and drifts away.
## power 0..1 = how hard he hits, white 0..1 = he falls into white water: then there is more mist and less of a clean crown.
func _burst(p: Vector3, vel: Vector3, power := 1.0, white := 0.0) -> void:
	var r := Sim.rider; var w := r.water_vel; var rel := vel - w; var u := (r.water_normal * 0.35 + Vector3.UP).normalized(); var fw := Vector3(rel.x, 0, rel.z); fw = (fw - u * fw.dot(u)).normalized() if fw.length() > 0.5 else r.basis.z; var side := u.cross(fw); var base := w * 0.75 + rel * 0.62; var big := _level > 2; var ph := TAU * _r(); var q := 0.55 + 0.45 * power
	crown(p, u, fw, base, 10.5 * q, 1.0 - 0.4 * white); crown(p, u, fw, base * 0.95, 6.5 * q, 1.0)
	if _mass > 0.0: white = 1.0   # the falling tube makes the cloud: here only the crown and the jets
	for i in (0 if _mass > 0.0 else (9 if big else 7)): # core
		var a := ph + TAU * i / (9.0 if big else 7.0) + 0.4 * _g(); var el := 0.55 + 0.85 * _r(); jet(p + (fw * cos(a) + side * sin(a)) * 0.35, ((fw * cos(a) + side * sin(a)) * cos(el) + u * sin(el)).normalized(), (5.0 + 7.5 * _r()) * q, base, 1.05 + 0.35 * _r(), 0.30, 3.0, 0.05, base * 0.4, 1.0, 0.8, 0.3, 0.35, 0.06 * _r())
	var n := 13 if big else 9; var l0 := _r() * 9.0
	for i in n: # jets all around, their length changes smoothly from one to the next, so they form one ragged crown
		var a := ph + TAU * (i + 0.5 * _g()) / n; var l := 0.72 + 0.30 * sin(a * 2.0 + l0) + 0.22 * sin(a * 3.0 - l0 * 2.0) + 0.12 * _g(); var el := 0.72 + 0.42 * _r(); jet(p, ((fw * cos(a) + side * sin(a)) * cos(el) + u * sin(el)).normalized(), 15.5 * l * q, base, 1.0 + 0.35 * _r(), 0.24, 3.6, 0.05, base * 0.4, 1.0, 0.6, 0.4, 0.4, 0.05 * _r())
	for i in 4: jet(p, (u + Vector3(0.10 * _g(), 0, 0.10 * _g())).normalized(), (7.5 + 4.0 * _r()) * q, base * 0.8, 1.2, 0.10, 1.9, 0.10, base * 0.5, 1.0, 0.45, 0.1, 0.3, 0.16 + 0.10 * _r())   # the hole closes: a column shoots up
	for i in 12: # water thrown high that rains down around him
		var a := TAU * _r(); jet(p, ((fw * cos(a) + side * sin(a)) * (0.25 + 0.5 * _r()) + u).normalized(), (9.0 + 5.0 * _r()) * q, base * 0.9, 1.9, 0.20, 0.2, 0.08, base * 0.4, 1.0, 0.3, 0.0, 0.4, 0.10 * _r())
	for i in (0 if _mass > 0.0 else (4 if big else 3)): # mist that stays
		var a := TAU * _r(); jet(p + u * 0.6, ((fw * cos(a) + side * sin(a)) * 0.8 + u * (0.6 + 0.8 * _r())).normalized(), (5.0 + 5.0 * _r()) * q, base * 0.8, 1.1 + 0.5 * _r(), 0.36, 1.6, 0.08, base * 0.4, 0.9, 0.5, 1.0, 0.7, 0.05 + 0.10 * _r(), 2)
	_rain_t = 0.0; _rain_at = r.rest; _rain_reach = 4.5; _rain_n = 12

## He comes up again: a low ring of water around him, and water runs from him.
func _surface(p: Vector3, v: Vector3) -> void:
	_drip = 1.6; var ph := TAU * _r()
	for i in 12: var a := ph + TAU * (i + 0.6 * _g()) / 12.0; jet(p + Vector3(cos(a), 0.0, sin(a)) * 0.28, Vector3(cos(a) * 0.75, 0.9 + 0.35 * _r(), sin(a) * 0.75).normalized(), 2.0 + 2.2 * _r(), v * 0.8, 0.6, 0.26, 0.5, 0.06, v, 0.8, 0.7, 0.15, 0.1, 0.10 * _r())

func _takeoff(e: Dictionary) -> void:
	var r := Sim.rider; var p := _v(e, "pos", r.pos); var v := _v(e, "vel", r.vel); var pw := 0.5 + 0.6 * float(e.get("power", 0.7)); var n := 13 + int(11.0 * pw); var h := Vector3(v.x, 0, v.z).normalized()
	for i in n: # tall thin fans stand up from the lip on both sides of his track
		var o := 1.6 * _g(); var l := 0.35 + 0.85 * pow(_r(), 1.4); var dr := (Vector3.UP * (1.0 + 0.3 * _r()) - h * (0.25 + 0.5 * _r()) + h.cross(Vector3.UP) * (0.32 * o + 0.3 * _g())).normalized()
		jet(p - h * (0.8 + 1.2 * _r()) + h.cross(Vector3.UP) * (0.3 * o) - Vector3.UP * 0.25, dr, 15.5 * l * pw, v * (0.30 + 0.3 * _r()) + r.water_vel * 0.45, 0.70 + 0.45 * l, 0.22 + 0.12 * _r(), 2.0 * l * pw, 0.09, v * 0.5, 0.75, 0.6, 0.8, 0.2, 0.10 * _r())
	for i in 5: jet(p - v * (0.012 * i), (Vector3.UP * 0.6 - h * 0.5 + h.cross(Vector3.UP) * _g()).normalized(), 5.0, v * (0.35 + 0.12 * i), 0.7, 0.8, 0.3, 0.04, v * 0.8, 0.8, 0.6, 0.5, 0.25)
	_drip = 1.4

func _sit_down(r: Object) -> void:
	for i in 14: var sd := -1.0 if i % 2 else 1.0; var a := 1.2 * _g(); jet(r.pos + r.basis.x * (sd * (0.26 + 0.1 * _r())) + r.basis.z * (0.35 * _g()), (r.basis.x * (sd * (0.5 + 0.4 * _r())) + Vector3.UP + r.basis.z * 0.4 * a).normalized(), 1.8 + 2.4 * _r(), r.vel * 0.7, 0.55, 0.24, 0.42, 0.05, r.vel, 0.45, 0.6, 0.12, 0.08, 0.35 * _r())

# ------------------------------------------------------------ water on the lens
func _make_lens() -> void:
	var c := CanvasLayer.new(); c.layer = -1; c.name = "Lens"; add_child(c)
	_wash = ColorRect.new(); _wash.set_anchors_preset(Control.PRESET_FULL_RECT); _wash.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://fx/shaders/lens_wash.gdshader"); _wash.material = m; c.add_child(_wash); _wash.visible = false
	_lens = MultiMeshInstance2D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_2D; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]); a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 1, 3, 2])
	var q := ArrayMesh.new(); q.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES); mm.mesh = q; mm.instance_count = 256
	for i in 256: mm.set_instance_transform_2d(i, Transform2D.IDENTITY)
	_lens.multimesh = mm; var l := ShaderMaterial.new(); l.shader = load("res://fx/shaders/lens_drop.gdshader"); _lens.material = l; c.add_child(_lens); _lens.visible = false

## Water hits the camera. amount 0..1
func lens(amount_: float) -> void:
	amount_ = clampf(amount_, 0.0, 1.0) * lens_strength
	if amount_ < 0.12: return
	_lens_add(amount_)
	if amount_ > 0.55: _wash_t = 0.0; _wash_amount = clampf((amount_ - 0.35) * 1.5, 0.0, 1.0); _wash_seed = _r() * 50.0

func _lens_add(amount_: float) -> void: _ev[_ev_i] = Vector4(_lens_t, amount_, _r() * 10.0, Sim.rider.speed); _ev_i = (_ev_i + 1) % 4; _lens_last = _lens_t

func _lens_frame(delta: float) -> void:
	_lens_t += minf(delta, 0.05); var on := _lens_t - _lens_last < 3.2 and _lens_last >= 0.0; var size := get_viewport().get_visible_rect().size
	if on: var m := _lens.material as ShaderMaterial; m.set_shader_parameter(&"now", _lens_t); m.set_shader_parameter(&"ev", _ev); m.set_shader_parameter(&"res", size)
	_lens.visible = on
	if _wash_t >= 0.0: _wash_t += delta / 0.5; (_wash.material as ShaderMaterial).set_shader_parameter(&"wash", Vector4(_wash_t, _wash_amount * minf(1.0, (1.0 - _wash_t) * 3.0) * smoothstep(0.0, 0.06, _wash_t), _wash_seed, size.x / size.y))
	if _wash_t >= 1.0: _wash_t = -1.0
	_wash.visible = _wash_t >= 0.0

# ------------------------------------------------------------ the fight. Places and speeds are in the world, m and m/s
## A machine falls into the sea: sheet, column, ring on the water, boil. size 1 = drone, 3 = jet ski, 14 = boat.
func splash_big(pos: Vector3, velocity: Vector3, size: float) -> void: act.splash_big(pos, velocity, size)
## One shot of the glove. It flies alone for 0.9 s. To steer it: keep the number and call tide_move in every frame; tide_end when it is over (the tail falls down by itself).
func tide_shot(from: Vector3, to_velocity: Vector3, strong := false) -> int: return act.slot_new(from, to_velocity, 1.0 if strong else 0.0, 1.0, 0.9)
func tide_move(id: int, pos: Vector3, velocity: Vector3) -> void: act.slot_move(id, pos, velocity)
func tide_end(id: int) -> void: act.slot_end(id)
## The shot arrives. on_eye = the open eye: a flash, a ring and clear drops. Else armour: a dull splash.
func tide_hit(pos: Vector3, normal: Vector3, on_eye: bool) -> void: act.tide_hit(pos, normal, on_eye)
## Orange ball of a machine, used in the same way as tide_shot (flies alone for 3.2 s).
func orange_ball(from: Vector3, velocity: Vector3) -> int: return act.slot_new(from, velocity, 2.0, 1.0, 3.2)
func ball_move(id: int, pos: Vector3, velocity: Vector3) -> void: act.slot_move(id, pos, velocity)
func ball_end(id: int) -> void: act.slot_end(id)
## The ball turns to water and flies back: flash and ring. Follow it with tide_shot(pos, new velocity, true).
func ball_back(pos: Vector3, new_velocity: Vector3) -> void: act.ball_back(pos, new_velocity)
## Hot metal. velocity = middle way of the sparks, amount 0..1
func sparks(pos: Vector3, velocity: Vector3, amount: float) -> void: act.sparks(pos, velocity, amount)
## Call it in every frame while a machine is broken. velocity = speed of the machine, amount 0..1
func smoke(pos: Vector3, velocity: Vector3, amount: float) -> void: act.smoke(pos, velocity, amount)
## The fan of a hard turn as a weapon: one call per turn, power 0..1. direction: to the enemy; without it the outside of the turn.
func spray_blade(power: float, direction := Vector3.ZERO) -> void: act.spray_blade(power, direction)
## Walls of water at both sides and lines of drops past the camera, as long as it is on
func dash(on: bool) -> void: act.dash_on = on
## A light comes back: small teal lights come together at pos, then a ring
func ring_light(pos: Vector3) -> void: act.ring_light(pos)
## A machine breaks into 3 or 4 big known pieces (tower, bow, engine, gun) with a glowing cut, smoke and splashes. at = its transform with scale, v = its speed in the world. Hide the model in the same frame.
## kind: hound, rider, gull. Call wreck_ready([..]) before the fight (loading picture), else the first call loads the parts.
func wreck(kind: StringName, at: Transform3D, v: Vector3) -> void: _wreck.wreck(kind, at, v)
func wreck_ready(kinds: Array = [&"hound", &"rider", &"gull"]) -> void:
	_wreck.build(self, kinds); _wreck.show_once(Sim.cam_transform); for i in 3: await get_tree().process_frame
	_wreck.clear()
## A column of water (end of the Hound): up for about 1.2 s, then it falls back. high = m, 16 is twice the wave
func column(pos: Vector3, velocity: Vector3, high := 16.0) -> void: act.column(pos, velocity, high)
