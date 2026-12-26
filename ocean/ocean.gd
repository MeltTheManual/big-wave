class_name Ocean
extends Node3D
## OCEAN - root of the sea. Parts: sea.gd (FFT waves), water_mesh.gd (patches), water_buffers.gd (ripples, foam, wake), mirror.gd, sky_probe.gd.
## Public: add_foam(rest, radius, strength), add_ring(rest, radius, depth), refresh_sky(), apply_quality(level 0..3). rest = rest coordinate (x, zr), see core/waves.gdshaderinc.
var sea := OceanSea.new(); var buffers := OceanBuffers.new(); var sky := OceanSky.new(); var mirror := OceanMirror.new(); var mesh := OceanMesh.new()
var m_water := ShaderMaterial.new(); var m_near := ShaderMaterial.new(); var m_white := ShaderMaterial.new()
var m_under := ShaderMaterial.new(); var under := MeshInstance3D.new()
var quality := 2
var _surfer: Node; var _age := 0; var _baked := 0

const FOAM_A := preload("res://ocean/tex/foam_a.png"); const FOAM_N := preload("res://ocean/tex/foam_n.png"); const FOAM_B := preload("res://ocean/tex/foam_b.png"); const PUFF := preload("res://ocean/tex/puff.png")      # so the loading screen loads them in its own thread
var ready_to_draw := false; var _started := false; var _frames := 0
var load_log := PackedStringArray()        ## "part ms" of the start

func _ready() -> void: add_to_group("ocean"); add_to_group("mood_user"); process_priority = 90; add_child(mirror); add_child(mesh); add_child(giant)

## The start in short parts, one per frame. ui/ calls it behind the loading picture and waits for it. Nobody calls it in tests (--only=...): then _process does it at once in the next frame.
func warm_up() -> void: await _start(false)

func _start(at_once: bool) -> void:
	if _started:
		while not ready_to_draw: await get_tree().process_frame
		return
	_started = true; var tree := get_tree(); var sp: Array[PackedByteArray] = Sim.sea_spectrum()
	if at_once: sea.prepare(sp); mesh.prepare(quality)
	else:
		var code := func() -> void:
			for p: String in ["sea_rows", "sea_cols", "mip_array", "ripple", "wake"]: OceanGpu.compile("res://ocean/comp/%s.gdshaderinc" % p)
			OceanGpu.compile("res://ocean/comp/foam.gdshaderinc", true)
		for job: Callable in [sea.prepare.bind(sp), mesh.prepare.bind(quality), code]:
			var id := WorkerThreadPool.add_task(job)
			while not WorkerThreadPool.is_task_completed(id): await tree.process_frame
			WorkerThreadPool.wait_for_task_completion(id)
	var parts: Array[Callable] = []
	for c in sea.steps() + buffers.steps(): parts.append(RenderingServer.call_on_render_thread.bind(c))
	parts.append(_materials); parts.append(func() -> void: m_white.shader = load("res://ocean/white.gdshader")); parts.append(func() -> void: m_under.shader = load("res://ocean/under.gdshader"))
	parts.append(func() -> void: m_water.shader = _shader(false, quality)); parts.append(func() -> void: m_near.shader = _shader(true, quality)); parts.append_array(mesh.steps(m_water, m_near, m_white, quality)); parts.append(func() -> void: ready_to_draw = true; apply_quality(quality); _first_mood())
	for i in parts.size():
		var t := Time.get_ticks_usec(); parts[i].call(); load_log.append("%d: %.0f" % [i, (Time.get_ticks_usec() - t) / 1000.0])
		if not at_once: await tree.process_frame
	Sim.event.connect(_on_event)
	if not at_once:
		await _warm_giant()
		while _age < 42 and _age > 0 or _frames < 4: await tree.process_frame               # until the sky is read for the second time

