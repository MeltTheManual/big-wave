extends RefCounted
## CHAPTER 1: FIRST LIGHT (dawn, about 2.5 minutes). He learns by doing: go, wave, tube, glove, jump, first shots. Then silence, and a shadow as long as a ship.
## Mood of the chapter: quiet, warm, a little lonely. Only one new thing at a time, and always calm water between.
const CUES := [
	{"id": "wake", "save": true, "mood": [&"dawn", 0.0], "music": [&"first", 0.0], "wave": [], "giant": [], "card": ["First light", 1], "run": "wake",
		"say": [[3.4, "Good morning. The sea is still here. Some of it.", 4.0]], "tip": ["go surfing", ["W"]], "until": "moving", "least": 5.2, "cut": true},
	{"id": "out", "save": true, "wave": [7.5, -1, 62.0, []], "music": [&"first", 0.1],
		"say": [[2.4, "NAUTRA drinks the waves at night. All of them.", 3.6]], "tip": ["", []], "until": "on_wave", "cut": true},
	{"id": "wave", "music": [&"first", 0.35], "tip": ["", []], "run": "lesson", "each": "steer",
		"say": [[0.4, "Ah! One that they forgot. Take it.", 3.2]], "until": "steered", "most": 30.0},
	{"id": "tube", "run": "close", "tip": ["stay, she closes over you", ["W"]], "until": "glove_time", "most": 14.0, "least": 1.0},
	{"id": "glove", "run": "glove_wakes", "music": [&"first", 0.6], "say": [[1.0, "Oh! The old glove is awake. It was mine.", 3.4]], "least": 4.0, "most": 7.0, "until": "out_or_over"},
	{"id": "jump", "save": true, "wave": [7.5, -1, 32.0, []], "tip": ["hold, let go: jump", ["Space"]], "say": [[0.6, "Now fly, child. No reason. Just fly.", 3.0]], "until": "flew", "most": 11.0},
	{"id": "land", "run": "praise", "each": "teach_tide", "least": 3.6, "until": "tide_taught", "tip": ["", []]},
	{"id": "gulls", "save": true, "wave": [8.5, -1, 27.0, []], "music": [&"first", 0.8], "run": "birds", "each": "birds_near", "until": "birds_here", "cut": true, "least": 3.4},
	{"id": "fight", "stay": true, "run": "send_gulls", "until": "gulls_gone", "most": 45.0, "least": 2.0},
	{"id": "after", "run": "over", "music": [&"first", 0.3], "say": [[1.0, "Three less. The sea says thank you.", 3.2]], "least": 5.0, "until": "true_"},
	{"id": "silence", "save": true, "wave": [], "music": [&"", 0.0], "each": "teach_lights", "say": [[7.0, "Hear that? No engines. Only her.", 3.0]], "until": "calm_water", "least": 2.0, "most": 30.0},
	{"id": "shadow", "run": "shadow", "each": "shadow_each", "until": "shadow_gone", "least": 6.0},
	{"id": "quiet", "giant": [], "say": [[1.6, "That was not a cloud.", 3.0]], "least": 6.0, "until": "true_"},
	{"id": "end", "run": "dark", "least": 5.2, "until": "true_", "next_mood": &"sunset"},
]
var S                                  ## story.gd
var _light: OmniLight3D
var _wake := -1.0
var _pass := 0.0

func make() -> void: _light = OmniLight3D.new(); _light.light_color = Color(0.45, 1.0, 0.92); _light.omni_range = 9.0; _light.visible = false; S.add_child(_light)
func start() -> void: S.veil.to(Color.BLACK, 1.0, 0.0); _wake = -1.0; _light.visible = false; _flew = false; _knows_tide = false; _knows_lights = false; S.asleep(true)
## A test that starts in the middle: is the glove awake there?
func middle(id: String) -> void: S.asleep(id in ["wake", "out", "wave", "tube", "glove"])
func stop() -> void: _light.visible = false
func wake() -> void: S.veil.to(Color.BLACK, 0.0, 3.2)
## The steering lesson: the ONE key that goes up on this wave, until he has done it, then the other one. The Gulls come only after it (he may take 30 s of riding; then the story goes on in any case)
var _step := 0                         ## 0 Nalu speaks, 1 up, 2 down, 3 he can do it
var _shown := 0.0
func lesson() -> void: _step = 0; _shown = 0.0
func steer(dt: float) -> void:
	var r := Sim.rider; if r.line.is_empty(): return
	var up := "A" if float(r.line.side) > 0.0 else "D"; var down := "D" if up == "A" else "A"; var h := float(r.line.height); _shown += dt
	match _step:
		0: if S.t > 4.0: _step = 1; _shown = 0.0; S.tip("up the wave", [up])
		1: if h > 0.60 and _shown > 1.4: _step = 2; _shown = 0.0; S.tip("down the wave", [down])
		2: if h < 0.26 and _shown > 1.4: _step = 3; _shown = 0.0; S.tip("", [])
func steered() -> bool: return _step == 3 and _shown > 0.7 and Sim.rider.mode == &"ride"
func true_() -> bool: return true

