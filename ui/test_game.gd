extends Node3D
## The whole game with menu, action and the real story, driven by real key events. Pictures in shots/ui/game/, answers PASS or FAIL.
##   python tools/run.py --timeout=150 godot res://ui/test_game.tscn --resolution 960x540 --fixed-fps 30 -- --settings=ui_game --plan=menu
##   --plan=menu     story start, chapters, times of the day, W on the title, end card, back      --plan=fight --player=both   a fight of the action, looks if words lie on him or on a machine
@onready var ui: Node = $Ui
var _cam := Camera3D.new()
var _fails := 0; var _n := 0; var _last := {}

func _ready() -> void:
	process_priority = -50; _cam.add_to_group("main_camera"); _cam.far = 12000.0; add_child(_cam); _cam.current = true; ui.settings.chapter = 1; ui.settings.hints_done = false; ui.settings.values.time = &"noon"; DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/ui/game"))
	await ui.load_game(["world", "ocean", "surfer", "fx", "audio", "action", Shot.arg("tale", "story")].map(func(m: String) -> String: return "res://%s/%s.tscn" % [m, m]), self)
	if Shot.arg("calm") != "": ui.settings.values.calm = true
	await wait(1.2)
	if Shot.arg("plan", "menu") == "fight": await _fight()
	elif Shot.arg("plan") == "first": await _first()
	elif Shot.arg("plan") == "story": await _watch()
	elif Shot.arg("plan") == "end": await _end_of_chapter()
	elif Shot.arg("plan") == "deep": await _deep()
	elif Shot.arg("plan") == "stops": await _stops()
	elif Shot.arg("plan") == "idle": await _nothing()
	elif Shot.arg("plan") == "take": await _learn_to_take()
	elif Shot.arg("plan") == "waves": await _waves()
	elif Shot.arg("plan") == "heat": await _clock()
	elif Shot.arg("plan") == "cards": await _show_cards()
	else: await _menu()
	print("GAME TEST: %d checks, %d failed" % [_n, _fails]); get_tree().quit(1 if _fails else 0)
func _process(_d: float) -> void: _cam.global_transform = Sim.cam_transform; _cam.fov = Sim.cam_fov_deg