func _materials() -> void:
	sea.publish(); m_under.render_priority = -30; var qm := QuadMesh.new(); qm.size = Vector2.ONE; under.mesh = qm; under.material_override = m_under; under.custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5)); under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; under.layers = 4; under.visible = false; under.name = "UnderWater"; add_child(under)
	# order of drawing: the near water first, so that hidden water costs little; then white water; other transparent things (spray) stay above -10
	m_near.render_priority = -21; m_water.render_priority = -20; m_white.render_priority = -12
	for m: ShaderMaterial in [m_water, m_near]: m.set_shader_parameter("foam_a", FOAM_A); m.set_shader_parameter("foam_n", FOAM_N); m.set_shader_parameter("foam_b", FOAM_B); m.set_shader_parameter("foam_buf", buffers.foam); m.set_shader_parameter("wake_buf", buffers.wake)
	m_white.set_shader_parameter("puff_tex", PUFF); m_white.set_shader_parameter("foam_n", FOAM_N); m_white.set_shader_parameter("foam_b", FOAM_B); m_white.set_shader_parameter("foam_a", FOAM_A); m_under.set_shader_parameter("foam_a", FOAM_A); RenderingServer.global_shader_parameter_set(&"g_ripple", buffers.ripple); _all("mirror_tex", mirror.view.get_texture())

func _exit_tree() -> void:
	var rs := RenderingServer; rs.global_shader_parameter_set(&"g_sea_disp", PlaceholderTexture2DArray.new()); rs.global_shader_parameter_set(&"g_sea_slope", PlaceholderTexture2DArray.new()); rs.global_shader_parameter_set(&"g_ripple", PlaceholderTexture2D.new()); sea.stop(); buffers.stop()
func _all(k: String, v: Variant) -> void: m_water.set_shader_parameter(k, v); m_near.set_shader_parameter(k, v)
func add_foam(rest: Vector2, radius: float, strength: float) -> void: buffers.add_foam(rest, radius, strength)
func add_ring(rest: Vector2, radius: float, depth: float) -> void: buffers.add_ring(rest, radius, depth)
## One shader file per level. The big patches never read the picture behind the water: the surfer is always inside the fine square.
func _shader(near: bool, level: int) -> Shader:
	var p := "res://ocean/water_%s%s_q%d.gdshader" % ["near" if near else "far", "_g" if with_giant else "", level]
	if not _shaders.has(p): _shaders[p] = load(p)
	return _shaders[p]
var _shaders := {}            ## every version that was used stays in memory: a version that nobody holds is thrown away and must be compiled again (80 ms)
var _swap: Array[Callable] = []

## STORY: call it behind the loading picture or a black picture, once per chapter:  await ocean.prepare(true, true)
## The water version with giant and night light then stays active the whole chapter, so no cue (giant comes or goes, night begins or ends) changes a shader.
## prepare(false, false) at the end of the story: back to the cheap version of the plain surf game.
func prepare(giant_: bool, night: bool) -> void:
	if not ready_to_draw: await _start(false)
	pinned = giant_ or night; var had := not _keep.is_empty()
	if pinned:
		if not had: await _warm_giant()
		_set_version(true, true)
		if giant_: giant.warm(true)
		for i in 4: await get_tree().process_frame
		if giant_: giant.warm(false)
	else: _set_version(giant.live(self), true)
	for i in 2: await get_tree().process_frame
var pinned := false
## Changes only the two water shaders, one per frame. Nothing else is set again.
func _set_version(g: bool, now := false) -> void:
	with_giant = g; _swap = [func() -> void: m_water.shader = _shader(false, quality), func() -> void: m_near.shader = _shader(true, quality)]
	if now: for c in _swap: c.call()
	if now: _swap.clear()
## 0..1: small lights in the water where it moves (wake, foam, falling lip, white water)
var night_glow := 0.0:
	set(v): night_glow = v; _all("night_glow", v); m_white.set_shader_parameter("night_glow", v)
