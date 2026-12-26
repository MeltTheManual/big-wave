extends Control
## What the player sees while he rides: score and combo (top left), clock (top right), all words (words.gd, one queue) and the fight (fight.gd). Everything goes away when it has nothing to say.
const S := preload("style.gd")
const K := preload("keys.gd")
const Caps := preload("caps.gd")
const Ring := preload("ring.gd")
const Words := preload("words.gd")
const Act := preload("act.gd")
const Fight := preload("fight.gd")
const Swell := preload("swell.gd")
const Take := preload("take.gd")
const TUBES := 3                       ## so many tubes until he has learned them: before that only one advice about the tube
## Why he fell, in the words of a surfer. "hit" says the fight itself ("No light left")
const FELL := {"too deep": "Too deep in the tube", "lip": "Hit by the lip", "trick": "The trick was not finished", "sideways": "Landed sideways", "angle": "Landed on the edge", "impact": "Hard landing", "whitewater": "Caught by the white water", "balance": "Lost the balance"}

var cfg: Node
var link: RefCounted
var calm := false
var pad := false: set = _set_pad
var mouse_until := 0

var score: Label; var special: Control; var special_text: Label; var time: Label
var words := Words.new(); var act := Act.new(); var fight := Fight.new(); var swell := Swell.new(); var take := Take.new()
var land: Label; var trick: Label; var chain: Control; var points: Label; var mult: Label; var line: ColorRect
var fly: Label; var hold: Control; var button: Control
var _fill: Control
var hush := 0.0                    ## the Hound breaks: no words of the surf game and no combo from the last hit until the rank, or until the silence is over
var held := 0.0                    ## the points of the combos since that hit. They come with the result
var _keep := false
var _view := Vector2(1920, 1080); var _edge := Vector2(88, 56)
var _fade := {}                    ## node: [target, seconds in, seconds out]
var _busy := 0.0; var _shown := 0.0; var _total := 0.0; var _pot := 0.0; var _delay := 0.0
var _special := 0.0; var _special_busy := 0.0; var _landed := ""; var _lost := 0.0; var _in_tube := false; var _sec := -1; var _was_on := false
var story := false: set = _set_story     ## the story leads: no lessons of the surf game, and in its quiet scenes no score
var cinema := false                ## only the words of Nalu are on the screen
var quiet := false                 ## story, and no fight now
var _todo: Array = []; var _step := -1; var _step_t := 0.0; var _held := 0.0; var _done_t := 0.0; var _ride := 0.0; var _ev := {}

func build(settings: Node, sim_link: RefCounted) -> void:
	cfg = settings; link = sim_link; mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fight); fight.build(act); score = S.label(self, 54, &"num"); special = Control.new(); special.mouse_filter = MOUSE_FILTER_IGNORE; add_child(special)
	for full in 2:
		var t := TextureRect.new(); t.texture = preload("res://ui/art/board.png") if full else preload("res://ui/art/board_empty.png"); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.size = Vector2(156, 31); t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; t.mouse_filter = MOUSE_FILTER_IGNORE
		if full: _fill = Control.new(); _fill.clip_contents = true; _fill.size = Vector2(0, 31); _fill.mouse_filter = MOUSE_FILTER_IGNORE; _fill.add_child(t); special.add_child(_fill)
		else: special.add_child(t)
	special_text = S.label(special, 26, &"disp", S.SUN); special_text.text = "Double points"
	time = S.label(self, 36, &"num"); time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	chain = Control.new(); chain.mouse_filter = MOUSE_FILTER_IGNORE; add_child(chain)
	points = S.label(chain, 36, &"num"); mult = S.label(chain, 36, &"num", S.SUN); line = ColorRect.new(); line.color = S.SUN; line.mouse_filter = MOUSE_FILTER_IGNORE; chain.add_child(line)
	fly = S.label(self, 36, &"num"); fly.visible = false; add_child(swell); swell.build(); add_child(words); words.build(); trick = words._big; land = words._sub; hold = Ring.new(); add_child(hold); button = Ring.new(); button.size = Vector2(48, 48); add_child(button)
	for n in [[score, 0.18, 1.0], [special, 0.18, 1.0], [special_text, 0.2, 0.3], [chain, 0.08, 0.45], [hold, 0.08, 0.15], [button, 0.1, 0.25]]: _fade[n[0]] = [0.0, n[1], n[2]]; n[0].modulate.a = 0.0; n[0].visible = false
	act.paid.connect(func(n: String, p: int, _m: float) -> void: if p > 0 and words.knows(n): words.say(n, &"good", 1.2, "+" + S.number(p)))      # the points stand under the words of the same move
	act.happened.connect(_on_fight); Sim.event.connect(_on_event); reset(); modulate.a = 0.0

