extends CanvasLayer
## UI - loading picture, title, menus, HUD. It follows Sim (see link.gd) and writes only through start(), set_paused(), quit_to_menu().
## For main:
##   await $Ui.load_game(["res://ocean/ocean.tscn", ...], self)   loads the modules behind the moving title, warms them up, then opens. A missing or broken module is left out.
##     Order in the tree = order of the paths. A module that has more to prepare gives  func warm_up()  (may use await) or  func warm_progress() -> float  (0..1). The title opens when all are done (or after 25 s).
##   or: call set_progress(v, "text") and at the end open(). If nobody calls these in the first frames, the interface opens at once.
## Command line (after "--"): --ui=0 hides everything, --ui=title|times|chapters|settings|controls|pause|over|play|end|loading opens that screen, --hints=0, --quality=0..3, --settings=<file name in user://>
signal opened

const S := preload("style.gd")
const Lettering := preload("lettering.gd")
const CREST := 0.77
const SAY := ["Shaping the wave", "Warming the water", "Waxing the board", "Waiting for the set"]
const NAV := {KEY_A: &"left", KEY_D: &"right", KEY_SPACE: &"ok", KEY_W: &"up", KEY_S: &"down", KEY_UP: &"up", KEY_DOWN: &"down", KEY_LEFT: &"left", KEY_RIGHT: &"right", KEY_ENTER: &"ok", KEY_KP_ENTER: &"ok", KEY_ESCAPE: &"esc"}
const PAD := {JOY_BUTTON_DPAD_UP: &"up_only", JOY_BUTTON_DPAD_DOWN: &"down", JOY_BUTTON_DPAD_LEFT: &"left", JOY_BUTTON_DPAD_RIGHT: &"right", JOY_BUTTON_A: &"ok", JOY_BUTTON_B: &"back", JOY_BUTTON_START: &"esc"}

var settings: Node = preload("settings.gd").new()
var link: RefCounted
var menus: Control = preload("menus.gd").new()
var hud: Control = preload("hud.gd").new()
const Card := preload("result_card.gd")
var card := Card.new()
var title: Control
var is_open := false
var state := &"demo"
var view := Vector2(1920, 1080)
var edge := Vector2(88, 56)

var _root := Control.new()
var _back: ColorRect
var _shade_title: ColorRect
var _shade_menu: ColorRect
var _load_text: Label
var _fps: Label
var _goal := 0.0
var _shown := 0.0
var _loading := false
var _want_open := false
var _t := 0.0
var _hidden := false
var _frames := 0
var _warming := 0
var load_log: PackedStringArray = []      ## time that each module took in one piece
var _down := {}                    ## keys that are down now
var _stale := {}                   ## keys that were down when the menu opened: they do nothing until they are free
var _stick := Vector2i.ZERO
var _stick_t := 0.0
var _mouse_t := 0
var _force := ""
var _rec_prev := 0.0
var _seen := &""
var _in := 0; var _in_t := 0.0; var _tale: Node = null; var _rank := ""      ## for the end card: seconds on the water, best rank of a fight
var _chapter := 0                   ## the chapter that runs, 0 = no story
var _mood_want := &""; var _mood_t := 0.0; var _mood := &"noon"
var _top_free := true              ## W was let go since it came to the first line: only a new press goes surfing
var _fn := 0
var _ft := 0.0

