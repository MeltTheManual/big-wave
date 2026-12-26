extends Control
## Menus: title, settings, controls, pause, results. One list of items on each screen, one focus. A and D go to the item before or after, Space selects or changes a value, the mouse does both.
const S := preload("style.gd")
const K := preload("keys.gd")
const Caps := preload("caps.gd")
const Lettering := preload("lettering.gd")
const BOARD := preload("res://ui/art/board.png")
const RANKS := "SABC"
const CHAPTERS := [["First light", "Dawn. The glove wakes"], ["Red tide", "Sunset. The machines come"], ["Blackout", "Night. No shots, only you and the sea"]]
const TIMES := [["Noon", &"noon", "Clear and blue"], ["Dawn", &"dawn", "Pink and gold"], ["Sunset", &"sunset", "Warm sky, cool sea"], ["Night", &"night", "The moon and the lighthouse"]]

signal chosen(id: StringName)      ## chapter_1..3, free_noon .. free_night, heat, resume, restart, menu, quit, stay
signal light(mood: StringName)     ## free surf: the focus is on this time of the day, the sea behind the menu shows it
signal moved
signal selected
signal went_back

var cfg: Node                      ## settings.gd
var link: RefCounted
var calm := false                  ## reduced motion
var current := &""
var shown_at := 0
var pad := false: set = _set_pad
var view := Vector2(1920, 1080)
var edge := Vector2(88, 56)

var _screens := {}                 ## name: {root, items: Array, focus: int, big: bool}
var _from := &"title"
var _over := &"settings"           ## controls opens from settings and from the pause
var _board: TextureRect
var _bx := Vector2.ZERO
var _legend: Array[Control] = []
var _count := {}
var _total: Lettering
var _best: Label
var _facts: Array[Label] = []
var _pause_info: Label
var _pause_voice: Label
var where := ""                    ## in the story: "Chapter 2, Red tide"
var voice := ""                    ## the last words of Nalu
var _help: Label
var _drag := -1
var story := false                  ## the story is there (its module is loaded)
var open_chapter := 1              ## the newest chapter that he may play
var _end: Array[Label] = []

func build(settings: Node, sim_link: RefCounted) -> void:
	cfg = settings; link = sim_link; mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_board = TextureRect.new(); _board.texture = BOARD; _board.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _board.mouse_filter = MOUSE_FILTER_IGNORE; _board.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; _board.modulate.a = 0.0
	_list(&"title", "", [["Story", &"story"], ["Free surf", &"times"], ["Heat", &"heat"], ["Settings", &"settings"], ["Quit game", &"quit"]], 50)
	_list(&"times", "", TIMES.map(func(t: Array) -> Array: return [t[0], StringName("free_" + t[1])]) + [["Back", &"back"]], 46); _story(); _list(&"end", "", [["Stay on the water", &"stay"], ["Back to the title", &"menu"]], 42)
	for i in 8: _end.append(S.label(_screens.end.root, 27 if i % 2 == 0 else 32, &"text" if i % 2 == 0 else &"disp"))
	_list(&"pause", "Paused", [["Resume", &"resume"], ["Restart", &"restart"], ["Settings", &"settings"], ["Controls", &"controls"], ["Quit to menu", &"menu"]], 42)
	_pause_info = S.label(_screens.pause.root, 24, &"text", S.FOAM, false)
	_pause_voice = S.label(_screens.pause.root, 26, &"voice", Color("fff1d6"), false)
	_settings(); _controls(); _results()
	for m in K.MENU: var c := Caps.new(); c.halo_steps = 3; add_child(c); _legend.append(c); c.visible = false
	add_child(_board); _set_pad(pad)

func _screen(n: StringName, head: String) -> Dictionary:
	var r := Control.new(); r.mouse_filter = MOUSE_FILTER_IGNORE; r.visible = false; r.modulate.a = 0.0; add_child(r); r.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var s := {"root": r, "items": [], "focus": 0, "head": null}
	if head != "": s.head = S.label(r, 64, &"disp", S.FOAM, false); s.head.text = head
	_screens[n] = s; return s

func _item(s: Dictionary, text: String, id: StringName, px: int) -> Dictionary:
	var title := px == 50 or px == 46
	var l := S.label(s.root, px, &"disp", S.FOAM, title, 2); l.text = text; var it := {"id": id, "label": l, "px": px, "rect": Rect2(), "on": true, "x": 0.0, "slide": 0.0, "note": null, "opts": [], "key": &""}; s.items.append(it); return it