## SEARCH LIGHTS on the water, up to 4: ocean.spots = [[lamp: Vector3, aim: Vector3, radius in m, strength], ...]   [] = off, costs nothing.
## The light is a real cone: it lights ripples, foam and white water where it meets them, with a soft, uneven edge. Set it in every frame while the lamp moves. strength 1 = normal at night.
var spots: Array = []:
	set(v):
		spots = v; var n := mini(v.size(), 4); var p := PackedVector4Array(); var d := PackedVector4Array(); var l := Vector4.ZERO; p.resize(4); d.resize(4)
		for i in n: var a: Vector3 = v[i][0]; var way: Vector3 = v[i][1] - a; l[i] = way.length(); way = way.normalized(); p[i] = Vector4(a.x, a.y, a.z, maxf(v[i][2], 0.1)); d[i] = Vector4(way.x, way.y, way.z, v[i][3])
		if n == 0 and _spot_n == 0: return
		_spot_n = n
		for m: ShaderMaterial in [m_water, m_near, m_white]: m.set_shader_parameter("spot_n", n); m.set_shader_parameter("spot_p", p); m.set_shader_parameter("spot_d", d); m.set_shader_parameter("spot_r", l); m.set_shader_parameter("spot_col", spot_color)
var _spot_n := 0
var spot_color := Vector3(1.0, 0.74, 0.46)
var with_giant := false       ## true only while the giant is near: other shaders, see giant.gd
const GiantWater := preload("res://ocean/giant.gd")
var giant := GiantWater.new() ## the giant inside the water: giant.show(...), see giant.gd

func apply_quality(level: int) -> void:
	level = clampi(level, 0, 3); quality = level; if not ready_to_draw: return
	_swap.clear()
	m_water.shader = _shader(false, level); m_near.shader = _shader(true, level); mesh.set_quality(level); mirror.set_quality(level); m_white.set_shader_parameter("steps", [6, 8, 14, 30][clampi(level, 0, 3)])

## Reads the sky of the active environment again. Call it after a change of the sky (not during play: it takes some ms).
func refresh_sky() -> void:
	var w := get_viewport().find_world_3d(); var cam := get_viewport().get_camera_3d(); var e: Environment = cam.environment if cam and cam.environment else (w.environment if w and w.environment else (w.fallback_environment if w else null))
	if sky.bake(e): _all("sky_tex", sky.tex); _all("sky_info", sky.info); _all("amb", sky.amb); m_white.set_shader_parameter("amb", sky.amb); m_under.set_shader_parameter("amb", sky.amb); mirror.use_env(e)

func _on_event(type: StringName, d: Dictionary) -> void:
	var r := Sim.rider.rest
	match type:
		&"land": var i := clampf(float(d.get("impact", 4.0)), 2.0, 16.0); add_ring(r, 0.7 + i * 0.07, -0.05 - i * 0.012); add_foam(r, 1.4 + i * 0.12, 0.95); for k in 6: add_foam(r + Vector2.from_angle(randf() * TAU) * randf_range(1.4, 3.4), randf_range(0.4, 1.1), 0.6)
		&"wipeout": add_ring(r, 1.6, -0.28); add_foam(r, 4.0, 1.0)
		&"takeoff": add_ring(r, 0.8, 0.1); add_foam(r, 1.4, 0.7)

var cpu_ms := 0.0            ## time of the last _process, for tests
var _eye := 0.0      ## 1 = fall: the white water makes a bowl around the camera
func _process(_d: float) -> void:
	_frames += 1
	if not _started and (_frames > 600 or not get_parent().get_children().any(func(n: Node) -> bool: return n.has_method(&"load_game"))): _start(true)      # a test scene, or a menu that does not know warm_up()
	if not ready_to_draw: return
	var t0 := Time.get_ticks_usec(); _step(); cpu_ms = (Time.get_ticks_usec() - t0) / 1000.0