func _ready() -> void:
	add_to_group(&"ui"); layer = 50; process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 100; _force = Shot.arg("ui")
	add_child(settings); link = preload("link.gd").new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_root)
	_shade_menu = _full(preload("shade_menu.gdshader")); _shade_title = _full(preload("shade_title.gdshader")); _back = _full(preload("back.gdshader"))
	title = Lettering.new(); title.text = "BIG WAVE"; _root.add_child(title); _load_text = S.label(_root, 25, &"text", S.FOAM, false)
	_root.add_child(hud); hud.build(settings, link); _root.add_child(card); card.build(); _root.add_child(menus); menus.build(settings, link)
	_fps = S.label(_root, 19, &"text"); _fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menus.light.connect(func(m: StringName) -> void: _mood_want = m; _mood_t = 0.25); menus.chosen.connect(_on_chosen); menus.moved.connect(_sound.bind(&"move")); menus.selected.connect(_sound.bind(&"select")); menus.went_back.connect(_sound.bind(&"back"))
	get_viewport().size_changed.connect(_layout); _layout(); _draw_title(0.0)
	if _force == "0": _hidden = true; visible = false

func _reach() -> void: _shade_menu.material.set_shader_parameter(&"reach", edge.x + (960.0 if menus.current == &"settings" else (3600.0 if menus.current == &"chapters" else 700.0)))

func _full(sh: Shader) -> ColorRect:
	var c := ColorRect.new(); var m := ShaderMaterial.new(); m.shader = sh; c.material = m; c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; _root.add_child(c); return c

func _sound(n: StringName) -> void: 
	for a in get_tree().get_nodes_in_group(&"audio"): a.call(&"play_ui" if a.has_method(&"play_ui") else &"ui", n)

# ---- size: all places are in units of 1/1080 of the picture height. The engine draws the text new for each size, so it stays sharp. Small windows get a little larger text.
func _layout() -> void:
	var w := get_window(); var px := Vector2(w.size); if px.x < 64.0 or px.y < 64.0: return
	var f := minf(px.y, px.x * 0.6) / 1080.0; if f < 1.0: f = lerpf(1.0, f, 0.88)
	if absf(w.content_scale_factor - f) > 0.0005: w.content_scale_factor = f
	view = px / f; edge = Vector2(maxf(88.0, (view.x - view.y * 2.45) * 0.5), 56.0)      # very wide screens: not out in the corners
	for c in [_shade_title, _shade_menu, _back]: c.material.set_shader_parameter(&"px", view)
	_reach()
	title.place(Vector2(edge.x, edge.y + 312.0), 0.268); _load_text.position = Vector2(edge.x, edge.y + 338.0); _load_text.size = Vector2(700, 36)
	_fps.size = Vector2(400, 26); _fps.position = Vector2(view.x - edge.x - 400.0, view.y - 40.0); menus.layout(view, edge); hud.layout(view, edge); card.layout(view)

# ---- words and cards for the action and the story (docs/gauntlet/progress_ui.md). All go through one queue
func say(text: String, kind := &"plain", seconds := 1.4, sub := "") -> void:
	if text.begins_with("Tube:") and settings.tubes < hud.TUBES: text = text.replace("up to the lip", "up, into it")
	if hud.quiet and kind != &"danger": return      # the quiet scenes of the story belong to Nalu and the sea
	hud.words.say(text, kind, seconds, sub)
func tip(text: String, keys: Array = []) -> void:
	if text == "Stay low to pass it" and settings.tubes < hud.TUBES: text = ""      # while he learns, one advice about the tube: go in
	if keys == ["W"] and text == "go surfing": text = "Hold to go surfing"      # who only taps the key would think that nothing happens
	hud.words.tip(text, keys)
func say_nalu(text: String, seconds := 4.0) -> void: hud.words.say_nalu(text, seconds)
func chapter_card(name_: String, number := 0, seconds := 2.5) -> void: hud.words.card(&"chapter", name_, "Chapter %d" % number if number > 0 else "", seconds)
func rank_card(rank: String, reason: String, points := 0) -> void:
	if _rank == "" or "SABC".find(rank) < "SABC".find(_rank): _rank = rank
	var last: float = hud.take_held(); var more := "     Last combo +%s" % S.number(last) if last > 0.0 else ("     +%s" % S.number(points) if points > 0 else "")
	hud.words.card(&"rank", rank, reason.left(1).to_upper() + reason.substr(1) + more, 3.2)