func ok(what: String, good: bool) -> void: _n += 1; _fails += 0 if good else 1; print("PASS  " if good else "FAIL  ", what)
func wait(sec: float) -> void: await get_tree().create_timer(sec, true, false, true).timeout
func key(k: Key, down: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
func tap(k: Key) -> void: await key(k, true); await key(k, false)
func pic(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("res://shots/ui/game/%s_%s.jpg" % [Shot.arg("tag", "a"), n], 0.92)
func to(id: StringName) -> void: for i in 8: if ui.menus.focused().id != id: await tap(KEY_D)
func leave() -> void: await tap(KEY_ESCAPE); await wait(0.3); await to(&"menu"); await tap(KEY_SPACE); await wait(2.6)

func _menu() -> void:
	var m: Control = ui.menus; var st: Node = get_tree().get_first_node_in_group(&"story"); var w: Node = get_tree().get_first_node_in_group(&"world"); var A: Node = get_tree().get_first_node_in_group(&"action"); ok("the real story and the real action are there", st != null and A != null)
	ok("the title shows Story first", m.current == &"title" and m.focused().id == &"story" and not st.on); await pic("01_title")
	await tap(KEY_SPACE); await wait(0.5); ok("Story starts chapter 1", st.on and st.number == 1 and ui.state == &"play" and m.current == &""); await wait(3.0); await pic("02_card"); ok("the glove sleeps: no TIDE arc", A.asleep and ui.hud.fight._a <= 0.01); ok("no surf school in the story", ui.hud.story and not ui.hud.words._tip_from.has(&"school"))
	await wait(3.6); await pic("03_nalu"); print("words: ", ui.hud.words.log); await leave(); ok("back on the title, the story has stopped", m.current == &"title" and not st.on and ui.state == &"demo"); ok("the light is noon again", w.mood.name == &"noon"); await pic("04_title_again")
	ui.chapter_done(1); m.show_screen(&""); m.show_screen(&"title"); await wait(0.3); ok("chapter 2 is open", ui.settings.chapter == 2 and m.open_chapter == 2); await to(&"story"); await tap(KEY_SPACE); await wait(0.6); ok("the choice of chapters", m.current == &"chapters" and m.focused().id == &"chapter_2"); await pic("05_chapters")
	await tap(KEY_SPACE); await wait(4.0); ok("Red tide runs at sunset", st.on and st.number == 2 and w.mood.name == &"sunset"); await pic("06_red"); await leave()
	await to(&"times"); await tap(KEY_SPACE); await wait(0.4); ok("times of the day", m.current == &"times")
	for q in [[&"dawn", "07_dawn"], [&"sunset", "08_sunset"], [&"night", "09_night"]]: await tap(KEY_D); await wait(2.4); ok("the sea behind the menu shows %s" % q[0], w.mood.name == q[0] and w.mood.k >= 1.0); await pic(q[1])
	await tap(KEY_SPACE); await wait(1.5); ok("free surf at night, no story, no fight", ui.state == &"play" and not st.on and w.mood.name == &"night" and not ui.hud.fight._a > 0.01); ok("no machines", A.enemies.is_empty()); await pic("10_free_night"); await leave(); await to(&"times"); await tap(KEY_SPACE); await wait(2.4); ok("the menu opens with the last choice, and the sea shows it", m.focused().id == &"free_night" and w.mood.name == &"night"); await tap(KEY_ESCAPE); await wait(2.2); ok("back on the title it is noon", w.mood.name == &"noon"); await to(&"story")
	await key(KEY_W, true); await wait(0.6); ok("W on the title goes on with the story, chapter 2", st.on and st.number == 2); await key(KEY_W, false); await wait(1.0)
	ui.end_card([]); await wait(0.8); ok("end card", m.current == &"end"); await pic("11_end"); await tap(KEY_SPACE); await wait(0.3); ok("Stay on the water", m.current == &"" and ui.state == &"play"); ui.end_card([]); await wait(0.4); await to(&"menu"); await tap(KEY_SPACE); await wait(2.6); ok("Back to the title", m.current == &"title" and ui.state == &"demo" and not st.on); await pic("12_title")

## A fight with the test player (--action=test --player=both). Each picture is asked: do the words touch him or a machine that he must see? How many words come?
func _fight() -> void:
	var hud: Control = ui.hud; var A: Node = get_tree().get_first_node_in_group(&"action"); ui._start(StringName(Shot.arg("mode", "free"))); var t := 0.0; var on_him := 0.0; var on_foe := 0.0; var shown := 0.0; var next := 6.0; var long := float(Shot.arg("sec", "60")); var step := float(Shot.arg("every", "1.5")); var faults := {}; var arc_far := 0.0; var arc_in := 0
	if Shot.arg("light") != "": ui.light(StringName(Shot.arg("light")), 0.0)
	while t < long:
		await get_tree().process_frame; t += get_process_delta_time(); var w: Control = hud.words
		if w.now.size() and w._a > 0.5:
			shown += get_process_delta_time(); var r: Rect2 = w.area_full()
			if r.intersects(hud.fight.him): on_him += get_process_delta_time(); faults["him: " + w.now.text] = snappedf(t, 0.1)
			for e in A.enemies: if e.in_view and not e.dead and r.has_point(hud.fight._place(e.ndc)): on_foe += get_process_delta_time(); faults["%s: %s" % [e.kind, w.now.text]] = snappedf(t, 0.1)
		if hud.fight._a > 0.5 and hud.fight.him.size.x > 0.0: for q in [0.0, 0.5, 1.0]: if hud.fight.him.grow(-hud.fight.him.size.x * 0.22).has_point(hud.fight._on_arc(q)): arc_in += 1; if faults.size() < 12: faults["arc %.1f" % t] = "r %.0f him %s c %s" % [hud.fight._r, hud.fight.him, hud.fight._c]
		if t > next: next += step; await pic("f_%05.1f" % t)
	print("FIGHT %.0f s: words on the screen %.0f %%, on him %.2f s, on a machine %.2f s, arc points inside of him %d, texts %d" % [t, 100.0 * shown / t, on_him, on_foe, arc_in, hud.words.log.size()]); print("faults ", faults)
	for l in hud.words.log: print("  ", l)
	var want := Shot.arg("window").split("x"); await RenderingServer.frame_post_draw; var real := get_viewport().get_texture().get_image().get_size(); ok("the picture is really %s (%s)" % [Shot.arg("window"), real], want.size() == 2 and int(real.x) == int(want[0]) and int(real.y) == int(want[1]))
	ok("no words on him", on_him < 0.2); ok("words on a machine at most 3 % of the time", on_foe < t * 0.03); ok("the arc is beside him", arc_in == 0)

## A new player, no saved settings: what does he see, second by second, when he presses Space and then nothing?
func _first() -> void:
	ui.settings.chapter = 1; var w: Control = ui.hud.words; await pic("0_title"); var key_at := -1.0; var t := 0.0; var next := 1.0; await tap(KEY_SPACE)
	while t < 13.0:
		await get_tree().process_frame; t += get_process_delta_time()
		if key_at < 0.0 and w._caps.visible and w._a > 0.6: key_at = t
		if t > next: await pic("%02d" % int(next)); next += 1.0
	print("FIRST: the key W is on the screen after %.1f s" % key_at); ok("the key comes in the first 5 seconds", key_at > 0.0 and key_at < 5.0)
	await key(KEY_W, true); await wait(1.5); ok("he rides, the lesson is gone", Sim.rider.speed > 3.0 and not w._caps.visible); await wait(1.5); await pic("w3"); await key(KEY_W, false)
	for l in w.log: print("  ", l)

## A chapter from the menu, played by the test player of the action (--player=both), to its end: --chapter=2. Looks every --every seconds
func _watch() -> void:
	var n := int(Shot.arg("chapter", "2")); var st: Node = get_tree().get_first_node_in_group(&"story"); var hud: Control = ui.hud; var w: Control = hud.words; ui.settings.chapter = n; ui.menus.open_chapter = n
	ui.menus.chosen.emit(StringName("chapter_%d" % n)); var t := 0.0; var next := 1.0; var step := float(Shot.arg("every", "4")); var bad := {}; var hush := 0.0; var signs := {}; var hush_pic := false; var card_pic := false; var cue := ""; var on_him := 0.0; var up := float(Shot.arg("sec", "260"))
	while t < up and ui.menus.current != &"end" and (st.number == n or t < 2.0):
		await get_tree().process_frame; t += get_process_delta_time()
		if Shot.arg("light") != "" and t > 0.8 and ui._mood == &"": ui.light(StringName(Shot.arg("light")), 0.0)      # a start in the middle does not have the light of the scene
		if st.id() != cue: cue = st.id(); print("CUE %.1f %s   fighting %s arc %.2f cinema %s" % [t, cue, hud.act.fighting, hud.fight._a, hud.cinema])
		if hud.quiet and hud.score.modulate.a > 0.98: bad["score in the calm, cue " + cue] = snappedf(t, 0.1)
		if hud.act.A and not hud.act.fighting and hud.act.number(&"waking", 1.0) >= 1.0 and (hud.fight._a > 0.99 or (hud.fight._tube_a > 0.99 and not hud.act.in_tube)): bad["arc in the calm, cue " + cue] = snappedf(t, 0.1)
		if hud.cinema and w.now.size() and w.now.kind != &"nalu" and w._a > 0.9: bad["words in the cinema: " + w.now.text] = snappedf(t, 0.1)
		if w.now.size() and w._a > 0.5 and w.now.kind != &"chapter" and w.area_full().intersects(hud.fight.him.grow(-12.0)): on_him += get_process_delta_time(); if on_him > 0.2: bad["on him: " + w.now.text] = snappedf(t, 0.1)      # the same limit as in the fight
		if w.now.size() and w.now.kind == &"danger" and w.now.get("keys", []).size() > 0 and w._a > 0.95 and w.now.age > 0.35 and not signs.has(w.now.text): signs[w.now.text] = "%s %s" % ["".join(w.now.keys), w.now.sub]; await pic("c%d_sign_%d" % [n, signs.size()])
		if hud.hush > 0.0:
			hush += get_process_delta_time(); if w.now.size() and w._a > 0.3 and hush > 1.6 and w.now.kind in [&"good", &"plain", &"news"]: bad["words while the Hound breaks: " + w.now.text] = snappedf(t, 0.1)
			if hud.chain.modulate.a > 0.5 and hush > 1.0: bad["combo while the Hound breaks"] = snappedf(t, 0.1)
			if hush > 4.0 and not hush_pic: hush_pic = true; await pic("c%d_break" % n)
		if ui.card._a > 0.99 and ui.card._t > 2.0 and not card_pic: card_pic = true; await pic("c%d_card" % n)
		if t > next: await pic("c%d_%05.1f" % [n, t]); next += step
	await wait(1.2); await pic("c%d_last" % n); print("WATCH chapter %d, %.0f s, words on him %.2f s, screen %s, times %s" % [n, t, on_him, ui.menus.current, ui.settings.times]); print("faults ", bad)
	for l in w.log: print("  ", l)
	print("RESULT %s, silence %.1f s, last result %s" % [ui.card._facts.map(func(l: Label) -> String: return l.text), hush, ui._last_result]); if n == 2: ok("the Hound broke in silence", hush_pic)
	print("SIGNS ", signs); if n == 3 and Shot.arg("hands") != "": ok("the four signs of the ship have key caps (%d signs)" % signs.size(), ["Steel low", "Steel high", "Steel on the wave", "Your glove! The lock"].all(func(q: String) -> bool: return signs.has(q)))
	if n < 3: ok("the card was on the screen", card_pic)
	ok("chapter %d goes to its end" % n, st.number != n or ui.menus.current == &"end"); ok("nothing in the way", bad.is_empty())
	if n == 3: ok("the end card has no 0:00", not ui.menus._end[1].text.begins_with("0:0")); print("END CARD ", ui.menus._end.map(func(l: Label) -> String: return l.text))

## When does the first good wave reach him? Heat and Free surf, from a fresh title and after a story, he only holds W
func _waves() -> void:
	for q in [["heat, fresh", &"heat"], ["free surf", &"free_noon"], ["heat after the story", &"heat"], ["free surf after the story", &"free_dawn"]]:
		if String(q[0]).contains("after"): ui.menus.chosen.emit(&"chapter_1"); await wait(2.0); await key(KEY_W, true); await wait(9.0); await key(KEY_W, false); ui.menus.chosen.emit(&"menu"); await wait(0.5)
		ui.menus.chosen.emit(q[1]); await wait(0.3); await key(KEY_W, true); var t := 0.0; var sign_at := -1.0; var w: Control = ui.hud.swell
		while t < 40.0 and w.first < 0.0:
			await get_tree().process_frame; t += get_process_delta_time()
			if sign_at < 0.0 and w._a > 0.9: sign_at = t; _probe(w, q[0]); await pic("sign_%s" % String(q[0]).replace(" ", "_").replace(",", ""))
		await pic("wave_%s" % String(q[0]).replace(" ", "_").replace(",", "")); print("FIRST wave, %s: %.1f s, sign after %.1f s, height %.1f m" % [q[0], w.first, sign_at, Sim.rider.H]); var most := 10.5 if q[1] == &"heat" else 17.0
		ok("%s: first wave in time" % q[0], w.first > 0.0 and w.first <= most); await wait(2.0); await key(KEY_W, false); ui.menus.chosen.emit(&"menu"); await wait(0.6)

## A real heat: the clock at 1:30 and in the last seconds is complete on the screen. Then the results
func _clock() -> void:
	ui.menus.chosen.emit(&"heat"); await wait(0.3); await key(KEY_W, true); var seen := {}; var out := 0; var none := 0.0; var flat := 0.0; var worst := 0.0; var turning := false; var on_time := false; var way := KEY_D; var lines := {}; ui.settings.turned = {}; ui.settings.signs = {}; var clock: Label = ui.hud.time
	while ui.state == &"play" and Sim.time_left > 0.0:
		await get_tree().process_frame; var sec := ceili(Sim.time_left); if Shot.arg("trace") != "" and int(Sim.time) != int(Sim.time - get_process_delta_time()): print("TRACE left %3d mode %s next %.1f flat %.1f ask %.1f H %.1f alert %.2f z %.0f zone %.0f speed %.0f nose z %.1f waves %s" % [sec, Sim.rider.mode, Sim.waves.next_in(), ui.hud.swell._flat, ui.hud.swell._ask, Sim.rider.H, Sim.rider.alert, Sim.rider.pos.z, Sim.zone, Sim.rider.speed, Sim.rider.basis.z.z, range(8).map(func(i: int) -> String: return "%.0f:%.0f" % [Sim.rider.rest.y - Sim.wave_a[i * 4], Sim.wave_a[i * 4 + 1]])])
		# after a ride he looks to the shore. He turns round only when the line says so (three times), later by himself
		var tk = ui.hud.take; var said: int = int(ui.settings.turned.get("heat", 0)); var shown_: bool = ui.hud.words._caps.visible and ui.hud.words._a > 0.6 and (String(ui.hud.words.now.get("head", "")) + ui.hud.words.now.get("text", "")).to_lower().contains("round to the sea")
		if tk.turn != "" and shown_ and not lines.has(said): lines[said] = "%s at %d s" % [tk.turn, sec]; way = KEY_A if tk.turn == "A" else KEY_D; await pic("round_%d" % said); on_time = true
		var round_: bool = Sim.rider.line.is_empty() and Sim.rider.mode == &"ride" and ((on_time and tk.turn != "") or (said >= 3 and Sim.rider.basis.z.z > (-0.6 if turning else 0.2)))
		if tk.turn == "": on_time = false
		if round_ != turning: turning = round_; await key(way, turning)
		flat = ui.hud.swell._flat; worst = maxf(worst, flat)
		var w: float = clock.label_settings.font.get_string_size(clock.text, HORIZONTAL_ALIGNMENT_LEFT, -1, clock.label_settings.font_size).x * clock.scale.x; var right: float = clock.get_global_transform().origin.x + clock.size.x * clock.scale.x; if right > ui.view.x - 20.0 or right - w < 0.0 or not clock.visible: out += 1
		for s in [90, 30, 5, 2]: if sec == s and not seen.has(s): seen[s] = true; await wait(0.5); await pic("clock_%03d" % s)
	await key(way, false); await key(KEY_W, false); print("HEAT: lines to turn round ", lines); ok("the line to turn round came, at most three times", lines.size() >= 1 and int(ui.settings.turned.get("heat", 0)) <= 3); print("HEAT: clock out of the picture in %d frames, longest time on flat water %.1f s, W, and the key of the line, score %d" % [out, worst, int(Sim.score.get("total", 0))]); ok("never long flat water", worst < 16.0); ok("the clock is always complete", out == 0 and seen.size() == 4); await wait(2.5); await pic("results"); ok("results", ui.menus.current == &"over")

## Pictures of the new cards: result, end, chapter menu with ranks, pause in the story
func _show_cards() -> void:
	var A := {"chapter": 1, "name": "First light", "seconds": 98.0, "hits": 0, "falls": 0, "tube": 6.4, "lights": -1, "rank": "S", "reason": "not a single hit", "goal": "Throw a ball back"}; var B := {"chapter": 2, "name": "Red tide", "seconds": 141.0, "hits": 2, "falls": 0, "tube": 7.2, "lights": -1, "rank": "A", "reason": "2 hits taken", "goal": "Beat the Hound without a hit"}; var C := {"chapter": 3, "name": "Blackout", "seconds": 179.0, "hits": 0, "falls": 2, "tube": 6.1, "lights": 1, "rank": "B", "reason": "2 falls", "goal": "Pass both lights unseen"}
	ui.settings.ranks = {}; ui.settings.goals = {}; ui.settings.chapter = 3; ui.menus.chosen.emit(&"chapter_1"); var st: Node = get_tree().get_first_node_in_group(&"story"); await wait(6.0); await tap(KEY_ESCAPE); await wait(0.6); await pic("pause"); ok("the pause names the chapter and her last words", ui.menus._pause_info.text == "Chapter 1, First light" and ui.menus._pause_voice.text.length() > 10); await tap(KEY_SPACE); await wait(0.3)
	st.veil.to(Color.BLACK, 1.0, 0.5); await wait(0.6)
	for d in [A, B]: ui.chapter_result(d); await wait(2.2); await pic("card_%d" % d.chapter); await wait(3.1); ok("the card has gone before the next chapter", not ui.card.visible)
	ui.chapter_result(A); await wait(1.5); ok("the card is there", ui.card._a > 0.9 and ui.card.dark > 0.99); await tap(KEY_ESCAPE); await wait(0.6); await pic("card_paused"); ui.menus.chosen.emit(&"menu"); await wait(0.6); ok("back to the title from the card: the black has gone", not ui.card.visible and ui.card.dark == 0.0); await pic("card_left"); ui.menus.chosen.emit(&"chapter_1"); await wait(1.0)
	st.veil.to(Color.BLACK, 0.0, 0.3); ui.chapter_result(C); ui.end_card([]); await wait(1.0); await pic("card_end"); ui.menus.chosen.emit(&"menu"); await wait(1.0); await to(&"story"); await tap(KEY_SPACE); await wait(0.8); await pic("card_chapters"); ok("ranks in the chapter menu", ui.menus.current == &"chapters" and ui.settings.ranks.size() == 3)
	await tap(KEY_S); ok("S goes to Back", ui.menus.focused().id == &"back"); await tap(KEY_W); ok("W returns to the picture", ui.menus.focused().id == &"chapter_3"); await tap(KEY_ESCAPE); await to(&"settings"); await tap(KEY_SPACE); await wait(0.6); await pic("card_settings")

## The real story gives its result at the end of a chapter (it runs 3 s, then goes to its last cue). And a fall says its reason
func _end_of_chapter() -> void:
	var n := int(Shot.arg("from", "1")); var st: Node = get_tree().get_first_node_in_group(&"story"); ui.settings.ranks = {}; ui.settings.goals = {}; ui.menus.chosen.emit(StringName("chapter_%d" % n)); await wait(3.0); st.go(st._index("end")); var t := 0.0; var shown := 0.0; var over := false; var name_ := ""; var next := -1.0; var early := 0; var words_at := -1.0
	while t < 12.0:
		await get_tree().process_frame; t += get_process_delta_time()
		if next < 0.0 and st.number != n: next = t; ok("the card has gone before the next chapter", ui.card._a <= 0.01)
		if ui.card._a > 0.02:
			if ui.card.dark < 0.97: early += 1
			if words_at < 0.0:
				words_at = t; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); var most := 0.0
				for x in range(0, im.get_width(), 8): for y in range(int(im.get_height() * 0.74), im.get_height(), 8): most = maxf(most, im.get_pixel(x, y).get_luminance())
				im = null; ok("black before the first word: brightest point of the lower part %.3f, first word after %.2f s" % [most, t], most < 0.03); await pic("first_word")
		if ui.card._a > 0.9:
			shown += get_process_delta_time(); name_ = ui.card._name.text; over = over or (ui.hud.words.now.size() > 0 and ui.hud.words._a > 0.3)
			if shown > 2.0 and shown < 2.04: await pic("result")
	print("RESULT card of %s: %.1f s on the screen, words over it %s, next chapter after %.1f s, ranks %s goals %s" % [name_, shown, over, next, ui.settings.ranks, ui.settings.goals]); ok("no word before it is black (%d pictures)" % early, early == 0 and words_at > 0.0); ok("the story shows its result", shown > 3.3 and ui.settings.ranks.keys() == [n] and ui.settings.goals.has(n)); ok("no other words over the card", not over)
	ui.menus.chosen.emit(&"menu"); await wait(0.8); ui.menus.chosen.emit(&"free_noon"); await wait(1.0); await key(KEY_W, true); await wait(2.0); Sim.native.fall(); await wait(0.5); await pic("fall"); ok("a fall says its reason: %s" % ui.hud.words._sub.text, ui.hud.words._big.text == "Wipeout" and ui.hud.words._sub.text.begins_with("Lost the balance")); await key(KEY_W, false)

## Is the sign where he sees the wave? The highest water in each direction from 15 to 260 m, only what the picture shows, and the water under the sign
func _probe(w: Control, name_: String) -> void:
	var r = Sim.rider; var best := 0.0; var under := 0.0; var best_x := 0.0
	for i in 41:
		var x := (i - 20) * 10.0; var top := -1e9; var at := 0.0
		for k in 50: var z := -15.0 - k * 5.0; var y: float = Sim.native.height(r.pos.x + x, r.pos.z + z); if y > top: top = y; at = z
		if absf(x - w._want.x) < 11.0: under = maxf(under, top)
		if w.seen(Vector2(x, at)) and top > best: best = top; best_x = x
	print("SIGN %s: next %.1f s, sign at x %.0f z %.0f (%s), water there %.1f m, highest in the picture %.1f m at x %.0f" % [name_, w._next, w._want.x, w._want.y, "in the picture" if w.seen(w._want) else "at the edge", under, best, best_x])
	ok("%s: the sign shows the wave that he sees" % name_, best < 1.2 or (w.seen(w._want) and under > best * 0.6))

## Up held in the tube until he falls (--player=deep), in the lesson (--chapter=1; --unsafe=1 = without the help of the story that keeps him from the fall, as in shots/action/livetube) and in Red tide (--chapter=2, here the test closes the tube on each ride, and falls by a hit do not count): is the depth arc there all the time, above all with the words "Too deep"? And what stands there after the fall?
func _deep() -> void:
	var n := int(Shot.arg("chapter", "2")); var hud: Control = ui.hud; var w: Control = hud.words; var act = hud.act; var t := 0.0; var inside := 0.0; var gone := 0.0; var said := 0.0; var gone_said := 0.0; var asked := false; var fell := false; var over := 0.0; var a := 0; var here := 0.0; ui.settings.chapter = n; ui.menus.chosen.emit(StringName("chapter_%d" % n))
	while t < float(Shot.arg("sec", "75")) and over < 1.2:
		await get_tree().process_frame; var dt := get_process_delta_time(); t += dt; var r = Sim.rider
		if Shot.arg("unsafe") != "": Sim.tube_safe = false
		if r.mode == &"wipeout" or r.line.is_empty() and r.mode == &"ride": asked = false
		if n == 2 and not asked and act.on and r.mode == &"ride" and not r.line.is_empty() and r.H > 6.0 and Sim.waves.left > 19.0 and r.line.time > 2.0: asked = Sim.waves.tube(12.0)
		if r.mode == &"tube" and not act.number(&"asleep") > 0.0:
			inside += dt; here += dt; var off: bool = here > 0.35 and hud.fight._tube_a < 0.9; gone += dt if off else 0.0
			if w.now.size() and String(w.now.text).begins_with("Too deep") and w._a > 0.3:
				said += dt; gone_said += dt if off else 0.0; if a == 0: a = 1; await wait(0.25); await pic("words")
			elif inside > 1.5 and a == 0 and n == 1: a = 1; await pic("lesson")
		else: here = 0.0
		if r.mode == &"wipeout" and inside > 0.0 and not fell and str(r.fall.get("reason", "")) != "hit": fell = true; print("FELL reason ", r.fall)
		if fell or (inside > 0.5 and n == 1 and Shot.arg("unsafe") == "" and r.mode == &"ride"):
			if fell and over < 0.6 and over + dt >= 0.6: await pic("fell"); print("FELL words: %s / %s" % [w._big.text, w._sub.text]); ok("the reason after the fall", w._big.text == "Wipeout" and w._sub.text.begins_with("Too deep in the tube"))
			over += dt
	print("DEEP in the tube %.1f s, arc gone %.2f s, words Too deep %.1f s, arc gone with them %.2f s, fell %s" % [inside, gone, said, gone_said, fell]); ok("he was in the tube", inside > 1.0); ok("the depth arc is always there", gone <= 0.01); if n == 2 or Shot.arg("unsafe") != "": ok("warned, then fell", said > 0.5 and fell)
	for l in w.log: print("  ", l)

## How long is the longest picture when the first card comes? Real time, no pictures saved. --chapter=1 or 2 (the end cue of the story), 3 (the end page). --nowarm=1 = as it was, --alone=1 = only the card, --alone=none = nothing at all, --loud=1 = the story may print (a print into a pipe can wait 16 ms, a player has no pipe)
func _stops() -> void:
	var n := int(Shot.arg("chapter", "1")); var how := Shot.arg("alone"); var st: Node = get_tree().get_first_node_in_group(&"story"); ui.settings.ranks = {}; ui.menus.chosen.emit(StringName("chapter_%d" % n)); await wait(7.0)
	Engine.print_to_stdout = Shot.arg("loud") != ""; var before := await _frames_of(1.5); var end: int = st._index("end")
	var d := {"chapter": n, "name": ["", "First light", "Red tide", "Blackout"][n], "seconds": 163.0, "hits": 2, "falls": 1, "tube": 7.2, "lights": -1, "rank": "A", "reason": "2 hits taken", "goal": "Beat the Hound without a hit", "combo": 29100.0}; var t0 := Time.get_ticks_usec()
	if how == "none": pass
	elif how == "1": ui.chapter_result(d)
	elif how == "finale": st.go(st._index("still"))      # the real end of the story: 4.5 s, then its own call
	elif n == 3:
		ui.chapter_result(d); ui.end_card([])
	else: st.go(end)
	var call := (Time.get_ticks_usec() - t0) / 1000.0; var a := await _frames_of(9.0 if how == "finale" else 3.0, t0); Engine.print_to_stdout = true; var most := 0.0; for q in a: most = maxf(most, q[0])
	print("STOPS chapter %d %s, call %.2f ms, before: %s" % [n, how, call, _top(before)]); print("STOPS after: ", _top(a)); ok("the card or the end page is there", ui.card._t > 0.0 or ui.menus.current == &"end" or how == "none"); ok("longest picture at the first card %.1f ms, under 16" % most, most < 16.0)
func _frames_of(sec: float, from := 0) -> Array:      ## [ms, seconds after the start, pipelines built in it]. from = the clock before the call, so that its own time counts too
	var o := []; var t0 := from if from > 0 else Time.get_ticks_usec(); var last := t0; var pipes := _pipes()
	while Time.get_ticks_usec() - t0 < sec * 1e6: await get_tree().process_frame; var now := Time.get_ticks_usec(); var p := _pipes(); o.append([(now - last) / 1000.0, (now - t0) / 1e6, p - pipes]); last = now; pipes = p
	return o
func _pipes() -> int:
	var s := 0; for i in 5: s += int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS + i))
	return s