func _list(n: StringName, head: String, rows: Array, px: int) -> void:
	var s := _screen(n, head)
	for r in rows: _item(s, r[0], r[1], px)
	if n == &"title":
		for i in [0, 1, 2, 4]: s.items[i].note = S.label(s.root, 22, &"text", S.FOAM, true, 2)
	if n == &"times": for i in 4: s.items[i].note = S.label(s.root, 22, &"text", S.FOAM, true, 2); s.items[i].note.text = TIMES[i][2]

# ---- story: three pictures. A closed chapter is dark and says what opens it
func _story() -> void:
	var s := _screen(&"chapters", "Story")
	for i in 3:
		var p := TextureRect.new(); p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; p.mouse_filter = MOUSE_FILTER_IGNORE; p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; s.root.add_child(p)
		var f := "res://ui/art/chapter_%d.jpg" % (i + 1); if ResourceLoader.exists(f): p.texture = load(f)
		var it := _item(s, CHAPTERS[i][0], StringName("chapter_%d" % (i + 1)), 42); it.pic = p; it.under = S.label(s.root, 23, &"text", S.FOAM, false); it.frame = Frame.new(); s.root.add_child(it.frame); it.rank = Lettering.new(); s.root.add_child(it.rank)
	_item(s, "Back", &"back", 42)
class Frame extends Control:
	var k := 0.0: set = _k
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
	func _k(v: float) -> void: if v != k: k = v; queue_redraw()
	func _draw() -> void: if k > 0.01: draw_rect(Rect2(Vector2(-5, -5), size + Vector2(10, 10)), Color(S.FOAM, k), false, 4.0)

## The end of the story: up to three lines [name, value]
func end_lines(lines: Array) -> void:
	for i in 4: for j in 2: _end[i * 2 + j].text = str(lines[i][j]) if i < lines.size() else ""

# ---- settings: every row shows all its values, so nobody has to search for them
func _settings() -> void:
	var s := _screen(&"settings", "Settings"); var off := [[false, "Off"], [true, "On"]]
	var sizes: Array = []; for z in cfg.sizes(): sizes.append([z, "%d × %d" % [z.x, z.y]])
	var hz := roundi(DisplayServer.screen_get_refresh_rate()); var lim := [0, 60, 75, 90, 120, 144, 165, 240]; if hz > 30 and not lim.has(hz) and absi(hz - 75) > 1 and absi(hz - 60) > 1: lim.append(hz); lim.sort()
	for r in [
		[&"quality", "Picture quality", [[0, "Low"], [1, "Medium"], [2, "High"], [3, "Ultra"]], "Detail of the water, the land, the spray and the shadows"],
		[&"scale", "Render resolution", [[0.0, "Auto"], [1.0, "100 %"], [0.85, "85 %"], [0.75, "75 %"], [0.6, "60 %"]], "Below 100 % the scene is drawn smaller and made sharp again with FSR. That is faster"],
		[&"window", "Screen mode", [[0, "Window"], [1, "Borderless"], [2, "Exclusive"]], "Borderless full screen changes to other programs quickly. Exclusive can react a little faster"],
		[&"size", "Window size", sizes, "For the screen mode Window"],
		[&"vsync", "V-Sync", off, "On shows only complete pictures. Off can be faster, but the picture can tear"],
		[&"limit", "Frame limit", lim.map(func(v: int) -> Array: return [v, "Off" if v == 0 else str(v)]), "The most pictures per second. A limit keeps the graphics card cool and quiet"],
		[&"fps", "Show frame rate", off, "Pictures per second in the corner"],
		[&"volume", "Main volume", [], ""], [&"effects", "Effects volume", [], "Water, wind, board and birds"], [&"music", "Music volume", [], ""], [&"mute", "Mute sound", off, ""],
		[&"easy", "Easy fights", off, "Slower shots, more time to turn, and a hit costs half as much"],
		[&"shake", "Camera shake", [[0.0, "Off"], [0.5, "Half"], [1.0, "Full"]], "On hard landings and in falls"], [&"lens", "Water on the lens", off, "Drops on the picture after spray"], [&"calm", "Reduced motion", off, "Fewer moving parts in the menus and in the score"]]:
		var it := _item(s, r[1], &"value", 27); it.key = r[0]; it.help = r[3]; it.label.label_settings.font = S.font(&"text")
		if (r[2] as Array).is_empty():
			var bar := Bar.new(); s.root.add_child(bar); it.bar = bar; it.num = S.label(s.root, 28, &"num", S.FOAM, false)
		for o in r[2]: var l := S.label(s.root, 28, &"disp", S.FOAM, false); l.text = o[1]; it.opts.append({"value": o[0], "label": l, "line": _line(s.root)})
	_item(s, "Controls", &"controls", 38); _item(s, "Back", &"back", 38); _help = S.label(s.root, 21, &"text", S.FOAM, false); _help.modulate.a = 0.9