# ---- loading
func set_progress(v: float, text := "") -> void:
	_loading = true; _goal = clampf(maxf(_goal, v), 0.0, 1.0); if text != "": _load_text.text = text

func open() -> void: _goal = 1.0; _want_open = true

func load_game(paths: Array, parent: Node) -> void:
	set_progress(0.02, SAY[0]); var tree := get_tree(); await tree.process_frame; await tree.process_frame; var todo: Array = []
	for p: String in paths:
		if ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p, "", true) == OK: todo.append(p)
		else: push_warning("ui: no module %s" % p)
	var scenes := {}; var n := maxi(todo.size(), 1)
	while scenes.size() < todo.size():
		var sum := 0.0
		for p: String in todo:
			if scenes.has(p): sum += 1.0; continue
			var pr := []; var st := ResourceLoader.load_threaded_get_status(p, pr)
			if st == ResourceLoader.THREAD_LOAD_LOADED: scenes[p] = ResourceLoader.load_threaded_get(p)
			elif st != ResourceLoader.THREAD_LOAD_IN_PROGRESS: scenes[p] = null; push_warning("ui: could not load %s" % p)
			sum += pr[0] if pr.size() else 0.0
		set_progress(0.6 * sum / n); await tree.process_frame
	set_progress(0.6, SAY[1]); var nodes: Array[Node] = []
	for i in todo.size():     # one module in a frame: the picture keeps moving
		if scenes[todo[i]] is PackedScene: var t1 := Time.get_ticks_usec(); var c: Node = scenes[todo[i]].instantiate(); parent.add_child(c); nodes.append(c); load_log.append("%s %d ms" % [c.name, (Time.get_ticks_usec() - t1) / 1000])
		set_progress(0.6 + 0.15 * (i + 1) / n); await tree.process_frame; await tree.process_frame
	settings.apply_all(); set_progress(0.76, SAY[2]); var t0 := Time.get_ticks_msec(); var calm_frames := 0; _warming = 0; var last := Time.get_ticks_usec()
	for c in nodes: if c.has_method(&"warm_up"): _warm(c)
	while Time.get_ticks_msec() - t0 < 25000:      # the scene is drawn behind the picture until every module is ready and the frames are even: then all shaders are built
		await tree.process_frame; var now := Time.get_ticks_usec(); var ms := (now - last) / 1000.0; last = now; var low := 1.0 if _warming == 0 else 0.5
		for c in nodes: if c.has_method(&"warm_progress"): low = minf(low, float(c.call(&"warm_progress")))
		calm_frames = calm_frames + 1 if ms < 40.0 and low >= 1.0 else 0; set_progress(0.76 + 0.2 * minf(low, calm_frames / 24.0), SAY[3] if low >= 1.0 else ""); if calm_frames >= 24: break
	open(); await opened

## Behind the loading picture: all letters in each size of the menus once, almost invisible. The end page comes in the middle of the game and must not stop it
var _ink: Control
func _warm_menus(frame: int) -> void:
	if frame == 5 and _ink: _ink.queue_free(); _ink = null
	if frame != 1: return
	_ink = Control.new(); _ink.modulate.a = 0.004; _ink.mouse_filter = Control.MOUSE_FILTER_IGNORE; _root.add_child(_ink); var seen := {}
	for l: Label in menus.find_children("*", "Label", true, false):
		var s := l.label_settings; if s == null or seen.has([s.font, s.font_size, s.stacked_outline_count]): continue
		seen[[s.font, s.font_size, s.stacked_outline_count]] = true; var c := Label.new(); c.label_settings = s; c.text = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789,.:;-+'!?& "; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ink.add_child(c)
func _warm(c: Node) -> void: _warming += 1; await c.call(&"warm_up"); _warming -= 1

