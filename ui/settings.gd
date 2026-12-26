extends Node
## Settings of the player: read at the start, saved at each change, given to the engine and to all modules.
## Modules get them in two ways: method apply_quality(level: int) and method apply_settings(values: Dictionary) on any module root (or on Sim). Late modules can read get_tree().root.get_meta("settings").
signal changed(key: StringName)

const LOW := 0
const ULTRA := 3
const DEFAULTS := {&"quality": 2, &"auto": true, &"scale": 0.0, &"window": 1, &"size": Vector2i(1600, 900), &"vsync": true, &"limit": 0, &"fps": false, &"volume": 0.8, &"effects": 1.0, &"music": 0.7, &"mute": false, &"easy": false, &"time": &"noon", &"shake": 1.0, &"lens": true, &"calm": false}
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
const MSAA: Array = [Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X]
const AUTO_SCALE: Array = [0.67, 0.85, 1.0, 1.0]

var values := DEFAULTS.duplicate()
var hints_done := false
var ranks := {}                   ## best rank of each chapter: "S" "A" "B" "C", and the wish for the next time
var goals := {}
var tubes := 0                    ## tubes that he has ridden, up to the end of the lessons
var times := {}                   ## seconds that he needed for each chapter that he has finished
var chapter := 1                  ## the newest open chapter of the story
var records := {}                 ## used only when Sim keeps no records
var path := "user://settings.cfg"        ## "" = a test without its own name: nothing is read or saved
var signs := {}                   ## how often the large sign of a mode was shown ("heat_take", "free_turn"), up to 2, later it is small
var turned := {}                  ## how often "turn round to the sea" was said, for each mode, up to 3
var taken := {}                   ## waves that he has taken himself, for each mode (free, heat), up to 2: then the line "Take the wave" never comes again
var hands_off := false            ## pictures and tests: never touch the window
var _busy := false
var _mt := -1.0
var _msum := 0.0
var _mn := 0

func _init() -> void:
	for a in ["shot", "perf", "quit", "ui", "test", "ride"]: if Shot.arg(a) != "": hands_off = true
	if DisplayServer.get_name() == "headless": hands_off = true
	path = Shot.save_file("settings")

func _ready() -> void:
	var p := get_window().position; var seen := false
	for i in DisplayServer.get_screen_count(): seen = seen or Rect2i(DisplayServer.screen_get_position(i), DisplayServer.screen_get_size(i)).grow(-8).has_point(p + Vector2i(40, 40))
	if not seen: hands_off = true
	load_file(); apply_all()

func load_file() -> void:
	values = DEFAULTS.duplicate(); var c := ConfigFile.new(); var first := path == "" or c.load(path) != OK
	if first:
		values.quality = guess_quality()      # Reduced motion stays off here also when Windows animations are off: many players turn those off only for speed
	else:
		for k: StringName in values:
			var v: Variant = c.get_value("settings", k, values[k])
			if typeof(v) == typeof(DEFAULTS[k]): values[k] = v      # a damaged line falls back to the default
		values.quality = clampi(values.quality, LOW, ULTRA); values.window = clampi(values.window, 0, 2)
		hints_done = bool(c.get_value("progress", "hints_done", false)); var tk: Variant = c.get_value("progress", "taken", {}); taken = tk if tk is Dictionary else {}; tk = c.get_value("progress", "turned", {}); turned = tk if tk is Dictionary else {}; tk = c.get_value("progress", "signs", {}); signs = tk if tk is Dictionary else {}; chapter = clampi(int(c.get_value("progress", "chapter", 1)), 1, 3); var ts: Variant = c.get_value("progress", "times", {}); times = ts if ts is Dictionary else {}; ts = c.get_value("progress", "ranks", {}); ranks = ts if ts is Dictionary else {}; ts = c.get_value("progress", "goals", {}); goals = ts if ts is Dictionary else {}; tubes = int(c.get_value("progress", "tubes", 0)); var r: Variant = c.get_value("progress", "records", {}); records = r if r is Dictionary else {}
	if Shot.arg("quality") != "": values.quality = clampi(int(Shot.arg("quality")), LOW, ULTRA); values.auto = false

func save() -> void:
	if path == "": return
	var c := ConfigFile.new()
	for k: StringName in values: c.set_value("settings", k, values[k])
	c.set_value("progress", "hints_done", hints_done); c.set_value("progress", "records", records); c.set_value("progress", "chapter", chapter); c.set_value("progress", "times", times); c.set_value("progress", "ranks", ranks); c.set_value("progress", "goals", goals); c.set_value("progress", "tubes", tubes); c.set_value("progress", "taken", taken); c.set_value("progress", "turned", turned); c.set_value("progress", "signs", signs)
	if c.save(path) != OK: push_warning("settings: could not save %s" % path)

func put(k: StringName, v: Variant) -> void:
	if values[k] == v: return
	values[k] = v
	if k == &"quality": values.auto = false
	apply(k); save(); changed.emit(k)

func apply_all() -> void:
	for k in [&"window", &"vsync", &"limit", &"volume", &"quality", &"lens", &"shake", &"easy"]: apply(k)

func apply(k: StringName) -> void:
	match k:
		&"quality": apply_quality(); _picture()
		&"scale": _picture()
		&"window", &"size": _window()
		&"vsync": if not hands_off: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
		&"limit": if not hands_off: Engine.max_fps = values.limit
		&"easy": for n in get_tree().get_nodes_in_group(&"action"): if &"easy" in n: n.set(&"easy", values.easy)
		&"shake": if Sim.has_method(&"set_shake"): Sim.call(&"set_shake", float(values.shake))
		&"lens":
			for n in modules(&"warm_up"): if &"lens_strength" in n:
				if not n.has_meta(&"lens"): n.set_meta(&"lens", n.get(&"lens_strength"))
				n.set(&"lens_strength", n.get_meta(&"lens") if values.lens else 0.0)
		&"volume", &"effects", &"music", &"mute": _sound()
	get_tree().root.set_meta(&"settings", values)
	for n in modules(&"apply_settings"): n.call(&"apply_settings", values)

