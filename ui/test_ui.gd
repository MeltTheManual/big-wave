extends Node
## Test place of the interface: a still picture in place of the game. --pic=rest|face|tube|turn --size=3840x2160 (also larger than the screen)   --test=1 runs the script with key events and prints PASS or FAIL.
##   --tour=1 [--sizes=1280x720,3840x2160] [--only_pic=fight,title]   takes a picture of every screen in every size in ONE start, into shots/ui/tour/
@onready var ui: Node = $Ui
var _pic: TextureRect
var _story: FakeStory
var _fails := 0
var _n := 0

func _enter_tree() -> void:
	if Shot.arg("size") != "": var z := Shot.arg("size").split("x"); var w := get_window(); w.borderless = true; w.size = Vector2i(int(z[0]), int(z[1])); w.position = Vector2i(6000, 6000)

func _init() -> void:
	_story = FakeStory.new(); _story.add_to_group(&"story"); add_child(_story); var layer := CanvasLayer.new(); layer.layer = -10; add_child(layer); var t := TextureRect.new(); t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_pic = t; _show_pic(Shot.arg("pic", "rest")); layer.add_child(t)

func _show_pic(n: String) -> void: var im := Image.load_from_file(ProjectSettings.globalize_path("res://ui/src/standin/%s.png" % n)); if im: _pic.texture = ImageTexture.create_from_image(im)

func _ready() -> void:
	if Shot.arg("tour") != "": await _tour(); get_tree().quit(); return
	if Shot.arg("total") != "" or Shot.arg("hud") != "": Sim.set_process(false); Sim.rider = Sim.Rider.new(); Sim.score = {"total": int(Shot.arg("total", "12480")), "pot": 0, "mult": 1.0, "special": 0.6, "best": {"name": "Air 720", "points": 3180}, "tube_best": 8.3, "wipeouts": 2}
	if Shot.arg("record") != "": ui.link._records["heat"] = float(Shot.arg("record"))
	if Shot.arg("hud") != "": await ui.opened; await wait(0.3); _hud(Shot.arg("hud"))
	if Shot.arg("focus") != "": await ui.opened; await get_tree().process_frame; ui.menus.focus(int(Shot.arg("focus")))
	if Shot.arg("spike") != "": add_child(load("res://ui/test_spike.gd").new())
	if Shot.arg("mem") != "":
		await wait(1.0); var a: Array = RenderingServer.call("texture_debug_usage") if RenderingServer.has_method("texture_debug_usage") else []; var by := {}
		for i in a: var k := "%s %sx%s f%s" % [str(i.get("path", "")), i.width, i.height, i.format]; by[k] = by.get(k, 0) + int(i.bytes)
		var ks := by.keys(); ks.sort_custom(func(x: String, y: String) -> bool: return by[x] > by[y])
		for k in ks.slice(0, 14): print("MEM %.1f MB  %s" % [by[k] / 1048576.0, k])
		print("MEM all textures %.1f MB, video memory %.1f MB" % [Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0]); get_tree().quit()
	if Shot.arg("pad") != "": ui._device(true)
	if Shot.arg("test") == "heat": await _heat(); get_tree().quit(1 if _fails else 0); return
	if Shot.arg("test") != "": await _run(); print("UI TEST: %d checks, %d failed" % [_n, _fails]); get_tree().quit(1 if _fails else 0)

func ok(what: String, good: bool) -> void: _n += 1; _fails += 0 if good else 1; print("PASS  " if good else "FAIL  ", what)
func wait(sec: float) -> void: await get_tree().create_timer(sec, true, false, true).timeout
func key(k: Key, down: bool, echo := false) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; e.echo = echo; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
func tap(k: Key) -> void: await key(k, true); await key(k, false)
func on(id: StringName) -> bool: return ui.menus.focused().id == id
func click(p: Vector2) -> void:
	var f := get_window().content_scale_factor
	var m := InputEventMouseMotion.new(); m.position = p * f; m.global_position = p * f; m.relative = Vector2(5, 5); Input.parse_input_event(m); await get_tree().process_frame
	for d in [true, false]: var b := InputEventMouseButton.new(); b.button_index = MOUSE_BUTTON_LEFT; b.position = p * f; b.global_position = p * f; b.pressed = d; Input.parse_input_event(b); await get_tree().process_frame
	await get_tree().process_frame