func _draw_title(dt: float) -> void:
	_t += dt; var calm: bool = settings.values.calm; title.fill = _shown
	if is_open: var b := 0.0 if calm else 1.0; title.crest = CREST + 0.018 * b * sin(_t * 0.55); title.amp = 0.97 + 0.03 * b * sin(_t * 0.8 + 1.0)
	else: title.crest = CREST if calm else lerpf(-0.25, CREST, _shown); title.amp = 1.0 if calm else 0.45 + 0.52 * _shown

func _open_now() -> void:
	is_open = true; _shown = 1.0; state = link.state(); hud.reset(); _show_state(); opened.emit()
	match _force:
		"settings", "controls", "times", "chapters":
			if Shot.arg("chapter") != "": settings.chapter = int(Shot.arg("chapter")); menus.open_chapter = settings.chapter
			menus.show_screen(&"title"); menus.show_screen(StringName(_force))
		"pause": link.start(&"heat"); link.set_paused(true)
		"over":
			if link.stand_in: link.start(&"heat"); link.finish(Sim.score.duplicate())
			else: push_warning("ui: --ui=over needs a recorded ride (--ride=auto)")
		"play": _start(StringName(Shot.arg("mode", "heat")))
		"end": _start(&"free"); end_card([["Time on the water", "7:42"], ["Best fight", "S"], ["Balls thrown back", "19"]])

# ---- state
func _show_state() -> void:
	menus.story = _story() != null; menus.open_chapter = settings.chapter
	menus.where = ""; if hud.story and _tale.get(&"number") is int: var k := clampi(int(_tale.number), 1, 3); menus.where = "Chapter %d, %s" % [k, menus.CHAPTERS[k - 1][0]]; menus.voice = hud.words.last_voice
	match state:
		&"demo": menus.show_screen(&"title")
		&"pause": menus.show_screen(&"pause")
		&"over": menus.show_screen(&"over")
		_: menus.show_screen(&"")
	_stale = _down.duplicate(); _reach(); _cursor()

func _sync() -> void:
	var st: StringName = link.state(); if st == state: return
	var prev := state; state = st
	if st == &"over":
		var r: Dictionary = link.result(); var total := float(r.get("total", 0)); var old := maxf(_rec_prev, float(settings.records.get("heat", 0))); menus.results(r, old)
		if total > old: settings.records["heat"] = total; settings.save(); _sound(&"record")
	elif st == &"play" and prev != &"pause": hud.reset(); _rec_prev = link.record(link.mode)
	_show_state()

func _start(mode: StringName) -> void:
	_sound(&"start"); hud.words.reset(); state = &"demo"; _chapter = 0; var st := _story(); if st and st.get(&"on") == true and st.has_method(&"stop"): st.call(&"stop")
	_fight_mode(mode); link.start(mode); hud.swell.start(mode); card.stop(); _sync()
func _story() -> Node: return get_tree().get_first_node_in_group(&"story")
func _fight_mode(m: StringName) -> void: for a in get_tree().get_nodes_in_group(&"action"): if a.has_method(&"set_mode"): a.call(&"set_mode", m)
## The story sets the light and the fights by itself. Without its module the fight test runs, so the title still works
func _start_story(n: int) -> void:
	_sound(&"start"); hud.words.reset(); state = &"demo"; _fight_mode(&"story"); _chapter = n; _in = n; _in_t = 0.0; _rank = ""; var st := _story(); if st: st.call(&"begin", n)
	_mood = &""; link.start(&"free"); hud.swell.start(&""); card.stop(); _sync()
## The newest open chapter, or free surf when there is no story
func _go_on() -> void:
	if menus.story: _start_story(settings.chapter)
	else: _start(&"free")
## The time of the day. The change is soft, the sea behind the menu shows it at once
func light(m: StringName, seconds := 1.6) -> void:
	if m == _mood or m == &"": return
	for w in settings.modules(&"apply_mood"): w.call(&"apply_mood", m, seconds)
	_mood = m