func _line(p: Node) -> ColorRect: var c := ColorRect.new(); c.color = S.FOAM; c.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(c); return c

class Bar extends Control:
	var v := 0.5: set = _v
	var hot := false: set = _h
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE; size = Vector2(320, 40)
	func _v(x: float) -> void: v = x; queue_redraw()
	func _h(x: bool) -> void: hot = x; queue_redraw()
	func _draw() -> void:
		var y := size.y * 0.5; var c := S.LIP if hot else S.FOAM; var x := size.x * v
		draw_line(Vector2(-1, y), Vector2(size.x + 1, y), Color(S.TROUGH, 0.5), 8.0); draw_line(Vector2(0, y), Vector2(size.x, y), Color(S.FOAM, 0.34), 4.0); draw_line(Vector2(0, y), Vector2(x, y), c, 4.0)
		draw_circle(Vector2(x, y), 13.0 if hot else 10.5, Color(S.TROUGH, 0.5), true, -1.0, true); draw_circle(Vector2(x, y), 11.0 if hot else 8.5, c, true, -1.0, true)

func _controls() -> void:
	var s := _screen(&"controls", "Controls"); s.rows = []
	for r in K.CONTROLS:
		var l := S.label(s.root, 26, &"text", S.FOAM, false); l.text = r[0]; var c := Caps.new(); c.halo_steps = 0; s.root.add_child(c); s.rows.append([l, c, r])
	_item(s, "Back", &"back", 42)

# ---- results: the score is the wave. Its height shows how near it is to the record.
func _results() -> void:
	var s := _screen(&"over", "Heat over"); s.head.label_settings.font_size = 44
	_total = Lettering.new(); s.root.add_child(_total); _best = S.label(s.root, 34, &"disp", S.FOAM, false)
	for i in 9: _facts.append(S.label(s.root, 26 if i % 3 != 1 else 34, &"disp" if i % 3 == 1 else &"text", S.FOAM, false))
	_item(s, "Surf again", &"restart", 42); _item(s, "Quit to menu", &"menu", 42)

func results(r: Dictionary, prev: float) -> void:
	var total := float(S.pick(r, ["total"], 0)); var is_new: bool = bool(S.pick(r, ["new_record", "newRecord", "is_best"], total > prev)) and total > 0.0; prev = float(S.pick(r, ["prev"], prev))
	var record := maxf(prev, float(S.pick(r, ["record"], 0))); _best.text = "New best score" if is_new else ("Best score %s" % S.number(record) if record > 0.0 else "Land a trick or ride a tube to score")
	_best.label_settings.font = S.font(&"disp" if is_new else &"text"); _best.label_settings.font_color = S.SUN if is_new else S.FOAM; _best.label_settings.font_size = 40 if is_new else 26
	var b: Variant = S.pick(r, ["best"]); var name := ""; var pts := 0.0
	if b is Dictionary: name = str(S.pick(b, ["name", "trick"], "")); pts = float(S.pick(b, ["points"], 0))
	else: name = str(S.pick(r, ["best_name"], "")); pts = float(S.pick(r, ["best_points"], 0))
	var tube := float(S.pick(r, ["tube_best", "tubeBest"], 0)); var falls := int(S.pick(r, ["wipeouts"], 0)); var combo := float(S.pick(r, ["combo_best", "comboBest", "best_combo"], 0))
	var rows := [["Best move", name if name != "" else "None yet", "%s points" % S.number(pts) if pts > 0.0 and name != "" else ""], ["Longest tube", "%.1f" % tube if tube > 0.05 else "None yet", "seconds" if tube > 0.05 else ""], ["Best combo", S.number(combo), "points"] if combo > 0.0 else ["Falls", str(falls), ""]]
	for i in 3: for j in 3: _facts[i * 3 + j].text = rows[i][j]
	_count = {"to": total, "t": 0.0, "amp": 1.0 if is_new or record <= 0.0 else (clampf(0.25 + 0.7 * total / record, 0.25, 0.95) if total > 0.0 else 0.0), "last": -1}
	_total.text = S.number(total); _place_results(); _step_count(0.0)