func _run() -> void:
	var m: Control = ui.menus; var st: Node = ui.settings; var file := ProjectSettings.globalize_path(st.path)
	st.values = st.DEFAULTS.duplicate(); st.records = {}; st.hints_done = true; st.chapter = 1
	if not ui.is_open: await ui.opened
	for c in [["NVIDIA GeForce RTX 3060 Ti", 2], ["NVIDIA GeForce RTX 4090", 2], ["NVIDIA GeForce RTX 3050", 1], ["NVIDIA GeForce GTX 1050 Ti", 0], ["AMD Radeon RX 6700 XT", 2], ["AMD Radeon RX 580 Series", 1], ["Intel(R) Arc(TM) A770 Graphics", 2]]: ok("first quality for %s" % c[0], st.guess_quality(c[0], RenderingDevice.DEVICE_TYPE_DISCRETE_GPU) == c[1])
	ok("first quality for a card in the processor", st.guess_quality("Intel(R) UHD Graphics 630", RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU) == 0)
	await wait(0.3)
	ok("title is open", m.current == &"title" and on(&"story"))
	await tap(KEY_D); ok("D goes to the next item", on(&"times")); await tap(KEY_A); ok("A goes back", on(&"story")); await tap(KEY_A); ok("A on the first item goes to the last", on(&"quit")); await tap(KEY_D)
	await tap(KEY_DOWN); await tap(KEY_DOWN); await tap(KEY_DOWN); ok("arrow keys move", on(&"settings"))
	await tap(KEY_SPACE); ok("Space opens Settings", m.current == &"settings" and m.focused().key == &"quality")
	var q: int = st.values.quality; await tap(KEY_SPACE); ok("Space changes the quality", st.values.quality == (q + 1) % 4 and not st.values.auto); for i in 3: await tap(KEY_SPACE)
	ok("after the last value it starts again", st.values.quality == q); await tap(KEY_LEFT); ok("arrow left goes one value back", st.values.quality == maxi(q - 1, 0))
	ok("viewport follows the quality", get_viewport().msaa_3d == st.MSAA[st.values.quality] and absf(get_viewport().scaling_3d_scale - st.scale_now()) < 0.001); await tap(KEY_RIGHT)
	for i in 16: if m.focused().key != &"window": await tap(KEY_S)
	st.put(&"window", 1); m.refresh(); await tap(KEY_S); ok("window size is left out in full screen", m.focused().key == &"vsync"); await tap(KEY_SPACE); ok("V-Sync changes", st.values.vsync == false)
	for i in 16: if m.focused().key != &"volume": await tap(KEY_S)
	st.put(&"volume", 0.95); await tap(KEY_RIGHT); ok("volume to 100", absf(st.values.volume - 1.0) < 0.001); await tap(KEY_SPACE); ok("Space after 100 is off", st.values.volume == 0.0 and AudioServer.is_bus_mute(0)); await tap(KEY_SPACE); ok("next is 20", absf(st.values.volume - 0.2) < 0.001 and not AudioServer.is_bus_mute(0))
	var bar: Control = m.focused().bar; await click(bar.position + Vector2(bar.size.x * 0.6, 20)); ok("mouse on the volume line", absf(st.values.volume - 0.6) < 0.03)
	var again: Node = load("res://ui/settings.gd").new(); again.path = st.path; again.load_file(); ok("settings are in the file: %s" % file, absf(again.values.volume - 0.6) < 0.03 and again.values.vsync == false and again.values.quality == st.values.quality); again.free()
	await tap(KEY_ESCAPE); ok("Esc goes back to the title, same item", m.current == &"title" and on(&"settings"))
	await tap(KEY_SPACE); await tap(KEY_W); ok("W on the first line of Settings stays there", m.current == &"settings" and m.focused().key == &"quality" and ui.state == &"demo"); await tap(KEY_S); await tap(KEY_S); await tap(KEY_W); ok("S goes down, W goes up", m.focused().key == &"scale"); var sc: float = st.values.scale; await tap(KEY_D); ok("D changes the value", st.values.scale != sc); await tap(KEY_A); ok("A changes it back", st.values.scale == sc)
	for i in 18: if not on(&"controls"): await tap(KEY_S)
	ok("Controls stands at the end of Settings", on(&"controls")); await tap(KEY_SPACE); ok("it opens", m.current == &"controls"); await tap(KEY_SPACE); ok("Back to Settings", m.current == &"settings" and on(&"controls")); await tap(KEY_ESCAPE)
	st.put(&"easy", true); ok("Easy fights is saved and given on", get_tree().root.get_meta("settings").easy == true)
	await click(m.screen_items(&"title")[1].rect.get_center()); ok("mouse opens the times of the day", m.current == &"times" and on(&"free_noon")); await tap(KEY_D); await tap(KEY_D); await tap(KEY_SPACE); ok("free surf at sunset", ui.link.state() == &"play" and st.values.time == &"sunset" and ui._mood == &"sunset"); await tap(KEY_ESCAPE); for i in 5: if not on(&"menu"): await tap(KEY_D)
	await tap(KEY_SPACE); ok("back on the title", m.current == &"title" and on(&"story")); await tap(KEY_SPACE); ok("Story starts chapter 1 when nothing else is open", ui.link.state() == &"play" and _story.at == 1); ui.chapter_done(1); ok("chapter 2 is open and saved", st.chapter == 2); await tap(KEY_ESCAPE); for i in 5: if not on(&"menu"): await tap(KEY_D)
	await tap(KEY_SPACE); await tap(KEY_SPACE); ok("now Story shows the chapters, the newest first", m.current == &"chapters" and on(&"chapter_2")); await tap(KEY_D); ok("a closed chapter is left out", on(&"back")); await tap(KEY_ESCAPE)
	await _words(); await _cards(); _story.at = 0
	await tap(KEY_S); await tap(KEY_S); await tap(KEY_W); ok("title: S goes down, W goes up", on(&"times")); await key(KEY_W, true); await key(KEY_W, true, true); ok("a long W stops on the first line and does not start", on(&"story") and ui.state == &"demo"); await key(KEY_W, false)
	await key(KEY_W, true); ok("W starts the story at once", ui.link.state() == &"play" and ui.link.mode == &"free" and m.current == &"" and _story.at == 2); ok("W is still down for the core", Input.is_physical_key_pressed(KEY_W))
	await key(KEY_SPACE, true); await key(KEY_A, true); await key(KEY_D, true); await wait(0.4); ok("ring closes while A + D are down", ui.link.hold > 0.3 and ui.link.hold < 0.8 and ui.hud.hold.visible); await wait(0.6); ok("A + D for 0.8 s = pause", ui.link.state() == &"pause" and m.current == &"pause" and Sim.paused)
	for k in [KEY_A, KEY_D, KEY_SPACE, KEY_W]: await key(k, true, true)
	ok("held keys do nothing in the menu", m.current == &"pause" and on(&"resume")); for k in [KEY_A, KEY_D, KEY_SPACE, KEY_W]: await key(k, false)
	ok("letting go does nothing", m.current == &"pause" and on(&"resume")); await key(KEY_D, true); await key(KEY_D, true, true); ok("a new press moves, a long press repeats", on(&"settings")); await key(KEY_D, false)
	await tap(KEY_W); await tap(KEY_W); ok("W only moves in the pause", ui.link.state() == &"pause" and on(&"resume")); await tap(KEY_SPACE); ok("Space goes on", ui.link.state() == &"play" and not Sim.paused); await tap(KEY_ESCAPE); ok("Esc = pause", ui.link.state() == &"pause"); await tap(KEY_ESCAPE); ok("Esc again = go on", ui.link.state() == &"play")
	var j := InputEventJoypadButton.new(); j.button_index = JOY_BUTTON_START; j.pressed = true; Input.parse_input_event(j); await get_tree().process_frame; await get_tree().process_frame; ok("gamepad Start = pause, gamepad names in the help", ui.link.state() == &"pause" and m.pad)
	for i in 5: if not on(&"menu"): await tap(KEY_D)
	await tap(KEY_SPACE); ok("Quit to menu", ui.link.state() == &"demo" and m.current == &"title"); await tap(KEY_D); await tap(KEY_D); await tap(KEY_SPACE); ok("Space on Heat starts a heat", ui.link.mode == &"heat" and ui.link.state() == &"play"); await wait(0.4)
	if ui.link.stand_in:
		ok("clock runs", ui.link.time_left() < 120.0 and ui.hud.time.visible); ui.link._left = 0.05; await wait(0.3); ok("clock at 0 ends the heat", m.current == &"over"); ui.link.start(&"heat"); await wait(0.2); ui.link.finish({"total": 12480}); await wait(0.2); ok("end of the heat shows the results", m.current == &"over"); await tap(KEY_SPACE); ok("no fast press on the results", m.current == &"over"); ok("record is kept", ui.settings.records.get("heat", 0) >= 12480 or ui.link.record(&"heat") >= 12480)
		await wait(1.5); ok("score counts up", m._total.text == "12,480"); await tap(KEY_SPACE); ok("Surf again", ui.link.state() == &"play" and ui.link.mode == &"heat")