func _step() -> void:
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	_age += 1
	if _age in [4, 40] and not _mood_sky: refresh_sky()                # the radiance of the sky is ready after some frames
	var r := Sim.rider; var wet := r.mode == &"ride" or r.mode == &"tube"; var dt := 0.0 if Sim.paused else Sim.dt
	if dt > 0.0:
		if Sim.cam_cut: buffers.reset()
		sea.update(fposmod(Sim.time, 240.0), dt)
		var nose := Vector2(Sim.hull.dir); var power := clampf(r.carve * 0.8 + absf(r.slip) * 0.3, 0.0, 1.0); var fast := smoothstep(4.0, 16.0, r.speed)
		buffers.wake_to(r.rest - nose * 0.60, 0.42 + 0.42 * power + 0.14 * fast, (clampf(0.62 * fast + 0.5 * power + 0.10, 0.0, 1.0) if r.speed > 1.8 else 0.0) if wet else 0.0)
		buffers.update(dt, r.rest, nose, clampf(r.draft, 0.0, 0.3) if wet else 0.0)
	_all("foam_rect", buffers.foam_rect); _all("wake_rect", buffers.wake_rect)
	var c := cam.global_position; var to := Vector2(c.x - r.pos.x, c.z - r.pos.z); var near := to.length() < 30.0; var nr := r.rest + to.limit_length(9.0) * 0.55; _all("near_rect", Vector4(nr.x, nr.y, OceanMesh.NEAR_HALF if near else 0.0, 0.0))
	under.visible = true     # it also fills the inside of the torn lip (see the shader)
	# the shader tests the exact height; in the first frames it only warms up
	if Shot.arg("night") != "": _night_test()
	giant.step(dt, self, cam)
	_all("under", 1.0 if c.y < Sim.hull.water.y - 0.5 and r.y01 < 0.3 and r.b < 0.5 else 0.0); mirror.update(cam); _all("mirror_on", mirror.strength); var up := r.water_normal; var bt := Transform3D(r.basis, r.pos)
	if _surfer == null or not is_instance_valid(_surfer):
		_surfer = null
		for x: Node in get_tree().get_nodes_in_group("surfer"): if "board_transform" in x: _surfer = x
	if _surfer and wet:
		var x: Transform3D = _surfer.get("board_transform")
		if x.origin.distance_to(r.pos) < 0.8: bt = x       # the surfer module presses the rail into the water: the board that is drawn counts
	var fall: Dictionary = r.fall if r.mode == &"wipeout" and "fall" in r else {}; var mv := Vector4(r.pos.x, r.pos.y, r.pos.z, smoothstep(0.55, 0.22, float(fall.get("depth", 9.0))) if fall and float(fall.get("hit", -1.0)) > 0.4 else 0.0); if Shot.arg("noman") != "": mv = Vector4.ZERO
	_all("man", mv); m_white.set_shader_parameter("man", mv); _eye = move_toward(_eye, 1.0 if r.mode == &"wipeout" else 0.0, 0.05); _all("fallen", _eye); m_white.set_shader_parameter("eye", Vector4(cam.global_position.x, cam.global_position.y, cam.global_position.z, _eye))
	if Shot.arg("odebug") != "": _all("debug", int(Shot.arg("odebug")))
	if Shot.arg("dumpshell") != "" and _age % 10 == 0 and Sim.time > 17.0:
		var wi := -1
		for i in 8: if absf(Sim.wave_a[i * 4] - r.pos.z) < 40.0: wi = i
		print("QUIET %.3f x %.1f A3 %s" % [Sim.quiet, Sim.quiet_x, str(range(8).map(func(i: int) -> float: return snappedf(Sim.wave_a[i * 4 + 3], 0.1)))], " man ", mv, " cam ", cam.global_position, " n ", mesh._n, " H ", str(range(8).map(func(i: int) -> float: return snappedf(Sim.wave_a[i * 4 + 1], 0.1)))); print("SHELL t %.2f patches %d hot %d vis %s wave %s rider %s" % [Sim.time, mesh._n[5], mesh.hot_waves, mesh._nodes[5].visible, str(Sim.wave_a.slice(wi * 4, wi * 4 + 4)) if wi >= 0 else "none", r.pos])
	if Shot.arg("noshell") != "": mesh._nodes[5].layers = 0        # test: water without the white-water mesh
	var nz := (bt.basis.z - up * up.dot(bt.basis.z)).normalized(); var plane := smoothstep(2.0, 11.0, r.speed)
	_all("bd_p", Vector4(bt.origin.x, bt.origin.y, bt.origin.z, float(Sim.hull.on) if wet else 0.0)); _all("bd_n", Vector4(nz.x, nz.y, nz.z, plane)); _all("bd_s", up.cross(nz)); _all("bd_up", Vector4(bt.basis.y.x, bt.basis.y.y, bt.basis.y.z, 1.0 - r.sit)); _all("bd_x", bt.basis.x.normalized()); _all("bd_z", bt.basis.z.normalized()); _all("bd_lean", clampf(-r.lean * 1.1, -1.0, 1.0)); _all("body", Vector4(r.pos.x, r.pos.y, r.pos.z, 9.0)); mesh.build(cam, r.rest, near)