func _step_count(dt: float) -> void:
	if _count.is_empty(): return
	_count.t += dt; var k := 1.0 if calm else clampf((_count.t - 0.15) / 1.1, 0.0, 1.0); var e := 1.0 - pow(1.0 - k, 3.0); var v := roundi(_count.to * e)
	if v != _count.last: _count.last = v; _total.text = S.number(v)
	_total.amp = _count.amp * e; _total.crest = lerpf(0.1, 0.74, e)
	if k >= 1.0: _count = {}

# ---- show and move
func show_screen(n: StringName) -> void:
	if n == current: return
	var old := current; var is_back := old == &"settings" or old == &"controls" or old == &"times" or old == &"chapters"
	if n == &"controls": _over = old
	elif old != &"controls" and (n == &"settings" or n == &"times" or n == &"chapters"): _from = old
	current = n; shown_at = Time.get_ticks_msec(); _drag = -1
	if n == &"": return
	var s: Dictionary = _screens[n]
	if not (is_back and (n == &"title" or n == &"pause" or (n == &"settings" and old == &"controls"))): s.focus = 0
	if n == &"title":
		var b := maxf(link.record(&"heat"), float(cfg.records.get("heat", 0))); s.items[2].note.text = "2 minutes for points. Best score %s" % S.number(b) if b > 0.0 else "2 minutes for points"; s.items[1].note.text = "Only you and the sea"; s.items[4].note.text = "Back to Windows"; s.items[0].on = story; s.items[0].note.text = "Chapter %d, %s" % [open_chapter, CHAPTERS[open_chapter - 1][0]]
		if not story and s.focus == 0: s.focus = 1
	if n == &"chapters": s.focus = open_chapter - 1; for i in 3: var it: Dictionary = s.items[i]; it.on = i < open_chapter; it.under.text = (CHAPTERS[i][1] if not cfg.goals.has(i + 1) else "Next time: " + str(cfg.goals[i + 1]).left(1).to_lower() + str(cfg.goals[i + 1]).substr(1)) if it.on else "Opens after %s" % CHAPTERS[i - 1][0]; var rank: String = str(cfg.ranks.get(i + 1, "")); it.rank.text = rank; it.rank.visible = rank != ""; it.rank.amp = {"S": 1.0, "A": 0.72, "B": 0.42, "C": 0.1}.get(rank, 0.0)
	if n == &"times": s.focus = 0; for i in 4: if TIMES[i][1] == cfg.values.time: s.focus = i
	if n == &"times": light.emit(TIMES[s.focus][1])      # the sea shows the last choice at once
	if n == &"pause" and where != "": _pause_info.text = where; _pause_voice.text = "Nalu: \"%s\"" % voice if voice != "" else ""
	elif n == &"pause": var t: float = link.time_left(); _pause_voice.text = ""; _pause_info.text = ("%s left.  " % S.clock(t) if t >= 0.0 else "Free surf.  ") + "Score %s" % S.number(float(Sim.score.get("total", 0)))
	refresh(); layout(view, edge); _slide(1.0 if is_back or old == &"" else 0.0); _bx = Vector2.INF

func items() -> Array: return _screens[current].items if current != &"" else []
func focused() -> Dictionary: return items()[_screens[current].focus]
func screen_items(n: StringName) -> Array: return _screens[n].items

func focus(i: int, quiet := false) -> void:
	var s: Dictionary = _screens[current]; if i == s.focus or not s.items[i].on: return
	s.focus = i; if not quiet: moved.emit()
	if current == &"times" and i < 4: light.emit(TIMES[i][1])
	refresh()

## W and S (and the arrows): one line up or down, they stop at the ends. In the chapters, where the pictures stand side by side, S goes to "Back" and W returns
func line(d: int) -> void:
	if current == &"": return
	var s: Dictionary = _screens[current]
	if current == &"chapters":
		if d > 0: _card = s.focus if s.focus < 3 else _card; focus(3)
		elif s.focus == 3: focus(_card)
		return
	var i: int = s.focus + d
	while i >= 0 and i < s.items.size() and not s.items[i].on: i += d
	if i >= 0 and i < s.items.size(): focus(i)