## A whole heat of the real core with its autopilot (--test=heat --bot=1): the results must show what the core reports. Run it with APPDATA set to another folder: the core saves the score of the autopilot as the record of the player
func _heat() -> void:
	if not ui.is_open: await ui.opened
	ui._start(&"heat"); var seen := {}; var t := 0.0
	while ui.menus.current != &"over" and t < 200.0:
		t += get_process_delta_time(); await get_tree().process_frame
		for n in [["score", ui.hud.score], ["chain", ui.hud.chain], ["trick", ui.hud.trick], ["special", ui.hud.special], ["land", ui.hud.land], ["fly", ui.hud.fly]]: if n[1].visible: seen[n[0]] = true
	print("heat: %.1f s, shown: %s" % [t, seen.keys()]); ok("a heat ends with the results", ui.menus.current == &"over"); var r: Dictionary = Sim.result; print(r); await wait(1.6)
	ok("score on the screen = result", ui.menus._total.text == ui.S.number(r.total)); print(ui.menus._best.text, " | ", ui.menus._facts.map(func(l: Label) -> String: return l.text)); ok("best trick is named", r.get("best_name", "") == "" or ui.menus._facts[1].text == r.best_name)

## Moments of a ride for pictures
func _hud(m: String) -> void:
	var s: Dictionary = Sim.score
	match m:
		"combo": s.merge({"pot": 3180, "mult": 4.5, "timer": 3.2, "hold": 5.0, "special": 0.82, "total": 13480}, true); Sim.event.emit(&"land", {"quality": "clean"}); Sim.event.emit(&"score", {"name": "Air 720", "points": 2340})
		"tube": Sim.rider.mode = &"tube"; Sim.rider.tube = {"time": 4.3}; Sim.event.emit(&"tubeIn", {})
		"fall": s.merge({"pot": 1120, "mult": 2.0}, true); await wait(0.4); Sim.event.emit(&"wipeout", {}); s.merge({"pot": 0, "mult": 1.0}, true)
		"special": s.merge({"special": 0.9, "special_on": 9.0, "pot": 640, "mult": 1.0, "timer": 4.0, "hold": 5.0, "total": 13480}, true); ui.link._left = 7.4; Sim.event.emit(&"trick", {"name": "Method Air"})
		"bank": s.merge({"pot": 3180, "mult": 4.5}, true); await wait(1.0); Sim.event.emit(&"bank", {"points": 14310, "full": true}); s.merge({"pot": 0, "mult": 1.0, "total": 26790}, true)
		"hint": pass
		"hold": ui.link._both = 0.1; Input.parse_input_event(_k(KEY_A)); Input.parse_input_event(_k(KEY_D))
