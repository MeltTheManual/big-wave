extends Control
## RESULT CARD - after a chapter, on the black picture: the rank as a wave, ONE reason, three numbers (after the Hound also the points of the last combo), and ONE wish for the next time.
const S := preload("style.gd")
const Lettering := preload("lettering.gd")
## Its own black comes first: the veil of the story needs 1.6 s, and the words must never stand on the surfer. The next chapter begins 5.2 s after the call
const DARK := 0.9                      ## s until it is black. Then the words come
const HOLD := 4.7                      ## s after the call: the words begin to go
const END := 5.0                       ## s: the black layer goes too, below it the veil of the story is black
const HIGH := {"S": 1.0, "A": 0.72, "B": 0.42, "C": 0.1}
var calm := false
var dark := 0.0                        ## 0..1 the black layer
var _black := ColorRect.new(); var _page := Control.new()      ## all words
var _n := 3
var left := 0.0
var _t := 0.0; var _a := 0.0; var _amp := 1.0
var _letter := Lettering.new(); var _name: Label; var _why: Label; var _goal: Label; var _new: Label; var _facts: Array[Label] = []
var _view := Vector2(1920, 1080)

func build() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(PRESET_FULL_RECT); _black.color = Color.BLACK; _black.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_black); _black.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _page.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_page); _page.add_child(_letter); _name = S.label(_page, 30, &"text"); _why = S.label(_page, 42); _new = S.label(_page, 26, &"text", S.SUN); _goal = S.label(_page, 32, &"voice", Color("fff1d6")); _page.modulate.a = 0.0; _black.modulate.a = 0.0; visible = false
	for i in 8: _facts.append(S.label(_page, 38 if i % 2 == 0 else 23, &"num" if i % 2 == 0 else &"text"))
static func facts(d: Dictionary) -> Array:      ## [[value, name], ...]
	var o := [[S.clock(float(d.get("seconds", 0.0))), "time"], [str(int(d.get("hits", 0))), "hit" if int(d.get("hits", 0)) == 1 else "hits"], ["%.1f s" % float(d.get("tube", 0.0)), "best tube"]]
	if int(d.get("lights", -1)) >= 0: o[1] = ["%d of %d" % [int(d.lights), int(d.get("lights_of", 5))], "lights passed"]
	if float(d.get("combo", 0.0)) > 0.0: o.append(["+" + S.number(float(d.combo)), "last combo"])
	return o
static func reason(d: Dictionary) -> String: var t := str(d.get("reason", "")); return t.left(1).to_upper() + t.substr(1)
func show_result(d: Dictionary, better: bool) -> void:
	var rank := str(d.get("rank", "C")); _letter.text = rank; _amp = HIGH.get(rank, 0.5); _name.text = str(d.get("name", "")); _why.text = reason(d); _new.text = "New best" if better else ""; _goal.text = "Next time: " + str(d.get("goal", "")).left(1).to_lower() + str(d.get("goal", "")).substr(1); var f := facts(d); _n = f.size(); for i in 4: _facts[i * 2].text = f[i][0] if i < _n else ""; _facts[i * 2 + 1].text = f[i][1] if i < _n else ""
	_t = 0.0; left = END + 0.2; layout(_view)
## Behind the loading picture: every letter in every size of this card once, almost invisible, and the four ranks in their big size. So nothing has to be made when the first card comes
func warm(on: bool, step := 0) -> void:
	visible = on; _page.modulate.a = 0.004 if on else 0.0; _black.modulate.a = 0.004 if on else 0.0; _letter.text = "SABC"[step % 4]; _letter.amp = 1.0; _n = 4 if on else 3
	for l: Label in [_name, _why, _new, _goal] + _facts: l.text = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789,.:;-+'!?& " if on else ""
	if on: layout(_view)
func stop() -> void: left = 0.0; _a = 0.0; dark = 0.0; _page.modulate.a = 0.0; _black.modulate.a = 0.0; visible = false
func _mid(l: Label, x: float, y: float, h: float) -> void: var w := S.width(l) + 4.0; l.size = Vector2.ZERO; l.size = Vector2(w, h); l.position = Vector2(x - w * 0.5, y)
func layout(v: Vector2) -> void:
	_view = v; var x := v.x * 0.5; var y := v.y * 0.5 - 330.0; var u := 0.19; _mid(_name, x, y, 44.0); _letter.crest = 0.62 * _letter.word / maxf(_letter.word, 2300.0); _letter.place(Vector2(x - (_letter.word * 0.5 + 40.0) * u, y + 66.0 + 1240.0 * u), u); y += 66.0 + 1240.0 * u + 22.0
	_mid(_why, x, y, 56.0); _new.size = Vector2(S.width(_new) + 4.0, 44.0); _new.position = Vector2(x + 110.0, y - 92.0); y += 82.0
	for i in _n: var fx := x + (i - (_n - 1) * 0.5) * 230.0; _mid(_facts[i * 2], fx, y, 48.0); _mid(_facts[i * 2 + 1], fx, y + 46.0, 32.0)
	_mid(_goal, x, y + 118.0, 46.0)
func update(dt: float) -> void:
	if left <= 0.0:
		if visible: stop()
		return
	left -= dt; _t += dt; dark = smoothstep(0.0, DARK, _t) * (1.0 - smoothstep(END, END + 0.2, _t)); _a = clampf((_t - DARK) / 0.25, 0.0, 1.0) * clampf((END - _t) / (END - HOLD), 0.0, 1.0); var w := maxf(_t - DARK, 0.0)
	_page.modulate.a = _a; _black.modulate.a = dark; visible = true; var e := 1.0 if calm else 1.0 - pow(1.0 - clampf(w / 0.6, 0.0, 1.0), 3.0); _letter.amp = _amp * e; _goal.modulate.a = clampf((w - 0.5) / 0.3, 0.0, 1.0)      # first how it was, then the wish
