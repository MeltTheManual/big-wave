extends Node3D
## TOUR - many checks of fx/ in one start, inside the real main scene (needs --only=world,ocean,surfer --ride=auto --quality=N on the command line; fx is added here).
##   --tour="name,start,seconds[,frames[,step[,view[,only[,crop]]]]];..."   jump to `start`, play `seconds`, then save 1 picture or a sheet of `frames` pictures, one every `step` frames
##        view: cam | near:deg:dist:height:aim:along | side:deg:dist:up | eye:x:y:z:tx:ty:tz:fov (relative to the rider in x and the nearest big wave in z).  only: part of the node name, or all.  crop: x:y:w:h of 1920x1080
##   --out=shots/fx/name_   start of the file names      --mem=1  video memory step by step      --ab=1  GPU time of each part at every stop (frozen picture)      --size=2560x1440
var _main: Node
var _path := "res://fx/_try/fx.tscn" if Shot.arg("try") != "" else "res://fx/fx.tscn"   ## --try=1: the work copy, see src/work.py
var _fx: Node3D
var _cam: Camera3D
var _view := "cam"
var _only := "all"
var _held := false
var _demo := ""
var _demo_t := 0.0
var _ids: Array[int] = []
var _dp: Array[Vector3] = []

func _ready() -> void:
	process_priority = 10; var s := Shot.arg("size", "1920x1080").split("x"); get_window().borderless = true; get_window().size = Vector2i(int(s[0]), int(s[1]))
	_main = (load("res://main/main.tscn") as PackedScene).instantiate(); add_child(_main); _cam = _main.get_node("Camera"); await _frames(20)
	var level := int(Shot.arg("quality", "3")); var ab := Shot.arg("ab") != ""
	if Shot.arg("mem") != "": await _memory(level)
	if _fx == null: _fx = (load(_path) as PackedScene).instantiate(); _fx.name = "Fx"; _main.add_child(_fx); _fx.apply_quality(level); await _fx.warm_up()
	if Shot.arg("try") != "" and _fx.has_method(&"warm_up"): print("TRY fx loaded")
	for t in Shot.arg("tour").split(";", false):
		var a := t.split(","); var n := int(a[3]) if a.size() > 3 else 1; var step := int(a[4]) if a.size() > 4 else 1; _view = a[5] if a.size() > 5 else "cam"; _only = a[6] if a.size() > 6 else "all"
		if a[1] != "-": Sim.seek(float(a[1]))   # "-" goes on from the last stop
		if a[0].begins_with("hand"): # goes on until a hand cuts the water
			var sf := get_tree().get_first_node_in_group(&"surfer"); var stop := _now() + 25.0
			while sf and float(sf.get(&"hand_water")) < 0.5 and _now() < stop: await get_tree().process_frame
			print("hand in the water at ", _now(), " hand_water ", sf.get(&"hand_water") if sf else null)
		_demo = ""
		if a[0].begins_with("x"): # the effect starts 0.1 s after `start`, the picture comes `seconds` later
			await _frames(6); _demo = a[0].substr(1).rstrip("_0123456789") if not a[0].begins_with("xbig") else a[0].substr(1).get_slice("_", 0); _demo_t = 0.0; _demo_start()
		var until := (_now() + float(a[2]) if a[2][0] != "@" else float(a[2].substr(1))) - 0.0005   # "@17.5" = at this time of the game
		while _now() < until: await get_tree().process_frame
		if a[0].begins_with("ev"): # evhit.. / evup..: sends the event of the live core by hand (the bot falls too seldom)
			var ro := Sim.rider; var at := ro.pos + ro.basis.x * 3.0; if a[0].begins_with("evhit"): Sim.event.emit(&"wipeHit", {"pos": at, "vel": Vector3(8, -6, 4), "speed": 11.0, "power": 0.5, "white": 0.0})
			else: Sim.event.emit(&"surface", {"pos": at, "vel": Vector3.ZERO}); _fx._surface(at, Vector3.ZERO)
		if Shot.arg("pipes") != "": print("PIPES %s: draw %d surface %d mesh %d specialization %d canvas %d" % [a[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS)])   # new shader programs = a stop
		var crop := Rect2i(Vector2i.ZERO, get_window().size)
		if a.size() > 7: var c := a[7].split(":"); crop = Rect2i(int(c[0]), int(c[1]), int(c[2]), int(c[3]))
		if ab: await _measure(a[0]); continue
		var path := "res://%s%s.png" % [Shot.arg("out", "shots/fx/tour_"), a[0]]
		if n == 1: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().get_region(crop).save_png(path)
		else:
			var cols := 4 if n % 4 == 0 else 3; var w := 480 * 5 / 4 if cols == 4 else 800; var h := w * crop.size.y / crop.size.x; var sheet := Image.create_empty(w * cols, h * ceili(float(n) / cols), false, Image.FORMAT_RGB8)
			for i in n:
				await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image().get_region(crop); im.convert(Image.FORMAT_RGB8); im.resize(w, h, Image.INTERPOLATE_BILINEAR); sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i(i % cols * w, i / cols * h)); await _frames(step)
			sheet.save_png(path)
		print("wrote ", path)
	get_tree().quit()