func _on(n: CanvasItem, on: bool) -> void: _fade[n][0] = 1.0 if on else 0.0
func _tone(l: Label, c: Color) -> void: if l.label_settings.font_color != c: l.label_settings.font_color = c

func reset() -> void:
	hush = 0.0; held = 0.0; _keep = false; take.reset(); _asks = ""; _idle = 0.0; words.tip("", [], &"wave"); words.tip("", [], &"go"); swell.aim = Vector2.ZERO
	_busy = 3.0; _total = float(Sim.score.get("total", 0)); _shown = _total; _pot = 0.0; _delay = 0.0; _special = float(Sim.score.get("special", 0)); _special_busy = 0.0; _landed = ""; _lost = 0.0; words.tip("", [], &"school"); fight.reset(); _in_tube = false; _sec = -1; fly.visible = false; score.text = S.number(_shown)
	_todo = [] if cfg.hints_done or Shot.arg("hints") == "0" else K.hints(); _step = -1; _ride = 0.0; _done_t = 0.0
	for n in [chain, special, score]: _on(n, false)

## Behind the loading picture: draws every letter once, almost invisible, so that no letter has to be made during a ride
func warm(on: bool) -> void:
	var abc := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789,.:- "; var num := "0123456789,.x s points lost"; visible = on; modulate.a = 0.004 if on else 0.0
	for l: Label in [words._big, words._sub, words._voice, special_text]: if on: l.text = abc; l.visible = true
	for l: Label in [score, points, mult, time, fly]: if on: l.text = num
	if on: words.modulate.a = 1.0; words._caps.visible = true; words._caps.show_keys(["W", "A", "D", "Space", "+", "/"], abc, 27)
	else: words.reset(); special_text.text = "Double points"; _sec = -1; for l: Label in [points, mult, time, fly]: l.text = ""
	for n: CanvasItem in _fade: n.visible = on; n.modulate.a = 1.0 if on else 0.0
	fly.visible = on; time.visible = on; if not on: _place_time()

func layout(v: Vector2, e: Vector2) -> void:
	_view = v; _edge = e; score.position = Vector2(e.x - 2.0, e.y - 14.0); score.size = Vector2(500, 62); score.pivot_offset = Vector2(0, 36)
	special_text.position = Vector2(170, -3); special_text.size = Vector2(300, 36)
	_place_time(); time.position.x = v.x - e.x - 300.0
	chain.position = Vector2(e.x - 2.0, e.y + 50.0); special.position = Vector2(e.x - 2.0, e.y + 108.0)
	hold.position = Vector2(v.x * 0.5 - 32.0, v.y * 0.40 - 32.0); button.position = Vector2(v.x - e.x - 44.0, e.y - 8.0); words.layout(v); fight.layout(v, e); swell.layout(v, e); _place_chain()

## A label grows with a long text and does not shrink by itself. The clock stands on its right edge, so its width must be exact
func _place_time() -> void: time.size = Vector2.ZERO; time.size = Vector2(300, 48); time.position.y = _edge.y - 7.0; time.pivot_offset = Vector2(300, 6)
func _place_chain() -> void:
	var a := S.width(points); var b := S.width(mult) + 12.0 if mult.text != "" else 0.0; points.position = Vector2.ZERO; points.size = Vector2(a, 44); mult.position = Vector2(a + 12.0, 0); mult.size = Vector2(b, 44); line.position = Vector2(0, 47); line.size = Vector2(a + b, 4)
func _text(l: Label, t: String) -> bool:
	if l.text == t: return false
	l.text = t; return true
func pause_button() -> Rect2: return Rect2(button.position - Vector2(12, 12), Vector2(72, 72))
func _pulse(n: Control, from: float, sec: float) -> void:
	if calm: return
	n.scale = Vector2.ONE * from; create_tween().tween_property(n, ^"scale", Vector2.ONE, sec).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_fight(type: StringName, d: Dictionary) -> void:
	if type == &"hound_hurt" and int(d.get("step", 0)) == 4:
		hush = 12.0; held = 0.0; _keep = true; words.drop([&"good", &"plain"])
	elif type == &"hound_gone": hush = minf(hush, 2.4)      # after the break 2 s of only the sea, then the rank