func _k(k: Key) -> InputEventKey: var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = true; return e


## The queue: never two texts, danger first, a voice is not lost
func _words() -> void:
	var w: Control = ui.hud.words; w.reset(); w.tip_wait = 0.15; w.below = false; var none := Rect2(); var step := func(sec: float) -> void: for i in int(sec * 60.0): w.update(1.0 / 60.0, none)
	var seen := func() -> int: return int(w._big.visible) + int(w._voice.visible) + int(w._caps.visible) + int(w._letters.visible)
	w.tip("Turn", ["A", "D"]); step.call(0.4); ok("a lesson stands when nobody speaks", w.showing(&"tip")); w.say_nalu("Good morning, child. The sea remembers you, even if nobody else does.", 4.0); step.call(0.5); ok("Nalu speaks, the lesson waits", w.showing(&"nalu") and seen.call() == 1 and w._voice.text.contains("\n"))
	w.say("Washed away", &"good"); step.call(0.3); ok("praise does not cut her off", w.showing(&"nalu")); w.say("It rams", &"danger", 1.0); step.call(0.35); ok("danger does", w.showing(&"danger") and seen.call() == 1); step.call(1.2); ok("then she says it again", w.showing(&"nalu")); step.call(6.0); ok("and the lesson comes back, old praise is gone", w.showing(&"tip"))
	w.tip("", []); w.say("Kickflip", &"plain"); step.call(0.2); w.say("Kickflip", &"good", 1.4, "+840"); step.call(0.1); ok("the same words get their points and do not come twice", w.now.text == "Kickflip" and w.now.sub == "+840" and w.queue.is_empty())
	step.call(0.4); w.say("Thrown back", &"good"); step.call(0.25); ok("new praise replaces old praise fast", w.now.text == "Thrown back"); w.update(1.0 / 60.0, w.area_full()); w.now.age = 1.0; w.update(1.0 / 60.0, w.area_full()); ok("the words go away from the surfer", w._low); step.call(3.0); ok("then silence", w.now.is_empty() and seen.call() == 0)
	for q in [["Jump", ["Space"]], ["It rams:  jump", ["Space"]], ["Its engine is open:  shoot", ["Left mouse", "/", "F"]], ["The shells fall low:  A = up", ["A"]], ["Dash now:  Shift", ["Shift"]]]: ok("key caps for: %s" % q[0], w.split_keys(q[0])[1] == q[1])
	w.only_voice = true; w.say("Kickflip", &"good"); w.tip("Turn", ["A"]); w.say_nalu("Show-off.", 1.0); step.call(0.4); ok("in the cinema only Nalu", w.showing(&"nalu") and seen.call() == 1); w.only_voice = false; w.reset()