## Time of the recorded ride, or of the live game.
func _now() -> float: return Sim._clock if Sim.native == null else Sim.time

func _frames(n: int) -> void: for i in n: await get_tree().process_frame

## Effects of the fight, shown beside the rider: xbig1 xbig3 xbig14 xshots xeye xback xspark xblade xdash xring xall
func _spot(ahead: float, open_side: float, high: float) -> Vector3:
	var r := Sim.rider; var f := -Sim.cam_transform.basis.z; f.y = 0.0; f = f.normalized(); var o := f.cross(Vector3.UP)   # ahead and to the right in the picture
	return r.pos + f * ahead + o * open_side + Vector3.UP * high
func _demo_start() -> void:
	var v := Sim.rider.vel; _ids.clear(); _dp.clear(); var all := _demo == "all"
	if _demo.begins_with("big") or all: var k := 3.0 if all else float(_demo.substr(3)); var p := _spot(22.0 + 1.5 * k, 8.0 + k, 0); p.y = Sim.native.height(p.x, p.z) if Sim.native else 0.0; _fx.splash_big(p, Vector3(v.x * 0.7, -9, v.z * 0.7), k)
	if _demo == "eye" or all: _fx.tide_hit(_spot(16, 5, 4), -v.normalized(), true); _fx.tide_hit(_spot(16, 0, 5), -v.normalized(), false)
	if _demo == "back" or all: _fx.ball_back(_spot(7, 3, 2.2), v)
	if _demo == "spark": _fx.sparks(_spot(14, 5, 4), Vector3.UP * 4.0 + v * 0.2, 1.0); _fx.sparks(_spot(14, 0, 4), Vector3.UP * 3.0, 0.3)
	if _demo == "blade" or all: _fx.spray_blade(1.0, Vector3(0, 0, 1) + Vector3(v.x, 0, 0).normalized() * 0.5)
	if _demo == "column": var p2 := _spot(30, 4, 0); p2.y = Sim.native.height(p2.x, p2.z) if Sim.native else 0.0; _fx.column(p2, v * 0.9, 16.0)
	if _demo.begins_with("wreck"): var k2 := StringName(_demo.substr(5)); _fx.wreck(k2, Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * (1.0 if k2 == &"hound" else 1.6)), _spot(24 if k2 == &"hound" else 12, 4, 5)), v * 0.95)
	if _demo == "ring": _fx.ring_light(Sim.rider.pos + Sim.rider.basis.y * 1.3)
	if _demo == "shots" or all:
		for i in 3: _dp.append(Sim.rider.pos + Vector3.UP * 1.3); _ids.append(_fx.tide_shot(_dp[i], v + (_spot(30, 6.0 * i - 4.0, 6.0) - _dp[i]).normalized() * 72.0, i == 2))
		for i in 3: var b := _spot(26 + 5 * i, 4.0 * i, 6.0 + i); _fx.orange_ball(b, v + (Sim.rider.pos + Vector3.UP - b).normalized() * 20.0)
func _demo_step(d: float) -> void:
	_demo_t += d
	if _demo == "dash" or _demo == "all": _fx.dash(_demo_t < 0.6)
	elif _fx: _fx.dash(false)
	if _demo == "spark" or _demo == "all": _fx.smoke(_spot(14 , 5, 4.0 - _demo_t * 2.0), Sim.rider.vel, 1.0)