## The points for the result. Then the normal words are back
func take_held() -> float: var p := held; held = 0.0; hush = 0.0; _keep = false; return p

func _on_event(type: StringName, d: Dictionary) -> void:
	if not _was_on: return
	_ev[type] = true
	for i in range(_todo.size() - 1, -1, -1):
		if _todo[i].ev == type and i == _step: _finish_step()
		elif _todo[i].ev == type: _todo.remove_at(i); if i < _step: _step -= 1
	match type:
		&"trick": if d.get("name", "") != "" and hush <= 0.0: words.say(d.name, &"plain", 1.3)
		&"tubeIn": _in_tube = true; cfg.tubes += 1; if cfg.tubes <= TUBES: cfg.save()
		&"tubeOut":
			_in_tube = false; var t := float(d.get("time", Sim.rider.tube.get("time", 0.0))); if t > 1.0 and not quiet and hush <= 0.0: words.say("%.1f seconds in the tube" % t, &"good", 1.6)
		&"land": var tricks: int = d.get("tricks", []).size(); _landed = ("Clean landing" if d.get("quality", "") != "rough" else "Rough landing"); if tricks == 0 and d.get("quality", "") == "rough" and hush <= 0.0: words.say(_landed, &"plain", 1.0)
		&"score":     # the name of the trick, with how he landed and what it paid, in one text
			_wake(); var n := str(d.get("name", "")).split(" (")[0]; if n != "" and hush <= 0.0 and not _in_tube and not n.to_lower().begins_with("tube") and not (quiet and n.begins_with("Long")): words.say(n, &"good", 1.5, (_landed if quiet else (_landed + "   " if _landed != "" else "") + "+" + S.number(float(d.get("points", 0))))); _landed = ""
		&"combo":
			_wake(); if d.get("lost", 0): _lost = float(d.lost)
			if d.get("points", 0): _pulse(chain, 1.14, 0.22)
		&"wipeout":
			_in_tube = false; if _lost <= 0.0 and _pot > 0.0: _lost = _pot * float(Sim.score.get("mult", 1))
			var why: String = FELL.get(str(d.get("reason", "")), ""); if _lost > 0.0 and not quiet: why += ("   " if why != "" else "") + "%s points lost" % S.number(_lost)
			if FELL.has(str(d.get("reason", ""))): words.drop([&"danger", &"good", &"plain"])      # the warning before the fall is old now, and its reason must not wait behind it
			words.say("Wipeout", &"danger", 2.0, why); _lost = 0.0
		&"special": if d.get("on", true) and not act.on: _special_busy = 3.5
		&"bank": _bank(d)

func _wake() -> void: if _total > 0.0: _busy = maxf(_busy, 4.0)

## The points that were at risk fly into the score
func _bank(d: Dictionary) -> void:
	_busy = 5.0; var p := float(d.get("points", _pot)); if p <= 0.0: return
	if _keep: held += p
	if quiet or hush > 0.0: return
	if d.get("full", false): words.say("Combo complete", &"good", 1.5, "+" + S.number(p))
	if calm: return
	_delay = 0.32; fly.text = S.number(p); fly.size = Vector2(S.width(fly), 44); fly.visible = true; fly.modulate.a = 1.0; fly.position = chain.position
	var t := create_tween(); t.tween_property(fly, ^"position", Vector2(_edge.x - 2.0, _edge.y + 2.0), 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT); t.parallel().tween_property(fly, ^"modulate:a", 0.0, 0.12).set_delay(0.22); t.tween_callback(func() -> void: fly.visible = false)

func _set_story(v: bool) -> void:
	if v == story: return
	story = v; if v: words.tip("", [], &"school"); _step = -1; _done_t = 0.0
func _set_pad(v: bool) -> void:
	if v == pad: return
	pad = v; words._caps.keys_are_pad = v; if _step >= 0: _draw_hint()
func _draw_hint() -> void: var h: Dictionary = _todo[_step]; words.tip(h.text, h.pad if pad else h.keys, &"school", _done_t > 0.0)
func _finish_step() -> void: _done_t = 1.0; _draw_hint()