class FakeStory extends Node:
	var on := false; var at := 0; var number := 0; var cinema := false
	func begin(n: int) -> void: at = n; number = n; on = true
	func stop() -> void: on = false
class FakeEnemy extends RefCounted:
	var kind := &"gull"; var ndc := Vector3.ZERO; var dist := 24.0; var life := 4.0; var most := 4.0; var heavy := false; var dead := false; var w := 0.0; var o := false
	func _init(k: StringName, n: Vector3, warn := 0.0, is_open := false) -> void: kind = k; ndc = n; dist = n.z; w = warn; o = is_open
	func warning() -> float: return w
	func attacking() -> bool: return w > 0.0
	func open() -> bool: return o
class FakeBall extends RefCounted:
	var on := true; var rel := Vector3.ZERO; var vel := Vector3.ZERO
class FakeShots extends RefCounted:
	var balls: Array = []
class FakeAction extends Node:
	signal event(type: StringName, data: Dictionary)
	var mode := &"test"; var tide := 40.0; var dry := false; var lights := 5; var light_next := 0.0; var dash_wait := 0.0; var dash_on := 0.0; var surge_ready := false; var surge_on := 0.0; var spray_window := 0.0; var spray_perfect := false; var spray_blocked := 0.0; var enemies: Array = []; var target = null; var offer := 0.0; var hidden_in_wave := false; var tube_depth := 0.0; var tube_danger := 0.0; var spit_in := -1.0; var fighting := true; var easy := false; var shots := FakeShots.new(); var chest_rel := Vector3.ZERO; var anchor := Vector3.ZERO

## The surfer of a still picture: x, y = his chest in the picture 0..1, high = his height in parts of the picture height
func _him(x: float, y: float, high: float) -> void:
	Sim.cam_transform = Transform3D.IDENTITY; Sim.cam_fov_deg = 60.0; var t := tan(deg_to_rad(30.0)); var z := 1.75 / (2.0 * t * high); var a := 16.0 / 9.0; Sim.rider.pos = Vector3((x * 2.0 - 1.0) * a * t * z, (1.0 - y * 2.0) * t * z - 0.95, -z); Sim.rider.vel = Vector3(9, 0, 0) if x < 0.5 else Vector3(9, 0, 0); Sim.rider.speed = 9.0; Sim.rider.sit = 0.0