var _card := 0
## The first line that can be chosen: on the title W starts here
func on_top() -> bool:
	var s: Dictionary = _screens[current]
	for i in s.items.size(): if s.items[i].on: return i == s.focus
	return false
func step(d: int) -> void:
	if current == &"": return
	var s: Dictionary = _screens[current]; var n: int = s.items.size(); var i: int = s.focus
	for _k in n:
		i = posmod(i + d, n)
		if s.items[i].on: break
	focus(i)

func ok() -> void:
	if current == &"": return
	var it := focused()
	if it.id == &"value": change(1, true); return
	if current == &"over" and Time.get_ticks_msec() - shown_at < 1200: return     # he may still press Space for a trick
	selected.emit()
	match it.id:
		&"settings", &"controls", &"times": show_screen(it.id)
		&"story":
			if open_chapter > 1: show_screen(&"chapters")
			else: chosen.emit(&"chapter_1")
		&"back": back()
		_: chosen.emit(it.id)

func back() -> void:
	if current == &"controls": went_back.emit(); show_screen(_over)
	elif current == &"settings" or current == &"times" or current == &"chapters": went_back.emit(); show_screen(_from)
	elif current == &"pause": chosen.emit(&"resume")
	elif current == &"title": focus(items().size() - 1)

## Space goes to the next value and starts again after the last; the arrows stop at the ends
func change(d: int, wrap := false) -> void:
	var it := focused(); if it.id != &"value" or not it.on: return
	if it.opts.is_empty():
		var v := float(cfg.values[it.key]); v = (0.0 if v > 0.99 else snappedf(floorf(v * 5.0 + 0.001) / 5.0 + 0.2, 0.01)) if wrap else clampf(snappedf(v + d * 0.05, 0.01), 0.0, 1.0); cfg.put(it.key, v)
	else:
		var i := _index(it) + d; i = posmod(i, it.opts.size()) if wrap else clampi(i, 0, it.opts.size() - 1); cfg.put(it.key, it.opts[i].value)
	moved.emit(); refresh()

func _index(it: Dictionary) -> int:
	var v: Variant = cfg.values[it.key]
	for i in it.opts.size():
		var o: Variant = it.opts[i].value
		if (o is float and absf(o - float(v)) < 0.02) or (not o is float and o == v): return i
	return 0

func refresh() -> void:
	if current == &"": return
	var s: Dictionary = _screens[current]
	for i in s.items.size():
		var it: Dictionary = s.items[i]; var hot: bool = i == s.focus
		if it.id != &"value": continue
		it.on = it.key != &"size" or int(cfg.values.window) == 0; it.label.modulate.a = (1.0 if hot else 0.86) if it.on else 0.36
		if it.opts.is_empty(): var v := float(cfg.values[it.key]); it.bar.v = v; it.bar.hot = hot; it.num.text = "Off" if v < 0.005 else str(roundi(v * 100.0)); it.bar.modulate.a = 0.45 if cfg.values.mute else 1.0; it.num.modulate.a = it.bar.modulate.a
		else:
			var at := _index(it)
			for j in it.opts.size(): var o: Dictionary = it.opts[j]; o.label.modulate = Color(S.LIP if hot and j == at else Color.WHITE, (1.0 if j == at else 0.68) if it.on else 0.3); o.line.visible = j == at and it.on; o.line.color = S.LIP if hot else S.FOAM
	if current == &"settings": _help.text = focused().get("help", "")
	calm = cfg.values.calm; var row: Array = K.CHANGE if focused().id == &"value" else (K.MENU[0] if (current == &"title" or current == &"end") and on_top() else [])      # the first sign says what W or A / D do here
	_legend[0].visible = row.size() > 0; if row.size(): _legend[0].show_keys(row[1 if pad else 0], row[2], 21, &"text")
	var move: Array = ["D-pad"] if pad else (["A", "D"] if current == &"chapters" else (["S"] if row == K.MENU[0] else ["W", "S"])); _legend[1].show_keys(move, "Move", 21, &"text")
	_legend[2].show_keys(K.MENU[2][1 if pad else 0], "Select", 21, &"text"); _place_legend()