## --night=0.9: other value of night_glow for pictures. --hand=1: his hand draws a line of light
func _night_test() -> void:
	night_glow = float(Shot.arg("night"))
	if Shot.arg("hand") != "": giant.trail(Sim.rider.pos + Sim.rider.water_normal * 0.1 + Vector3(0, 1.0, -0.9), 1.0)

# ---------------------------------------------------------------- mood of the day (world.apply_mood)
var _mood_sky := false       ## the mirror picture of the sky comes from world, no own bake needed
## World calls it once at the start and in each frame of a change. Only numbers: no bake, no new shader.
func set_mood(m: Dictionary) -> void:
	if m.is_empty(): return
	for k: String in ["water_sun", "water_flat", "water_sig", "water_sky", "foam_tint", "foam_sun", "red_cap", "glitter"]: if m.has(k): _all(k, m[k])
	for k: String in ["foam_tint", "foam_sun", "water_sun"]: if m.has(k): m_white.set_shader_parameter(k, m[k]); m_under.set_shader_parameter(k, m[k])
	if m.has("water_sun"): _all("low_sun", smoothstep(1.5, 4.0, (m.water_sun as Vector3).x))
	if m.has("water_sky"): m_under.set_shader_parameter("water_sky", m.water_sky)
	if m.get("sky_a"): _mood_sky = true; _all("sky_tex", m.sky_a); _all("sky_tex_b", m.sky_b); _all("sky_mix", m.sky_mix); _all("sky_info", Vector4(1024, 0.5, 1, 0))
	var a: Variant = m.get("amb")
	if a is PackedVector3Array and a.size() == 6: _all("amb", a); m_white.set_shader_parameter("amb", a); m_under.set_shader_parameter("amb", a)
	if Shot.arg("night") == "": night_glow = float(m.get("night", 0.0))
	var w := get_viewport().find_world_3d() if is_inside_tree() else null
	if w and w.environment:
		if mirror._env == null: mirror.use_env(w.environment)
		else: mirror.follow(w.environment)
func _first_mood() -> void:
	var w := get_tree().get_first_node_in_group("world"); if w and "mood" in w: set_mood(w.get("mood"))

## Behind the loading picture: the giant and the shaders for giant and night are loaded and drawn once, so they cause no stop in the game.
func _warm_giant() -> void:
	for p: String in ["res://machines/giant.tscn", "res://ocean/water_far_g_q%d.gdshader" % quality, "res://ocean/water_near_g_q%d.gdshader" % quality]:          # _shaders keeps them
		if not ResourceLoader.exists(p): return
		ResourceLoader.load_threaded_request(p); while ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await get_tree().process_frame
		_keep.append(ResourceLoader.load_threaded_get(p)); if p.ends_with("gdshader"): _shaders[p] = _keep[-1]
		await get_tree().process_frame
	giant.warm(true); for i in 4: await get_tree().process_frame
	giant.warm(false)
var _keep: Array = []