func _process(_d: float) -> void:
	if _demo != "" and not _held: _demo_step(Sim.dt)
	elif _demo == "" and _fx and _fx.has_method(&"dash"): _fx.dash(false)
	if _fx and _only != "all" and not _held:
		for c in _fx.get_children(): if c is MultiMeshInstance3D and not String(c.name).contains(_only): c.visible = false
	var v := _view.split(":"); var r := Sim.rider
	if v[0] == "side": var p := r.pos + Vector3.UP * 0.6; var o := Sim.cam_transform.origin - p; o.y = 0.0; _cam.look_at_from_position(p + o.normalized().rotated(Vector3.UP, deg_to_rad(float(v[1]))) * float(v[2]) + Vector3.UP * float(v[3]), p); _cam.fov = 50.0
	elif v[0] == "near": # close view that stays above the water: near:deg:dist:height:aim up:along the board. deg from the nose, turned around the water normal
		var n := r.water_normal if r.mode != &"air" else Vector3.UP; var f := (r.basis.z - n * r.basis.z.dot(n)).normalized(); var p := r.pos + n * float(v[4]) + f * float(v[5]); _cam.look_at_from_position(p + f.rotated(n, deg_to_rad(float(v[1]))) * float(v[2]) + n * float(v[3]), p, n.lerp(Vector3.UP, 0.4).normalized()); _cam.fov = 50.0
	elif v[0] == "eye":
		var z := 0.0; var best := 1e9
		for i in 8: if Sim.wave_a[i * 4 + 1] > 3.0 and absf(Sim.wave_a[i * 4] - r.pos.z) < best: best = absf(Sim.wave_a[i * 4] - r.pos.z); z = Sim.wave_a[i * 4]
		var o := Vector3(r.pos.x, 0, z); _cam.look_at_from_position(o + Vector3(float(v[1]), float(v[2]), float(v[3])), o + Vector3(float(v[4]), float(v[5]), float(v[6]))); _cam.fov = float(v[7])

func _mb(what: String) -> void:
	await _frames(8); var rd := RenderingServer.get_rendering_device()
	print("MEM %-34s total %.1f  textures %.1f  buffers %.1f" % [what, rd.get_memory_usage(RenderingDevice.MEMORY_TOTAL) / 1048576.0, rd.get_memory_usage(RenderingDevice.MEMORY_TEXTURES) / 1048576.0, rd.get_memory_usage(RenderingDevice.MEMORY_BUFFERS) / 1048576.0])

## Loads fx piece by piece after all other modules, so that each number is what this piece adds.
func _memory(level: int) -> void:
	var keep: Array[Resource] = []; await _frames(120); await _mb("without fx")
	for n in ["finger_p", "finger_n", "clump_p", "clump_n", "mist_p", "mist_n", "sheet"]:
		if ResourceLoader.exists("res://fx/tex/%s.png" % n): keep.append(load("res://fx/tex/%s.png" % n)); await _mb("+ " + n)
	_fx = (load(_path) as PackedScene).instantiate(); _fx.name = "Fx"; _main.add_child(_fx); await _mb("+ fx scene (meshes, records)"); _fx.apply_quality(level); await _mb("+ apply_quality(%d)" % level); await _fx.warm_up(); await _mb("+ warm_up")
	Sim.seek(17.0); await _frames(70); await _mb("in the wipeout, with lens")
	for c in _fx.get_children(): if c is CanvasLayer: c.visible = false
	await _frames(30); await _mb("lens layer off")

## GPU time of fx in the frozen picture: 100 pairs "without, with" directly after each other, median of the differences (and the middle half of them), because other programs use the card too.
func _measure(what: String) -> void:
	var rid := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(rid, true); Sim.paused = true; _held = true; var parts: Array[Node3D] = []; var base: Array = []; var full: Array = []; var diff: Array = []
	for c in _fx.get_children(): if c is MultiMeshInstance3D and c.visible: parts.append(c)
	for turn in 100:
		var v := [0.0, 0.0]
		for on in 2:
			for c in parts: c.visible = on == 1
			for k in 5: await get_tree().process_frame; if k > 2: v[on] += RenderingServer.viewport_get_measured_render_time_gpu(rid) * 0.5
		base.append(v[0]); full.append(v[1]); diff.append(v[1] - v[0])
	base.sort(); full.sort(); diff.sort(); print("GPU %s: scene %.2f ms, fx %.2f ms (middle half %.2f to %.2f). Lowest tenth: scene %.2f, fx %.2f" % [what, base[50], diff[50], diff[25], diff[75], base[10], full[10] - base[10]]); Sim.paused = false; _held = false