func praise() -> void:
	S.tube_safe(false)
	if _flew: S.nalu("Ha! I did that better. In 1961.", 3.0)
## What the arc and the five dots beside him mean: one line each, once, in a calm moment. The arc fills a little while the words stand, so that he looks at it
var _knows_tide := false
var _knows_lights := false
func teach_tide(dt: float) -> void:
	Sim.waves.keep(14.5)      # the wave stays long enough for the birds after the lesson
	if _knows_tide or S.action == null: return
	var from := 3.1 if _flew else 0.3; if S.t < from: return
	S.tip("The arc is your TIDE: it fills when you ride high and in the tube"); _show_arc(dt)
	if S.t > from + 5.2: _knows_tide = true; S.tip("")
func tide_taught() -> bool: return _knows_tide or S.action == null
func teach_lights(dt: float) -> void:
	if _knows_lights or S.action == null or S.t < 0.2: return
	S.tip("Five lights: each hit takes one"); _show_arc(dt)
	if S.t > 5.6: _knows_lights = true; S.tip("")
func _show_arc(dt: float) -> void:
	S.action.pay(dt * (4.0 if S.action.tide < 80.0 else 3.5 * signf(sin(S.t * 2.4))))      # ui shows the arc while the TIDE changes: it fills, or it breathes when it is nearly full
	if S.action.waking >= 1.0: S.action.waking = 0.999; S.action.set_deferred(&"waking", 1.0)      # and in a calm scene only while the glove wakes: ui (it runs after the story) reads this, action itself never does
func flew() -> bool: _flew = _flew or S.jumped(); return _flew
var _flew := false
func close() -> void: Sim.waves.tube(8.0); S.tube_safe(true)      # his first tube: he cannot go too deep
func glove_time() -> bool: return Sim.rider.mode == &"tube" and Sim.rider.mode_time > 1.6
## The sea wakes the old glove: light runs to his hand, the wave round him takes the colour
func glove_wakes() -> void:
	_wake = 0.0; _light.visible = true; if S.action: S.action.wake_glove()
	elif S.fx: S.fx.ring_light(_hand())
	S.get_tree().call_group(&"audio", &"giant", &"far")
func out_or_over() -> bool: return Sim.rider.mode != &"tube"
func _hand() -> Vector3:
	var s: Node = S.get_tree().get_first_node_in_group(&"surfer"); var h: Variant = s.get(&"hand_l") if s else null
	return h if h is Vector3 and h.distance_to(Sim.rider.pos) < 4.0 else Sim.rider.pos + Vector3.UP

## Nalu speaks of the birds only when the wave for the fight is here or comes in 5 s (after a long lesson the old wave is too short for it)
var _told := -1.0
func birds() -> void: _told = -1.0
func birds_near(dt: float) -> void:
	if S.t < 5.0: Sim.waves.keep(14.5)      # his wave stays until the birds are here
	var t: float = Sim.waves.next_in(); var soon: bool = Sim.waves.left > 13.0 if S.sea.on_wave else (t >= 0.0 and t < 5.0)
	if _told >= 0.0: _told += dt
	elif S.t > 0.6 and (soon or S.fresh_wave()): _told = 0.0; S.nalu("Iron birds. They count waves. Give them a wet number.", 4.0)
func birds_here() -> bool: return _told > 2.8 and S.fresh_wave()
func send_gulls() -> void: S.fight([["gull", 0, 0.0, "low"], ["gull", 0, 1.2, ""], ["gull", 0, 1.2, "high"]], 2.2)
func gulls_gone() -> bool: return S.clear()
func over() -> void: S.stop_fight()

func calm_water() -> bool: return S.off_wave() and Sim.rider.water_normal.y > 0.985
func shadow() -> void:
	_pass = 0.0; S.high = true; if S.ocean == null: return
	S.giant(&"under", -34.0, 0.93, 0.0, 1.0, 10.0, 10.0)
## No lights: only something dark, as long as a ship. Just when it is below him one weak wave of light runs to the tips of its wings
func shadow_each(dt: float) -> void:
	var was := _pass; _pass += dt; if was < 1.5 and _pass >= 1.5: S.get_tree().call_group(&"audio", &"giant", &"far")
	if S.ocean: S.ocean.giant.glow = 0.22 * smoothstep(7.2, 8.4, _pass) * (1.0 - smoothstep(9.0, 11.0, _pass))
	S.high = _pass < 11.0
	if S.ocean and S.ocean.giant.body and _pass > 5.0 and _pass < 12.0: S.look(S.ocean.giant.body.global_position, smoothstep(5.0, 6.5, _pass))
func shadow_gone() -> bool: return _pass > 13.0
func dark() -> void: S.veil.to(Color.BLACK, 1.0, 1.6); S.tell_result()

func each(dt: float) -> void:
	if _wake < 0.0: return
	_wake += dt; _light.global_position = _hand(); _light.light_energy = 5.0 * smoothstep(0.0, 0.5, _wake) * (0.35 + 0.65 * exp(-maxf(_wake - 0.8, 0.0) * 0.7)) * (1.0 - smoothstep(5.0, 8.0, _wake))
	if _wake > 8.0: _wake = -1.0; _light.visible = false
