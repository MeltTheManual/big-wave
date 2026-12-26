extends Control
## WORDS - all words of the game while he plays go through this one queue, so two texts never stand on the screen together. The place is high in the middle, where the sky is.
## If the surfer himself comes up there (a high jump), the next words stand low instead. Words never cover him.
const S := preload("style.gd")
const Caps := preload("caps.gd")
const Lettering := preload("lettering.gd")
const DANGER := Color("ff9a5c")
## kind: rank (higher goes first), how long the words may wait for their turn, how long they stay at least before the next may push them away
const KINDS := {&"danger": [7, 0.5, 0.5], &"chapter": [6, 30.0, 2.0], &"rank": [5, 9.0, 1.6], &"nalu": [4, 40.0, 1.5], &"news": [3, 4.0, 0.8], &"good": [2, 1.1, 0.45], &"plain": [1, 0.7, 0.35], &"status": [0, 0.0, 0.0]}

var calm := false
var only_voice := false                ## a scene like in the cinema: nothing but the words of Nalu
var below := false                     ## he still sits and does not know the key: the lesson stands below her words, so he sees it in the first seconds
var tip_wait := 0.15                   ## so long it must be silent before a lesson comes. Longer in the quiet scenes of the story: Nalu speaks first
var now := {}                          ## the words on the screen: kind, text, sub, left, age, keys
var queue: Array = []
var _tip := {}                         ## the one lesson of this moment, it waits until nothing else is said
var _told := {}                        ## how often a long lesson was on the screen. Two times are enough, each at most LESSON seconds. Short commands ("Now turn") always come
const LONG := 20                       ## letters: over this a text is a lesson, not a command
const LESSON := 4.5
var _tip_from := {}                    ## who gave it: text, keys. The action goes before the surf school
var _tower: Texture2D; var _beam: Texture2D
var _big: Label
var _sub: Label
var _voice: Label
var _caps: Caps
var _letters: Lettering
var _spot: ColorRect
var _view := Vector2(1920, 1080)
var _low := false                      ## the words stand low now
var _a := 0.0
var _t := 0.0
var _block := Rect2()                  ## where the surfer is in the picture
var _quiet := 0.0
var _wide := 400.0
var log: PackedStringArray = []        ## for the tests: "12.30 good Washed away"

func build() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if ResourceLoader.exists("res://ui/art/beam.png"): _tower = load("res://ui/art/lighthouse.png"); _beam = load("res://ui/art/beam.png")
	mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_spot = ColorRect.new(); _spot.mouse_filter = MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = preload("shade_spot.gdshader"); _spot.material = m; add_child(_spot)
	_letters = Lettering.new(); add_child(_letters); _big = _label(46, &"disp"); _sub = _label(26, &"text"); _voice = _label(31, &"voice"); _voice.label_settings.line_spacing = 2.0; _caps = Caps.new(); add_child(_caps); _hide()

func _label(px: int, kind: StringName) -> Label: var l := S.label(self, px, kind); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return l
func _hide() -> void: for c: CanvasItem in [_big, _sub, _voice, _caps, _letters, _spot]: c.visible = false

func layout(v: Vector2) -> void: _view = v; if now.size(): _place()
## Only before a new ride is chosen in a menu. A story may speak before the ride runs, so the start of the ride itself does not clear it
func reset() -> void: now = {}; queue.clear(); _tip = {}; _tip_from = {}; _a = 0.0; _quiet = 0.0; _hide()

# ---- the calls
func say(text: String, kind := &"plain", seconds := 1.4, sub := "") -> void:
	seconds = minf(seconds, {&"good": 1.0 if sub == "" else 1.25, &"plain": 0.8, &"news": 1.6}.get(kind, 9.0)) if seconds < 5.0 else seconds       # no longer than one needs to read it: the sea must be free most of the time
	if text == "" or (text[0] == "+" and text.ends_with("TIDE")): return      # his gain is seen in the arc
	if sub == "": var cut := maxi(text.find(":  "), text.find("   ")); if cut > 0: sub = text.substr(cut).lstrip(": "); text = text.substr(0, cut)      # "Turn now   A or D": big words, then the small rest
	if not KINDS.has(kind): kind = &"plain"
	if now.size() and now.text == text and now.kind != &"tip":      # the same words again (the trick is landed now): they stay and get their points
		now.left = maxf(now.left, seconds); if sub != "" and now.sub != sub: now.sub = sub; _fill()
		if KINDS[kind][0] > KINDS.get(now.kind, [0])[0]: now.kind = kind; _fill()
		return
	for q in queue: if q.text == text: q.sub = sub if sub != "" else q.sub; return
	var k := sign_keys(sub, _caps.keys_are_pad); _add({"kind": kind, "text": text, "sub": k[1], "keys": k[0], "left": seconds})