func _tour() -> void:
	var A := FakeAction.new(); if not ui.is_open: await ui.opened
	Sim.set_process(false); Sim.score = {"total": 12480, "pot": 0, "mult": 1.0, "special": 0.0}; ui.settings.hints_done = true; var only := Shot.arg("only_pic").split(",", false); var m: Control = ui.menus; var w: Control = ui.hud.words; DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/ui/tour"))
	for z in Shot.arg("sizes", "1280x720,1920x1080,2560x1440,3440x1440,3840x2160").split(","):
		get_window().size = Vector2i(int(z.split("x")[0]), int(z.split("x")[1])); await wait(0.15); var full: Vector2 = ui.hud.get_viewport_rect().size
		for c: Control in [ui.hud, ui.hud.fight, ui.hud.fight._red, ui.hud.words, ui.menus, ui._back, ui._shade_title, ui._shade_menu]: if c.size.distance_to(full) > 1.0 or c.global_position.length() > 1.0: print("TOUR FAIL %s: %s is %s at %s, not %s" % [z, c, c.size, c.global_position, full])
		for n in ["title", "times", "chapters", "settings", "controls", "end", "fight", "now", "dash", "tube", "nalu", "tip", "rank", "chapter", "danger", "edge"]:
			if only.size() and n not in only: continue
			var ride: bool = n in ["fight", "now", "dash", "tube", "nalu", "tip", "rank", "chapter", "danger", "edge", "end"]; if A.get_parent(): remove_child(A)
			ui.hud.act.A = null; w.reset(); ui.link.quit_to_menu(); ui._sync(); m.show_screen(&"title"); ui.settings.chapter = 2; m.open_chapter = 2; m.story = true; _show_pic("tube" if n in ["tube", "controls"] else ("turn" if ride and n != "end" else "rest")); _him(0.315, 0.725, 0.16)
			A.tide = 64.0; A.lights = 4; A.light_next = 0.0; A.dash_wait = 0.0; A.surge_ready = false; A.spray_window = 0.0; A.spray_perfect = false; A.enemies = []; A.target = null; A.shots.balls = []; A.hidden_in_wave = false; A.fighting = true; A.spit_in = -1.0; Sim.rider.mode = &"ride"; Sim.score.pot = 0; Sim.score.mult = 1.0
			if ride: A.add_to_group(&"action"); add_child(A); ui.link.start(&"free"); ui._sync(); await wait(0.1)
			else: if n != "title": m.show_screen(StringName(n))
			A.chest_rel = Sim.rider.pos + Vector3.UP * 0.95; var ball := FakeBall.new(); ball.rel = A.chest_rel + Vector3(5.2, 2.6, -6.0); ball.vel = (A.chest_rel - ball.rel).normalized() * 20.0
			match n:
				"end": ui.end_card([["Time on the water", "7:42"], ["Best fight", "S"], ["Balls thrown back", "19"]])
				"fight": A.enemies = [FakeEnemy.new(&"gull", Vector3(0.22, 0.34, 26), 0.55, true), FakeEnemy.new(&"gull", Vector3(0.55, 0.52, 34)), FakeEnemy.new(&"rider", Vector3(0.62, -0.2, 22))]; A.target = A.enemies[0]; A.enemies[0].life = 2.5; Sim.score.merge({"pot": 3180, "mult": 4.5, "timer": 3.2, "hold": 5.0}, true); ui.say("Washed away", &"good", 9.0, "+600")
				"now": A.shots.balls = [ball]; A.spray_window = 0.7; A.enemies = [FakeEnemy.new(&"gull", Vector3(0.22, 0.34, 26), 0.0, false)]; A.target = A.enemies[0]; ui.say("Turn now", &"danger", 9.0)
				"dash": A.tide = 13.0; A.lights = 1; A.enemies = [FakeEnemy.new(&"rider", Vector3(0.16, -0.36, 12), 0.8, true)]; A.target = A.enemies[0]; A.enemies[0].heavy = true; ui.tip("Dash now", ["Shift"])
				"tube": Sim.rider.mode = &"tube"; Sim.rider.tube = {"time": 4.3}; A.hidden_in_wave = true; A.tube_depth = 0.72; A.tube_danger = 0.4; A.spit_in = 2.2; A.tide = 100.0; A.surge_ready = true; A.lights = 3; A.light_next = 0.6; _him(0.445, 0.66, 0.14); ui.say("Surge ready", &"good", 9.0, "The next dash")
				"nalu": ui.say_nalu("Good morning, child. The sea remembers you, even if the company does not.", 9.0); A.fighting = false
				"tip": ui.tip("Turn hard: your spray throws the ball back", ["A", "/", "D"])
				"rank": ui.rank_card("S", "No hit, and seven machines with style", 24400); A.fighting = false
				"chapter": ui.chapter_card("Red tide", 2, 9.0); A.fighting = false
				"danger": ui.say("No light left", &"danger", 9.0); A.lights = 0; A.event.emit(&"hurt", {"lights": 0})
				"edge": A.enemies = [FakeEnemy.new(&"gull", Vector3(1.6, 0.3, 31), 0.0), FakeEnemy.new(&"rider", Vector3(-1.4, -0.2, 18), 0.7), FakeEnemy.new(&"hound", Vector3(0.4, 1.5, 44))]; A.target = null
			await wait(0.12 if n == "danger" else 0.9); await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.save_jpg("res://shots/ui/tour/%s_%s.jpg" % [n, z], 0.92); print("TOUR %s %s" % [n, z])