func _top(a: Array) -> String:
	var b := a.duplicate(); b.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0]); var s := "%d pictures, middle %.1f ms, longest" % [b.size(), b[b.size() / 2][0]]; for q in b.slice(0, 4): s += "   %.1f ms at %.2f s%s" % [q[0], q[1], " (%d pipelines)" % q[2] if q[2] > 0 else ""]
	return s

## W alone is not enough in Heat and Free surf: the key of the wave comes, he takes two waves with it, and then it never comes again. In the other mode it counts for itself, and a new start remembers it
func _learn_to_take() -> void:
	ui.settings.taken = {}; ui.settings.signs = {}; await _mode_of_waves(&"heat", 3); ok("free surf still has its own lesson", not ui.settings.taken.has("free")); await _mode_of_waves(&"free_noon", 3)
	var again: Node = load(ui.settings.get_script().resource_path).new(); again.path = ui.settings.path; again.load_file(); ok("two waves are in the save", int(again.taken.get("heat", 0)) == 2 and int(again.taken.get("free", 0)) == 2); again.free()
func _mode_of_waves(mode: StringName, waves: int) -> void:
	var w: Control = ui.hud.words; var m := String(mode).split("_")[0]; ui.menus.chosen.emit(mode); await wait(0.3); await key(KEY_W, true); var seen := 0; var left_one := false; var rides := 0; var late := 0.0
	while rides < waves + 1 and late < 60.0:
		await get_tree().process_frame; late += get_process_delta_time(); var tip: bool = w._caps.visible and w._a > 0.6 and w.now.size() > 0 and (String(w.now.get("head", "")) + w.now.text).to_lower().contains("take the wave")
		if tip:
			seen += 1; late = 0.0; var k: String = ui.hud.take.key; print("TAKE %s: %s %s, wave %.0f m from him, taken %s" % [m, k, w.now.get("head", "") + " / " + w.now.text, ui.hud.take.dist, ui.settings.taken]); await wait(0.5); await pic("%s_%d" % [m, seen]); var sw: Control = ui.hud.swell; var him: Vector3 = ui.hud.fight.at(Sim.rider.pos); var sx: float = sw._place(sw._top).x; ok("%s: line %d is %s" % [m, seen, "large" if seen <= 2 else "small"], (w.now.get("head", "") != "") == (seen <= 2) or not tip); ok("%s: the sign stands on the side of the key %s (%.0f, he %.0f)" % [m, k, sx, him.x], (sx > him.x) == (k == "D"))
			if not left_one:      # the first time he does nothing: the line must come again
				left_one = true; await wait(3.5); ok("%s: with W alone he goes over it" % m, Sim.rider.line.is_empty() and int(ui.settings.taken.get(m, 0)) == 0); continue
			var c := KEY_D if k == "D" else KEY_A; await key(c, true); var held := 0.0
			while held < 5.0 and Sim.rider.line.is_empty(): await get_tree().process_frame; held += get_process_delta_time()
			await key(c, false); await wait(2.0); if Sim.rider.line.is_empty() and Sim.rider.mode == &"ride": print("TAKE lost: nose ", Sim.rider.basis.z)
			rides += 1; print("TAKE held for %.1f s" % held); ok("%s: %s took the wave" % [m, k], not Sim.rider.line.is_empty() or Sim.rider.mode != &"ride"); ok("%s: the line has gone" % m, not w._tip_from.has(&"wave")); ok("%s: counted %d" % [m, rides], int(ui.settings.taken.get(m, 0)) == rides)
			await key(KEY_W, false); await wait(3.0); await key(KEY_W, true); await key(KEY_D, true); var turn := 0.0      # then he turns to the sea again
			while turn < 6.0 and Sim.rider.basis.z.z > -0.6: await get_tree().process_frame; turn += get_process_delta_time()
			await key(KEY_D, false)
		elif rides >= 2 and late > 32.0: break
	ok("%s: after two waves never again (32 s, %d lines before)" % [m, seen], rides == 2 and seen == 3); await key(KEY_W, false); ui.menus.chosen.emit(&"menu"); await wait(0.8)