## Call it again after modules are added
func apply_quality() -> void:
	for n in modules(&"apply_quality"): n.call(&"apply_quality", int(values.quality))

## Every module root (or autoload) that has this method. It looks only near the top of the tree.
func modules(method: StringName) -> Array[Node]:
	var o: Array[Node] = []; var todo: Array = [[get_tree().root, 0]]
	while todo.size():
		var e: Array = todo.pop_back(); var n: Node = e[0]
		for c in n.get_children():
			if c == self: continue
			if c.has_method(method): o.append(c)
			elif e[1] < 3: todo.append([c, e[1] + 1])
	return o

func scale_now() -> float: return values.scale if values.scale > 0.0 else AUTO_SCALE[values.quality]

func _picture() -> void:
	var v := get_viewport(); var s := scale_now(); v.msaa_3d = MSAA[values.quality]
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if s < 0.999 else Viewport.SCALING_3D_MODE_BILINEAR   # FSR 1: the water has no motion vectors, so nothing that needs earlier frames
	v.scaling_3d_scale = s; v.fsr_sharpness = 0.4

func _window() -> void:
	if hands_off or _busy: return
	_busy = true; var w := get_window(); var scr := w.current_screen; var area := DisplayServer.screen_get_usable_rect(scr)
	match int(values.window):
		1: w.mode = Window.MODE_FULLSCREEN
		2: w.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		_:
			if w.mode != Window.MODE_WINDOWED: w.mode = Window.MODE_WINDOWED
			w.borderless = false; w.size = Vector2i(mini(values.size.x, area.size.x), mini(values.size.y, area.size.y - 32)); w.position = area.position + (area.size - w.size) / 2 + Vector2i(0, 14)
	_busy = false

## Window sizes that fit on this screen
func sizes() -> Array[Vector2i]:
	var s := DisplayServer.screen_get_size(get_window().current_screen); var o: Array[Vector2i] = []
	for z in SIZES: if o.is_empty() or (z.x <= s.x and z.y <= s.y): o.append(z)
	return o

func _sound() -> void:
	if get_tree().get_node_count_in_group(&"audio"):      # the audio module mixes its buses itself
		get_tree().call_group(&"audio", &"set_volume", &"Master", values.volume); get_tree().call_group(&"audio", &"set_volume", &"World", values.effects); get_tree().call_group(&"audio", &"set_volume", &"Music", values.music); get_tree().call_group(&"audio", &"set_muted", values.mute); return
	_bus(["Master"], 0.0 if values.mute else values.volume); _bus(["Effects", "SFX", "Sfx"], values.effects); _bus(["Music"], values.music)

func _bus(names: Array, v: float) -> void:
	for n: String in names:
		var i := AudioServer.get_bus_index(n)
		if i >= 0: AudioServer.set_bus_mute(i, v < 0.005); AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001))); return    # v squared: the ear hears it as even steps

## First start: a level from the kind and the name of the graphics card. measure() corrects it later.
static func guess_quality(card := RenderingServer.get_video_adapter_name(), kind := RenderingServer.get_video_adapter_type()) -> int:
	var n := card.to_upper()
	if kind != RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: return 1 if n.contains("RADEON 8") or n.contains("ARC 1") else LOW
	var r := RegEx.create_from_string("(RTX|GTX|RX|ARC\\s*\\(?T?M?\\)?\\s*[AB]) ?(\\d{3,4})"); var m := r.search(n)
	if m == null: return 1
	var num := int(m.get_string(2)); var tier := num % 100
	match m.get_string(1):
		"RTX":
			if n.contains("LAPTOP") or n.contains("MAX-Q"): tier -= 10
			return 2 if tier >= 60 or (num >= 5000 and tier >= 50) else 1
		"GTX": return 1 if num >= 1060 and num != 1630 and num != 1650 else LOW
		"RX": return 2 if (num >= 6600 and num < 10000) or num == 5700 else (1 if num >= 580 else LOW)
	return 2 if num >= 700 or num == 580 or num == 570 else 1       # Intel Arc

## Runs while the title is on the screen, until the player chooses a level himself: when the card is too slow, one level less.
func measure(dt: float) -> void:
	if hands_off or not values.auto or values.quality == LOW: return
	var id := get_viewport().get_viewport_rid()
	if _mt < 0.0: RenderingServer.viewport_set_measure_render_time(id, true); _mt = 0.0; _msum = 0.0; _mn = 0
	_mt += dt
	if _mt < 1.0: return
	var g := RenderingServer.viewport_get_measured_render_time_gpu(id); if g > 0.0: _msum += g; _mn += 1
	if _mt < 3.0 or _mn < 10: return
	var ms := _msum / _mn; var hz := DisplayServer.screen_get_refresh_rate(get_window().current_screen); var room := 1000.0 / clampf(hz if hz > 0.0 else 60.0, 60.0, 75.0) * 0.92; _mt = -1.0
	if ms > room: values.quality -= 1; apply(&"quality"); print("settings: %.1f ms for a picture is too slow, quality is now %d" % [ms, values.quality])
	else: values.auto = false; RenderingServer.viewport_set_measure_render_time(id, false)
	save(); changed.emit(&"quality")