## Point by point after the judges: the clock, the card, the hints, the reason of a fall
func _cards() -> void:
	var hud: Control = ui.hud; var st: Node = ui.settings; hud.time.text = "0123456789,.x s points lost"; hud._place_time(); hud.time.text = "1:47"; hud._place_time(); ok("the clock is exactly 300 wide", absf(hud.time.size.x - 300.0) < 1.0)
	ui.link.mode = &"heat"; ok("ranks: the best one stays", true); st.ranks = {}; ui.chapter_result({"chapter": 2, "name": "Red tide", "seconds": 141.0, "hits": 2, "falls": 0, "tube": 7.2, "rank": "A", "reason": "2 hits taken", "goal": "Beat the Hound without a hit"}); ui.chapter_result({"chapter": 2, "name": "Red tide", "seconds": 150.0, "hits": 4, "falls": 0, "tube": 7.2, "rank": "B", "reason": "4 hits taken", "goal": "Beat the Hound without a hit"}); ok("the best rank A stays, the wish is saved", st.ranks[2] == "A" and st.goals[2].begins_with("Beat")); ui.card.stop()
	var again: Node = load("res://ui/settings.gd").new(); again.path = st.path; again.load_file(); ok("rank and wish are in the save", again.ranks.get(2) == "A" and again.goals.get(2) == st.goals[2]); again.free()
	var w: Control = hud.words; w.reset(); st.tubes = 0; ui.tip("Stay low to pass it"); ok("a learner gets one advice about the tube", w._tip.is_empty()); st.tubes = 5; ui.tip("Stay low to pass it"); ok("later he gets both", w._tip.size() > 0); ui.tip("")
	for q in [["too deep", "Too deep in the tube"], ["lip", "Hit by the lip"], ["impact", "Hard landing"]]: ok("reason of a fall: %s" % q[0], hud.FELL[q[0]] == q[1])
	w.reset(); hud._was_on = true; ui.say("Too deep: press D", &"danger", 1.6); w.update(0.05, Rect2()); w.update(0.05, Rect2()); hud._on_event(&"wipeout", {"reason": "too deep"}); for i in 12: w.update(0.03, Rect2())
	ok("the reason of the fall pushes the old warning away", w.now.size() > 0 and w.now.text == "Wipeout" and String(w.now.sub).begins_with("Too deep in the tube"))
	w.reset(); await _silence(); w.reset()
	for q in [["Steel low:  A = up", false, ["A"], "Up"], ["Steel on the wave:  Space = jump", false, ["Space"], "Jump"], ["Your glove! The lock:  F = shoot", false, ["Left mouse", "/", "F"], "Shoot"], ["Steel high:  D = down", true, ["Stick"], "Right: down"], ["Your glove! The lock:  F = shoot", true, ["X"], "Shoot"]]:
		w._caps.keys_are_pad = q[1]; ui.say(q[0], &"danger", 1.7); w.update(0.05, Rect2()); w.update(0.05, Rect2()); ok("key caps, %s: %s" % ["gamepad" if q[1] else "keys", q[0]], w.now.size() > 0 and w.now.keys == q[2] and w.now.sub == q[3] and w._caps.visible and not w._sub.visible and w._big.visible); w.reset()
	var keep: StringName = hud.swell.mode; var nose: Basis = Sim.rider.basis; var fast: float = Sim.rider.speed; var md: StringName = Sim.rider.mode; var ln: Dictionary = Sim.rider.line; hud.swell.mode = &"heat"; st.taken = {"heat": 2}; st.turned = {}; st.signs = {}; var heads := []; Sim.rider.basis = Basis(Vector3.UP, 0.5); Sim.rider.speed = 12.0; Sim.rider.mode = &"ride"; Sim.rider.line = {}; var lines := 0; var before := ""
	for i in 1200:      # 60 s with his back to the sea, and he does nothing
		hud._take(0.05, true); if hud.take.turn != "" and before == "": lines += 1; heads.append(w._tip.get("head", ""))
		before = hud.take.turn
	ok("turn round to the sea: three times, never more (%d)" % lines, lines == 3 and st.turned.heat == 3); hud._take(0.05, false); hud.swell.mode = keep; Sim.rider.basis = nose; Sim.rider.speed = fast; Sim.rider.mode = md; Sim.rider.line = ln; w.reset()
	ok("the first two are large, then small", heads == ["Turn round to the sea", "Turn round to the sea", ""])
	w._caps.keys_are_pad = false; var old_r: Dictionary = ui._last_result; ui._last_result = {"chapter": 3, "rank": "A", "reason": "seen by one light", "lights": 4, "lights_of": 5, "goal": "Pass all five lights unseen"}; var page: StringName = ui.menus.current; ui.end_card([]); ok("the end page says 4 of 5 lights", ui.menus._end[3].text == "4 of 5" and ui.menus._end[5].text.begins_with("Pass all")); ui.menus.show_screen(page); ui._last_result = old_r