## The time in each chapter, kept in the save. The end card adds what was played
func _count_time(dt: float) -> void:
	var v: Variant = _tale.get(&"number"); var n: int = v if v is int else _chapter; if n != _in: _in = n; _in_t = 0.0
	_in_t += dt
## STORY gives this at the end of a chapter: chapter, name, seconds, hits, falls, tube, lights, lights_of, rank, reason, goal. Chapters 1 and 2: a card on the black picture. Chapter 3: the end page shows it
func chapter_result(d: Dictionary) -> void:
	var last: float = hud.take_held(); if last > 0.0: d = d.duplicate(); d.combo = last
	var n := int(d.get("chapter", 0)); var rank := str(d.get("rank", "C")); var old := str(settings.ranks.get(n, "")); var better: bool = old == "" or "SABC".find(rank) < "SABC".find(old)
	if better: settings.ranks[n] = rank
	settings.goals[n] = str(d.get("goal", "")); settings.save(); _last_result = d
	if n < 3: hud.words.reset(); card.show_result(d, better and old != "")
var _last_result := {}
func chapter_done(n: int) -> void:
	if n == _in and _in_t > 1.0: settings.times[n] = _in_t; settings.save()
	if n + 1 > settings.chapter and n < 3: settings.chapter = n + 1; settings.save(); menus.open_chapter = settings.chapter
## The end of the story. He still sits on the water: Space = back to the title, W = surf on
func end_card(lines: Array = []) -> void:
	if lines.is_empty():
		lines = []
		if int(_last_result.get("chapter", 0)) == 3:
			lines = [["Blackout", "%s   %s" % [_last_result.rank, Card.reason(_last_result)]]]
			if int(_last_result.get("lights", -1)) >= 0: lines.append(["Lights passed", "%d of %d" % [int(_last_result.lights), int(_last_result.get("lights_of", 5))]])
			lines.append(["Next time", str(_last_result.goal)])
		var sum := 0.0; for n: int in settings.times: sum += float(settings.times[n])
		if sum >= 30.0: lines.append(["Time on the water", "%d:%02d" % [int(sum) / 60, int(sum) % 60]])
		if _rank != "" and lines.size() < 3: lines.append(["Best fight", _rank])
	hud.words.reset(); menus.end_lines(lines); menus.show_screen(&"end"); _stale = _down.duplicate(); _reach(); _cursor()

func _on_chosen(id: StringName) -> void:
	match id:
		&"chapter_1", &"chapter_2", &"chapter_3": _start_story(int(String(id).right(1)))
		&"free_noon", &"free_dawn", &"free_sunset", &"free_night": var m := StringName(String(id).substr(5)); settings.put(&"time", m); light(m, 1.0); _start(&"free")
		&"heat": light(&"noon", 1.0); _start(id)
		&"restart":
			if _chapter > 0 or hud.story: var st := _story(); _start_story(clampi(int(st.get(&"number")), 1, 3) if st else _chapter)      # the story goes to the next chapter by itself
			else: _start(link.mode)
		&"resume": link.set_paused(false); _sync()
		&"stay": menus.show_screen(&"")
		&"menu": menus.show_screen(&""); link.quit_to_menu(); _chapter = 0; _sync(); light(&"noon", 2.0)
		&"quit": settings.save(); get_tree().quit()

func pause() -> void: if link.state() == &"play": link.set_paused(true); _sync()

## W goes surfing at once. The key stays down, so the core sees it too and he keeps going.
func _go() -> void:
	match state:
		&"demo":
			if menus.current == &"times" or (menus.current == &"title" and menus.focused().id == &"times"): var m: StringName = settings.values.time; light(m, 1.0); _start(&"free")
			else: _go_on()
		&"play": menus.show_screen(&"")      # the end card: he surfs on
		&"pause": _sound(&"start"); link.set_paused(false); _sync()
		&"over": if Time.get_ticks_msec() - menus.shown_at > 1200: _start(link.mode)