func _hints(dt: float) -> void:
	if _todo.is_empty() or story or act.fighting or take.key != "" or take.turn != "": return
	_ride += dt; var r: Variant = Sim.rider
	if _done_t > 0.0:
		_done_t -= dt; if _done_t <= 0.35: words.tip("", [], &"school")
		if _done_t > 0.0: return
		_todo.remove_at(_step); _step = -1
	if _step < 0 or not _todo[_step].when.call(r):
		if _step >= 0 and _step_t < 0.6: _step_t += dt; return
		var n := -1
		for i in _todo.size(): if _todo[i].when.call(r): n = i; break
		if n != _step: _step = n; _step_t = 0.0; _held = 0.0; _ev.clear(); words.tip("", [], &"school")
	if _step >= 0:
		_step_t += dt; if _step_t > 0.2: _draw_hint()
		if _step_t > 9.0 and _step > 0: _todo.remove_at(_step); _step = -1; words.tip("", [], &"school"); return      # he has read it. Only the first lesson, how to go, stays
		var h: Dictionary = _todo[_step]; if h.done.call(r, _ev): _held += dt
		if _held > h.hold: _finish_step()
	if _todo.is_empty() or _ride > 240.0: _todo.clear(); _step = -1; words.tip("", [], &"school"); cfg.hints_done = true; cfg.save()

## A lesson of the action or the story goes before the school of the surf game
## on: the ride is on the screen and runs
func update(dt: float, on: bool) -> void:
	_was_on = on; visible = on or modulate.a > 0.0; modulate.a = move_toward(modulate.a, 1.0 if on else 0.0, dt / (0.3 if on else 0.15))
	if not visible: return
	act.find(get_tree()); act.read(on); fight.calm = calm; words.calm = calm; fight.easy = cfg.values.get(&"easy", false); fight.update(dt, on)
	words.only_voice = cinema; words.below = story and Sim.rider.speed < 2.0 and Sim.rider.mode == &"ride"; words.tip_wait = (0.8 if words.below else 1.2) if quiet else 0.15; fight.off = cinema
	if act.fighting and words._tip_from.has(&"school"): words.tip("", [], &"school"); _step = -1; _done_t = 0.0      # one teacher at a time
	var surf: bool = on and not story and not act.fighting and Shot.arg("action") != "test"; _take(dt, surf); swell.calm = calm; swell.update(dt, surf)
	_wake_up(dt, on)
	if on: _play(dt); words.update(dt, fight.him)
	for n: CanvasItem in _fade:
		var f: Array = _fade[n]; if n.modulate.a != f[0]: n.modulate.a = move_toward(n.modulate.a, f[0], dt / (f[1] if f[0] > 0.0 else f[2]))
		n.visible = n.modulate.a > 0.0

## The story taught him that W is enough. Here he takes the wave himself: until he has done it two times in this mode, the key of this wave stands on the screen when it comes
func _take(dt: float, surf: bool) -> void:
	var m := String(swell.mode)
	if not surf or m == "":
		if words._tip_from.has(&"wave"): words.tip("", [], &"wave")
		take.key = ""; take.turn = ""; _asks = ""; swell.aim = Vector2.ZERO; return
	var done: int = int(cfg.taken.get(m, 0)); if done >= Take.ENOUGH: take.key = ""
	elif take.update(dt): cfg.taken[m] = done + 1; cfg.save()
	var turns: int = int(cfg.turned.get(m, 0)); if take.round_(dt, turns < Take.TURNS): cfg.turned[m] = turns + 1; cfg.save()
	swell.aim = Vector2(take.side * 60.0, -take.dist) if take.key != "" else Vector2.ZERO
	var asks := take.key + "/" + take.turn; if asks == _asks: return
	_asks = asks; var wave: bool = take.key != ""; var k := take.key if wave else take.turn
	if k == "": words.tip("", [], &"wave"); return
	var id := m + ("_take" if wave else "_turn"); var n: int = int(cfg.signs.get(id, 0)); var hold_: String = "Hold" + ((" right" if k == "D" else " left") if pad else ""); var keys: Array = ["Stick"] if pad else [k]
	if n < 2:      # the first two times large, like the signs of Blackout
		cfg.signs[id] = n + 1; cfg.save(); words.drop([&"good", &"plain"]); words.tip(hold_, keys, &"wave", false, "Take the wave" if wave else "Turn round to the sea")
	else: words.tip(hold_ + (" to take the wave" if wave else " to turn round to the sea"), keys, &"wave")