## A sign that says what to do now: "A = up", "Space = jump", "F = shoot" under the big words become key caps. On a gamepad its buttons, and the side of the stick
static func sign_keys(sub: String, on_pad: bool) -> Array:      ## [keys, text]
	var i := sub.find(" = "); var key := sub.substr(0, i) if i > 0 else ""; if not PADS.has(key): return [[], sub]
	var what := sub.substr(i + 3); if on_pad: return [[PADS[key]], stick_side(key, what)]
	return [["Left mouse", "/", "F"] if key == "F" else [key], what.left(1).to_upper() + what.substr(1)]
static func stick_side(key: String, what: String) -> String: return ({"A": "Left: ", "D": "Right: "}.get(key, "") + what.left(1).to_lower() + what.substr(1)) if key in ["A", "D"] else what.left(1).to_upper() + what.substr(1)
## The action writes keys as words: "Dash now:  Shift", "A = deeper". They become key caps, or on a gamepad its buttons
const NAMES := {"A or D": ["A", "/", "D"], "Shift": ["Shift"], "left mouse or F": ["Left mouse", "/", "F"], "jump": ["Space"], "shoot": ["Left mouse", "/", "F"]}
const PADS := {"W": "RT", "S": "LT", "A": "Stick", "D": "Stick", "Space": "A", "Shift": "B", "Right mouse": "B", "Left mouse": "X", "F": "X"}
static func split_keys(text: String) -> Array:      ## [text, keys]
	if text == "Jump": return [text, ["Space"]]
	if text == "A wave! Turn A or D on its face": return ["A wave! Turn on its face", ["A", "/", "D"]]
	var i := text.find(":  "); var key := text.substr(i + 3) if i > 0 else ""
	if NAMES.has(key): return [text.substr(0, i) + (": " + key if key in ["jump", "shoot"] else ""), NAMES[key]]
	if text.length() > 4 and text[0] in "AD" and text.substr(1, 3) == " = ": return [text.substr(4, 1).to_upper() + text.substr(5), [text[0]]]
	if i > 0 and text.length() > i + 6 and text[i + 3] in "AD" and text.substr(i + 4, 3) == " = ": return [text.substr(0, i) + ": " + text.substr(i + 7), [text[i + 3]]]
	return [text, []]
static func pad_keys(keys: Array) -> Array:
	var o := []; var last := ""
	for k: String in keys:
		var p: String = PADS.get(k, k); if p == "/" or p == last: continue
		if o.size() and last != "+" and p != "+" and p != last: o.append("/")
		o.append(p); last = p
	return o
var last_voice := ""                   ## the last words of Nalu, for the pause
func say_nalu(text: String, seconds: float) -> void:
	last_voice = text
	_add({"kind": &"nalu", "text": _two_lines(text), "sub": "", "left": maxf(seconds, 1.6 + text.length() * 0.045)})     # never shorter than one can read
func card(kind: StringName, text: String, sub: String, seconds: float) -> void: _add({"kind": kind, "text": text, "sub": sub, "left": seconds, "amp": {"S": 1.0, "A": 0.72, "B": 0.42, "C": 0.1}.get(text, 1.0) if kind == &"rank" else 1.0})
## The one lesson of this moment. who: the action goes before the school of the surf game
## head: a large sign as in Blackout, the big words above and the key with `text` below. Only danger may push it away
func tip(text: String, keys: Array, who := &"action", good := false, head := "") -> void:
	if text == "": _tip_from.erase(who)
	else:
		if keys.is_empty(): var q := split_keys(text); text = q[0]; keys = q[1]
		text = text.left(1).to_upper() + text.substr(1); if _caps.keys_are_pad and who == &"action":
			if keys.size() == 1: text = stick_side(keys[0], text)
			keys = pad_keys(keys)
		_tip_from[who] = {"kind": &"tip", "text": text, "keys": keys, "good": good, "sub": "", "head": head}
	_tip = _tip_from.get(&"go", _tip_from.get(&"wave", _tip_from.get(&"action", _tip_from.get(&"school", {}))))      # who presses nothing gets the first key again; a wave does not wait: its key goes first
	if _tip.size() and _told.get(_tip.text, 0) >= 2 and not String(_tip.text).contains("into the tube") and not _tip_from.has(&"wave"): _tip = {}
## 0 = nothing. A small line that stands only when nobody has anything to say
## These kinds go away at once
func drop(kinds: Array) -> void:
	queue = queue.filter(func(q: Dictionary) -> bool: return not kinds.has(q.kind))
	if now.size() and kinds.has(now.kind): now.left = 0.0
func knows(text: String) -> bool: return (now.size() > 0 and now.text == text) or queue.any(func(q: Dictionary) -> bool: return q.text == text)
func showing(kind: StringName) -> bool: return now.size() > 0 and now.kind == kind