func _process(dt: float) -> void:
	if _hidden:
		if not is_open and (_want_open or not _loading and _frames > 3): is_open = true; opened.emit()
		_frames += 1; return
	_frames += 1; if not _loading and _frames > 4 and _force != "loading": _goal = 1.0; _want_open = true; _shown = 1.0
	if _force == "loading": _goal = float(Shot.arg("at", "0.55")); _load_text.text = SAY[0] if _load_text.text == "" else _load_text.text
	if not is_open:
		_shown += (_goal - _shown) * (1.0 - exp(-minf(dt, 0.05) * (8.0 if _goal >= 1.0 else 4.0))); if _goal >= 1.0 and _shown > 0.985: _shown = 1.0
		if _want_open and _shown >= 1.0: _open_now()
	else:
		if hud.story and state == &"play": _count_time(dt)
		link.poll(dt); _sync(); if menus.current == &"title" and _back.modulate.a <= 0.0: settings.measure(dt)
	if menus.current != _seen: _seen = menus.current; _reach()
	if Shot.arg("nowarm") == "" and _frames <= 5: card.warm(_frames < 5, _frames); _warm_menus(_frames)
	if _frames == 1: hud.warm(true)
	elif _frames == 3: hud.warm(false)
	if _mood_t > 0.0: _mood_t -= dt; if _mood_t <= 0.0 and menus.current == &"times": light(_mood_want)
	if _seen == &"title" and _mood == &"" or (_seen == &"title" and _mood != &"noon" and _mood_want != &""): _mood_want = &""; light(&"noon")
	hud.cinema = hud.story and _tale.get(&"cinema") == true
	hud.story = _tale != null and is_instance_valid(_tale) and _tale.get(&"on") == true
	if _tale == null and _frames % 30 == 0: _tale = _story()
	card.calm = settings.values.calm
	if state == &"play": card.update(dt)
	elif state != &"pause" and card.visible and _frames > 5: card.stop()      # back to the title while the card is there: its black must not stay
	hud.calm = settings.values.calm; hud.mouse_until = _mouse_t; if _frames > 3: hud.update(dt, is_open and state == &"play" and menus.current == &"")
	var c: StringName = menus.current; _ramp(_back, not is_open, 0.0, 0.9, dt); _ramp(_load_text, not is_open, 0.2, 0.25, dt); var wide := c == &"title" or c == &"times" or c == &"end"; _ramp(_shade_title, wide, 0.4, 0.4, dt, true); _ramp(_shade_menu, c != &"" and not wide, 0.3, 0.3, dt, true)
	_ramp(title, not is_open or wide, 0.35, 0.2, dt); if title.visible: _draw_title(dt)
	_repeat_stick(dt); if state == &"play": _cursor()
	_fps.visible = settings.values.fps
	if _fps.visible:
		_fn += 1; _ft += dt
		if _ft > 0.5: _fps.text = "%d frames per second" % roundi(_fn / _ft); _fn = 0; _ft = 0.0

## Fade in or out. by_shader: the shade changes its own strength, because it takes light away and does not cover
func _ramp(n: CanvasItem, on: bool, up: float, down: float, dt: float, by_shader := false) -> void:
	var a: float = n.get_meta(&"a", 1.0 if n == _back or n == title or n == _load_text else 0.0); a = move_toward(a, 1.0 if on else 0.0, dt / maxf(up if on else down, 0.001)); n.set_meta(&"a", a); n.visible = a > 0.0; var e := smoothstep(0.0, 1.0, a)
	if by_shader: (n.material as ShaderMaterial).set_shader_parameter(&"amount", e)
	else: n.modulate.a = e

func _cursor() -> void:
	if settings.hands_off: return
	var m := Input.MOUSE_MODE_HIDDEN if state == &"play" and Time.get_ticks_msec() > _mouse_t else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != m: Input.mouse_mode = m