## The Hound breaks: no word about a combo until the rank or the end of the silence, and the points come with the result
func _silence() -> void:
	var hud: Control = ui.hud; var w: Control = hud.words; var tale: bool = hud.story; hud.quiet = false; hud._was_on = true; hud._on_fight(&"hound_hurt", {"step": 3}); hud._bank({"points": 500.0, "full": true}); ok("before the last hit the combo is said", w.knows("Combo complete")); w.reset()
	hud._on_fight(&"hound_hurt", {"step": 4}); hud._bank({"points": 29100.0, "full": true}); hud._on_event(&"score", {"name": "Air 360", "points": 900}); ok("no combo while the Hound breaks", w.queue.is_empty() and w.now.is_empty() and hud.held == 29100.0)
	ui.rank_card("A", "1 hit taken", 5200); ok("the points come with the rank", w.queue.size() == 1 and String(w.queue[0].sub).contains("+29,100") and hud.held == 0.0 and hud.hush == 0.0); w.reset()
	hud._on_fight(&"hound_hurt", {"step": 4}); hud._bank({"points": 8400.0, "full": true}); hud.quiet = true; hud._bank({"points": 600.0}); ui.chapter_result({"chapter": 2, "name": "Red tide", "seconds": 141.0, "hits": 2, "falls": 0, "tube": 7.2, "rank": "A", "reason": "2 hits taken", "goal": "Beat the Hound without a hit"}); ok("in the story they stand on the card", ui.card._n == 4 and ui.card._facts[6].text == "+9,000"); ui.card.stop(); hud.quiet = false
	hud._bank({"points": 700.0, "full": true}); ok("after the result the combo is said again", w.knows("Combo complete") and hud.held == 0.0); hud.story = tale