func _add(w: Dictionary) -> void:
	if only_voice and w.kind != &"nalu": return
	w.wait = 0.0; w.age = 0.0; w.rank = KINDS[w.kind][0]; var i := 0
	while i < queue.size() and queue[i].rank >= w.rank: i += 1
	queue.insert(i, w); if queue.size() > 6: queue.pop_back()

## 60 letters stay one line, more become two of nearly the same length
func _two_lines(t: String) -> String:
	if t.contains("\n") or t.length() <= 56: return t
	var best := -1; for i in t.length(): if t[i] == " " and (best < 0 or absi(i * 2 - t.length()) < absi(best * 2 - t.length())): best = i
	return t if best < 0 else t.substr(0, best) + "\n" + t.substr(best + 1)

# ---- frame. him = the surfer in the picture (logical units)
func update(dt: float, him: Rect2) -> void:
	_t += dt; _block = him
	if only_voice:
		queue = queue.filter(func(q: Dictionary) -> bool: return q.kind == &"nalu"); _tip = {}
		if now.size() and now.kind != &"nalu": now.left = 0.0
	if now.size() and now.kind == &"nalu":
		var want := below and _tip.size() > 0
		if want and not _caps.visible: _caps.good = false; _caps.show_keys(_tip.keys, _tip.text, 27)
		_caps.visible = want
	if now.size() and now.kind == &"nalu" and _caps.visible: _caps.position = Vector2((_view.x - _caps.size.x) * 0.5, _voice.position.y + _voice.size.y + 26.0)
	for i in range(queue.size() - 1, -1, -1):
		queue[i].wait += dt; if queue[i].wait > KINDS[queue[i].kind][1]: queue.remove_at(i)
	var fade_in := 0.0 if calm else 0.09; var over := false
	if now.size():
		now.age += dt; now.left -= dt; var next: Dictionary = queue[0] if queue.size() else {}
		if now.kind == &"tip":
			over = (next.size() > 0 and (now.get("head", "") == "" or next.kind == &"danger")) or _tip.is_empty() or _tip.text != now.text or _tip.get("head", "") != now.get("head", "")
			if not over: _caps.good = _tip.good
			if now.age > LESSON and now.text.length() > LONG and not now.good: _tip = {}; over = true      # read by now
		else:
			over = now.left <= 0.0
			if next.size() and not over:
				var least: float = KINDS[now.kind][2]; if next.kind == &"danger" and now.kind != &"danger": over = true
				elif now.age >= least and next.rank >= now.rank and now.kind != &"nalu" and now.kind != &"chapter": over = true
				if over and now.kind == &"nalu" and now.left > 1.2: var back := now.duplicate(); back.wait = 0.0; back.left += 0.6; _a = 0.0; now = {}; _add(back); return      # she says it again after the danger
	if now.size() and (_covers() and now.age > 0.15 and now.kind != &"chapter"): _low = not _low; _place()     # he came to the words: the words go away from him
	_a = move_toward(_a, 0.0 if over or now.is_empty() else 1.0, dt / (0.12 if over else maxf(fade_in, 0.001)))
	if (over or now.is_empty()) and _a <= 0.0:
		now = {}; _quiet += dt
		if queue.size(): now = queue.pop_front(); _begin()
		elif _tip.size() and _quiet > tip_wait: now = _tip.duplicate(); now.left = 1e9; now.age = 0.0; _begin()
		else: _hide()
	modulate.a = _a; (_spot.material as ShaderMaterial).set_shader_parameter(&"amount", _a * (0.3 if now.is_empty() or now.kind == &"chapter" else (0.55 if now.kind == &"nalu" else 0.5))); if now.size() and (now.kind == &"rank" or now.kind == &"chapter"): _wave_in()
	if now.size() and not calm and _big.visible: _big.scale = Vector2.ONE * (1.0 + 0.10 * exp(-float(now.age) * 16.0))
	if now.size() and now.kind == &"nalu": queue_redraw()

func _begin() -> void:
	_quiet = 0.0; _low = false; _fill()
	if _covers(): _low = true; _place()
	if now.kind == &"tip" and now.text.length() > LONG: _told[now.text] = _told.get(now.text, 0) + 1
	log.append("%.2f %s %s" % [Sim.time, now.kind, String(now.text).replace("\n", " ")]); if log.size() > 200: log.remove_at(0)