var _asks := ""
## In a fight of the story he presses nothing for 4 s: the first key once more. Not when the story itself says "let go"
const IDLE := 4.0
const KEYS: Array[StringName] = [&"go", &"back", &"left", &"right", &"jump", &"shoot", &"dash"]
var _idle := 0.0
func _wake_up(dt: float, on: bool) -> void:
	var asks_rest: bool = String(words._tip_from.get(&"action", {}).get("text", "")).to_lower().begins_with("let go")
	var still: bool = on and story and act.fighting and not cinema and not asks_rest and Sim.rider.mode == &"ride" and not KEYS.any(func(k: StringName) -> bool: return InputMap.has_action(k) and Input.is_action_pressed(k))
	_idle = _idle + dt if still else 0.0; var has: bool = words._tip_from.has(&"go")
	if _idle > IDLE and not has: words.tip("Hold to go surfing", ["RT"] if pad else ["W"], &"go")
	elif _idle <= 0.0 and has: words.tip("", [], &"go")

func _play(dt: float) -> void:
	var s: Dictionary = Sim.score; var total := float(s.get("total", 0)); var pot := float(S.pick(s, ["pot", "combo"], 0)); var m := float(s.get("mult", 1)); var sp := clampf(float(s.get("special", 0)), 0.0, 1.0); var left_on: Variant = S.pick(s, ["special_on", "specialOn"]); var full: bool = float(left_on) > 0.0 if left_on != null else sp > 0.995
	if total != _total: _total = total; _busy = 5.0
	if pot != _pot: _pot = pot; _wake()
	if _delay > 0.0:
		_delay -= dt; if _delay <= 0.0: _pulse(score, 1.12, 0.26)
	elif _shown != total: _shown = total if calm or absf(total - _shown) < 1.0 else lerpf(_shown, total, 1.0 - exp(-dt * 11.0)); _text(score, S.number(_shown))
	hush = maxf(0.0, hush - dt); _busy -= dt; quiet = cinema or (story and not act.fighting); _on(score, not quiet and _busy > 0.0 and (total > 0.0 or _shown > 0.0))
	_fill.size.x = 156.0 * sp
	if sp > _special + 0.03: _special = sp; _special_busy = 3.5
	elif sp < _special: _special = sp
	_special_busy -= dt; _on(special, (_special_busy > 0.0 or full) and not act.on and not story); _on(special_text, full and not act.on and not story)
	# clock
	var t: float = link.time_left(); time.visible = t >= 0.0 and not cinema
	if time.visible:
		var sec := ceili(t)
		if sec != _sec: _sec = sec; time.text = S.clock(t); _place_time(); var last := sec <= 10; _tone(time, S.SUN if last else S.FOAM); time.scale = Vector2.ONE * (1.0 if not last else 1.7) if calm else time.scale; if last and sec > 0: _pulse_time()
		if not calm: time.scale = time.scale.lerp(Vector2.ONE * (1.7 if sec <= 10 else 1.0), 1.0 - exp(-dt * 9.0))
	# combo and tube, below the score. In the tube he sees the seconds there
	var tube: bool = Sim.rider.mode == &"tube" or _in_tube; var show := true; var c := false
	if tube: c = _text(points, "%.1f s" % float(Sim.rider.tube.get("time", 0.0))) or c; c = _text(mult, "tube") or c
	elif pot > 0.0: c = _text(points, S.number(pot)) or c; c = _text(mult, ("x%.1f" % m if fmod(m, 1.0) > 0.04 else "x%d" % int(m)) if m > 1.0 else "") or c
	else: show = false
	if c: _place_chain()
	_on(chain, show and not quiet and hush <= 0.0); var h := float(s.get("hold", 0)); line.visible = h > 0.0 and pot > 0.0 and not tube; if line.visible: line.scale.x = clampf(float(s.get("timer", 0)) / h, 0.0, 1.0)
	_hints(dt)
	hold.progress = snappedf(link.hold, 0.02); _on(hold, link.hold > 0.14); var mouse := Time.get_ticks_msec() < mouse_until; _on(button, mouse); time.position.x = lerpf(time.position.x, _view.x - _edge.x - 300.0 - (64.0 if mouse else 0.0), 1.0 - exp(-dt * 16.0))

func _pulse_time() -> void: if not calm and _sec <= 5: time.modulate.a = 0.4; create_tween().tween_property(time, ^"modulate:a", 1.0, 0.3)