# ---- input
func _input(e: InputEvent) -> void:
	if _hidden: return
	if e is InputEventKey:
		var k: int = e.physical_keycode if e.physical_keycode else e.keycode
		if not e.pressed:
			_down.erase(k); _stale.erase(k); if k == KEY_W: _top_free = true
			return
		var old: bool = _stale.has(k) if e.echo else false; if not e.echo: _stale.erase(k)
		_down[k] = true; _device(false); if not is_open or old or e.alt_pressed or e.ctrl_pressed or e.meta_pressed or not NAV.has(k): return
		var menu: bool = menus.current != &""; _act(&"up_only" if k == KEY_UP else NAV[k], e.echo); if (menu and (k != KEY_W or menus.current != &"")) or k == KEY_ESCAPE: get_viewport().set_input_as_handled()     # W goes on to the core; Esc must not reach it a second time
	elif e is InputEventJoypadButton:
		if not e.pressed: return
		_device(true); if is_open and PAD.has(e.button_index): var menu: bool = menus.current != &""; _act(PAD[e.button_index], false); if menu or e.button_index == JOY_BUTTON_START: get_viewport().set_input_as_handled()
	elif e is InputEventJoypadMotion:
		if e.axis == JOY_AXIS_TRIGGER_RIGHT:
			var was: bool = _down.has(&"rt"); if e.axis_value > 0.5: _down[&"rt"] = true
			elif e.axis_value < 0.3: _down.erase(&"rt")
			if is_open and not was and _down.has(&"rt"): _device(true); _act(&"go", false)
		elif e.axis == JOY_AXIS_LEFT_X or e.axis == JOY_AXIS_LEFT_Y:
			var i := 0 if e.axis == JOY_AXIS_LEFT_X else 1; var v := signi(roundi(e.axis_value * 0.85)); if v != _stick[i]: _stick[i] = v; _stick_t = 0.38; if v != 0: _device(true); _stick_move()
	elif e is InputEventMouseMotion:
		if e.relative.length_squared() < 1.0: return
		_mouse_t = Time.get_ticks_msec() + 2200; _cursor(); if is_open: menus.hover(e.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and is_open:
		if not e.pressed: menus.release()
		elif menus.current != &"": menus.press(e.position)
		elif state == &"play" and Time.get_ticks_msec() < _mouse_t and hud.pause_button().has_point(e.position): pause()

func _stick_move() -> void:
	if not is_open or menus.current == &"": return
	if _stick.y != 0: _act(&"down" if _stick.y > 0 else &"up_only", true)
	elif _stick.x != 0: _act(&"right" if _stick.x > 0 else &"left", true)

func _repeat_stick(dt: float) -> void:
	if _stick == Vector2i.ZERO or menus.current == &"": return
	_stick_t -= dt; if _stick_t <= 0.0: _stick_t = 0.13; _stick_move()

func _device(pad: bool) -> void: if menus.pad != pad: menus.pad = pad; hud.pad = pad

func _act(a: StringName, echo: bool) -> void:
	if menus.current == &"":
		if a == &"esc": pause()
		return
	match a:
		&"up":      # on the title W on the first line goes surfing at once, everywhere else it only goes up
			if (menus.current == &"title" or menus.current == &"end") and menus.on_top():
				if not echo and _top_free: _go()
			else: menus.line(-1); _top_free = false
		&"up_only": menus.line(-1)
		&"down": menus.line(1)
		&"left", &"right":
			var d := 1 if a == &"right" else -1
			if menus.focused().id == &"value": menus.change(d)
			else: menus.step(d)
		&"ok": if not echo: menus.ok()
		&"go": if not echo and (menus.current == &"title" or menus.current == &"end"): _go()      # the right trigger. Never out of Settings into the game
		&"esc", &"back": if not echo: menus.back()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_down.clear(); if is_open and not _hidden and not settings.hands_off: pause()