func _fill() -> void:
	_hide(); var k: StringName = now.kind; _spot.visible = true
	match k:
		&"tip":
			_caps.visible = true; _caps.good = now.good; _caps.show_keys(now.keys, now.text, 27)
			if now.get("head", "") != "": _big.visible = true; _big.text = now.head; _big.label_settings.font_color = S.FOAM
		&"nalu": _voice.visible = true; _voice.text = now.text; _voice.label_settings.font_color = Color("fff1d6")
		&"chapter", &"rank": _letters.visible = true; _letters.text = now.text; _sub.visible = now.sub != ""; _sub.text = now.sub; _sub.label_settings.font_color = S.FOAM; _letters.amp = 0.0; _letters.crest = 0.72 if k == &"chapter" else 0.62 * _letters.word / maxf(_letters.word, 2300.0)
		_ when now.get("keys", []).size() > 0:      # what to do now: light words, because orange is lost before the orange steel of the ship
			_big.visible = true; _big.text = now.text; _big.label_settings.font_color = S.FOAM; _caps.visible = true; _caps.good = false; _caps.show_keys(now.keys, now.sub, 27)
		_: _big.visible = true; _big.text = now.text; _big.label_settings.font_color = {&"danger": DANGER, &"good": S.LIP}.get(k, S.FOAM); _sub.visible = now.sub != ""; _sub.text = now.sub; _sub.label_settings.font_color = S.FOAM
	_place(); queue_redraw()

func _wave_in() -> void: var e := 1.0 if calm else 1.0 - pow(1.0 - clampf(now.age / 0.5, 0.0, 1.0), 3.0); _letters.amp = float(now.get("amp", 1.0)) * e

func _place() -> void:
	var y := _view.y * (0.70 if _low else 0.125); var w := 0.0; var h := 56.0
	for l: Label in [_big, _sub, _voice]: if l.visible: var n := S.width(l) if l != _voice else _voice_width(); l.size = Vector2(n + 8.0, 0.0); w = maxf(w, n)
	if _big.visible: _big.size.y = 58.0; _big.position = Vector2((_view.x - _big.size.x) * 0.5, y); _big.pivot_offset = _big.size * 0.5; _sub.position = Vector2((_view.x - _sub.size.x) * 0.5, y + 54.0); h = 92.0 if _sub.visible else 58.0
	if _voice.visible: var two := _voice.text.contains("\n"); h = 84.0 if two else 44.0; _voice.size.y = h; _voice.position = Vector2((_view.x - _voice.size.x) * 0.5 + 26.0, y); w += 70.0
	if _caps.visible and _big.visible: w = maxf(w, _caps.size.x); _caps.position = Vector2((_view.x - _caps.size.x) * 0.5, y + 66.0); h = 66.0 + _caps.size.y
	elif _caps.visible: w = _caps.size.x; _caps.position = Vector2((_view.x - w) * 0.5, y + 6.0)
	if _letters.visible:
		var u := 0.25 if now.kind == &"chapter" else 0.15; w = (_letters.word + 210.0) * u; h = 1240.0 * u; var top := _view.y * (0.10 if now.kind == &"chapter" else 0.07); _letters.place(Vector2((_view.x - _letters.word * u) * 0.5 - 40.0 * u, top + h), u); _sub.position = Vector2((_view.x - _sub.size.x) * 0.5, top + h + 16.0); y = top; h += 60.0; w = maxf(w, _sub.size.x)
	_wide = w; _spot.size = Vector2(w + 620.0, h + 260.0); _spot.position = Vector2(_view.x * 0.5 - _spot.size.x * 0.5, y + h * 0.5 - _spot.size.y * 0.5)

func _voice_width() -> float:
	var w := 0.0; for l in _voice.text.split("\n"): w = maxf(w, _voice.label_settings.font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, _voice.label_settings.font_size).x)
	return w
func area() -> Rect2:
	if now.is_empty() or _a <= 0.0: return Rect2()
	return area_full()
func _covers() -> bool: return _block.size.x > 0.0 and area_full().grow(14.0).intersects(_block)
func area_full() -> Rect2: return Rect2(_view.x * 0.5 - _wide * 0.5, _spot.position.y + 130.0, _wide, _spot.size.y - 260.0)

## The lighthouse of Nalu: a small sign before her words, its light goes round slowly
func _draw() -> void:
	if now.is_empty() or now.kind != &"nalu" or _tower == null: return
	var o := Vector2(_voice.position.x - 62.0, _voice.position.y + _voice.size.y * 0.5 - 33.0); var l := o + Vector2(24, 18); var turn := cos(_t * 1.5) if not calm else 0.8       # the light sweeps to the right and to the left
	var long := 74.0 * absf(turn); var side := signf(turn); draw_set_transform(l, 0.0, Vector2(side, 1.0)); draw_texture_rect(_beam, Rect2(3.0, -13.0, long, 26.0), false, Color(1, 1, 1, 0.35 + 0.55 * absf(turn))); draw_set_transform(Vector2.ZERO)
	draw_texture_rect(_tower, Rect2(o, Vector2(48, 64)), false); draw_circle(l, 3.4 + 1.6 * (1.0 - absf(turn)), Color(S.SUN, 0.9), true, -1.0, true)