func _set_pad(v: bool) -> void:
	pad = v; if _legend.is_empty(): return
	for i in 3: _legend[i].keys_are_pad = v; _legend[i].show_keys(K.MENU[i][1 if v else 0], K.MENU[i][2], 21, &"text")
	for r in _screens.controls.rows: r[1].keys_are_pad = v; r[1].show_keys(r[2][2 if v else 1], "", 23)
	refresh(); _place_legend()

# ---- mouse
func hover(p: Vector2) -> bool:
	if current == &"": return false
	if _drag >= 0: _slide_to(items()[_drag], p.x); return true
	for i in items().size():
		if items()[i].on and items()[i].rect.has_point(p): focus(i); return true
	return false

func press(p: Vector2) -> void:
	if not hover(p): return
	var it := focused()
	if it.id != &"value": ok(); return
	if it.opts.is_empty(): _drag = _screens[current].focus; _slide_to(it, p.x); return
	for o in it.opts: if Rect2(o.label.position, o.label.size).grow_individual(15, 0, 15, 0).has_point(p): cfg.put(it.key, o.value); moved.emit(); refresh(); return

func release() -> void: _drag = -1
func _slide_to(it: Dictionary, x: float) -> void: cfg.put(it.key, clampf(snappedf((x - it.bar.position.x) / it.bar.size.x, 0.05), 0.0, 1.0)); refresh()

# ---- layout: from the size of the picture, in units of 1/1080 of the height
func _put(l: Label, x: float, y: float, h: float) -> void: l.position = Vector2(x, y); l.size = Vector2(S.width(l) + 4.0, h)

func layout(v: Vector2, e: Vector2) -> void:
	view = v; edge = e; if current == &"": return
	var s: Dictionary = _screens[current]; var rows: Array = s.items; var low := v.y - e.y
	if s.head: _put(s.head, e.x - 2.0, e.y - 6.0, 76.0)
	match current:
		&"chapters":
			var gap := 34.0; var w := minf(560.0, (v.x - 2.0 * e.x - 2.0 * gap) / 3.0); var h := w * 0.5625; var y := maxf(e.y + 110.0, v.y * 0.46 - h * 0.5 - 40.0)
			for i in 3: var it: Dictionary = rows[i]; var x := e.x + i * (w + gap); it.bx = x; it.pic.position = Vector2(x, y); it.pic.size = Vector2(w, h); it.frame.position = it.pic.position; it.frame.size = it.pic.size; _put(it.label, x, y + h + 14.0, 58.0); _put(it.under, x, y + h + 68.0, 34.0); it.rect = Rect2(x, y, w, h + 104.0); it.mid = y + h + 43.0; it.rank.crest = 0.62 * it.rank.word / 2300.0; it.rank.place(Vector2(x + w - (it.rank.word + 60.0) * 0.1 - 16.0, y + h - 18.0), 0.1)
			_put(rows[3].label, e.x, low - 56.0, 68.0); rows[3].rect = Rect2(e.x - 20.0, low - 56.0, 320.0, 68.0)
		&"title", &"pause", &"over", &"controls", &"times", &"end":
			var h := 80.0 if current == &"title" else 68.0; if current == &"end": for i in 4: _put(_end[i * 2], e.x, e.y + 350.0 + 48.0 * i, 44.0); _put(_end[i * 2 + 1], e.x + 250.0, e.y + 348.0 + 48.0 * i, 48.0)
			var y := low - h * rows.size() + 12.0
			for it in rows: _put(it.label, e.x, y, h); it.rect = Rect2(e.x - 20.0, y, 520.0, h); y += h
			if current == &"pause": _put(_pause_info, e.x, e.y + 78.0, 40.0); _put(_pause_voice, e.x, e.y + 124.0, 44.0)
			if current == &"over": _place_results()
			if current == &"controls":
				var y0 := e.y + 118.0; var rh := minf(62.0, (low - h - 40.0 - y0) / s.rows.size())
				for r in s.rows: _put(r[0], e.x, y0, rh); r[1].position = Vector2(e.x + 560.0, y0 + (rh - 23.0 * 1.72) * 0.5); y0 += rh
		&"settings":
			var y := e.y + 96.0; var h := minf(52.0, (low - 56.0 - 46.0 - 40.0 - y) / (rows.size() - 2))
			for it in rows:
				if it.id == &"controls": it.bx = e.x; _put(it.label, e.x, low - 50.0, 62.0); it.rect = Rect2(e.x - 20.0, low - 50.0, 290.0, 62.0); continue
				if it.id == &"back": it.bx = e.x + 350.0; _put(it.label, it.bx, low - 50.0, 62.0); it.rect = Rect2(it.bx - 20.0, low - 50.0, 290.0, 62.0); continue
				if it.key == &"volume" or it.key == &"easy": y += 16.0
				_put(it.label, e.x, y, h); it.rect = Rect2(e.x - 20.0, y, 1040.0, h); var x := e.x + 350.0
				if it.opts.is_empty(): it.bar.position = Vector2(x, y + (h - 40.0) * 0.5); _put(it.num, x + 352.0, y, h); it.num.size.x = 80.0
				for o in it.opts: _put(o.label, x, y, h); var w := S.width(o.label); o.line.position = Vector2(x, y + h * 0.5 + 17.0); o.line.size = Vector2(w, 3.0); x += w + 27.0
				y += h
			_put(_help, e.x, y + 8.0, 34.0)
	_place_legend()