## Red tide (--cue=away): he presses nothing. In the calm no line; in the fight "Hold to go surfing" after 4 s, and it goes with the key
func _nothing() -> void:
	var w: Control = ui.hud.words; ui.settings.chapter = 2; ui.menus.chosen.emit(&"chapter_2"); await wait(6.5); ok("no line while the story is calm", not w._tip_from.has(&"go") and not ui.hud.act.fighting); await key(KEY_W, true); var t := 0.0
	while t < 60.0 and not ui.hud.act.fighting: await get_tree().process_frame; t += get_process_delta_time()
	await wait(2.0); ok("a fight, he holds W: no line", ui.hud.act.fighting and not w._tip_from.has(&"go")); await key(KEY_W, false); t = 0.0; var at := -1.0
	while t < 14.0 and at < 0.0:
		await get_tree().process_frame; t += get_process_delta_time(); if w.now.size() and w.now.text == "Hold to go surfing" and w._a > 0.9 and w._caps.keys == ["W"]: at = t
	print("IDLE line after %.1f s, fighting %s, mode %s" % [at, ui.hud.act.fighting, Sim.rider.mode]); ok("the line comes 4 to 6 s after the last key", at > 3.9 and at < 6.0); await pic("line"); await key(KEY_W, true); await wait(0.6); ok("it goes with the key", not w._tip_from.has(&"go") and not (w.now.size() and w.now.text == "Hold to go surfing")); await key(KEY_W, false)