func _place_results() -> void:
	var u := 0.232; var y := edge.y + 60.0 + 1240.0 * u; _total.place(Vector2(edge.x, y), u); _put(_best, edge.x, y + 22.0, 52.0); y += 104.0; var x2 := edge.x + 210.0
	for i in 3: _put(_facts[i * 3], edge.x, y, 50.0); _put(_facts[i * 3 + 1], x2, y - 2.0, 50.0); _put(_facts[i * 3 + 2], x2 + S.width(_facts[i * 3 + 1]) + 14.0, y, 50.0); y += 50.0

func _place_legend() -> void:
	var x := view.x - edge.x
	for i in [2, 1, 0]: var c: Caps = _legend[i]; x -= c.size.x; c.position = Vector2(x, view.y - edge.y - 34.0); x -= 34.0

# ---- frame: fades, the board that slides to the focus
func _process(dt: float) -> void:
	for n: StringName in _screens:
		var r: Control = _screens[n].root; var to := 1.0 if n == current else 0.0; if r.modulate.a == to: r.visible = to > 0.0; continue
		r.visible = true; r.modulate.a = move_toward(r.modulate.a, to, dt / (0.26 if to > 0.0 else 0.13))
	for i in 3: _legend[i].visible = current != &"" and (i > 0 or _legend[0].text == K.CHANGE[2] and focused().id == &"value" or _legend[0].text == K.MENU[0][2] and (current == &"title" or current == &"end") and on_top())
	if current == &"over": _step_count(dt)
	if current == &"": _board.modulate.a = move_toward(_board.modulate.a, 0.0, dt / 0.13); return
	_slide(1.0 if calm else 1.0 - exp(-dt * 20.0)); _board.modulate.a = move_toward(_board.modulate.a, 1.0, dt / 0.2)

func _slide(k: float) -> void:
	var s: Dictionary = _screens[current]
	for i in s.items.size():
		var it: Dictionary = s.items[i]; var hot: bool = i == s.focus; var small: bool = it.id == &"value"; var far := 82.0 if small else (112.0 if it.px > 45 else 100.0)
		it.slide = lerpf(it.slide, 1.0 if hot else 0.0, k); it.label.position.x = float(it.get("bx", edge.x)) + it.slide * far; if it.has("pic"): it.frame.k = it.slide * 0.95; it.pic.modulate = Color(0.16, 0.24, 0.30) if not it.on else Color.WHITE * lerpf(0.72, 1.0, it.slide); it.pic.modulate.a = 1.0
		if not small: it.label.modulate.a = lerpf(0.84, 1.0, it.slide) if it.on else 0.42
		if it.note: it.note.modulate.a = it.slide * 0.95; it.note.size = Vector2(S.width(it.note), 34.0); it.note.position = Vector2(it.label.position.x + S.width(it.label) + 22.0, it.rect.position.y + it.rect.size.y * 0.5 - 12.0)
		if hot:
			var w := far - 20.0; var to := Vector2(float(it.get("bx", edge.x)), float(it.get("mid", it.rect.position.y + it.rect.size.y * 0.5)) - w * 0.099 + 2.0)
			_bx = to if not _bx.is_finite() else _bx.lerp(to, k); _board.size = Vector2(w, w * 0.198); _board.position = _bx
