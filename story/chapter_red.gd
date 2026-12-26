extends RefCounted
## CHAPTER 2: RED TIDE (sunset, about 2.5 minutes). The fights belong to ACTION; here are the light, the music, the words of Nalu, the eye in the wall and the Rider that is pulled under.
## Until ACTION has the chase with the Hound, a fight cue without machines simply goes on after its "most" seconds.
const CUES := [
	{"id": "red", "save": true, "mood": [&"sunset", 0.0], "music": [&"red", 0.0], "wave": [], "giant": [], "card": ["Red tide", 2], "run": "wake", "next_mood": &"night",
		"say": [[3.4, "They know your name now. I am so proud.", 3.6]], "tip": ["go surfing", ["W"]], "until": "moving", "least": 5.2, "cut": true},
	{"id": "out", "save": true, "wave": [8.5, 1, 18.0, []], "music": [&"red", 0.25], "say": [[2.2, "A man on a loud machine. Be polite. Then sink him.", 4.0]], "until": "on_wave", "cut": true},
	{"id": "fight1", "stay": true, "run": "fight1", "music": [&"red", -1.0], "until": "gone", "most": 45.0, "least": 2.0},
	{"id": "eye", "run": "eye", "music": [&"red", 0.35], "say": [[4.0, "Do not turn round. Something looks at you.", 3.2]], "least": 8.0, "until": "true_"},
	{"id": "breathe", "save": true, "wave": [], "giant": [], "run": "look_out", "each": "rest", "say": [[0.8, "Breathe. Two waves more.", 2.4]], "until": "off_wave", "least": 4.0, "most": 16.0},
	{"id": "away", "save": true, "wave": [9.5, -1, 20.0, []], "run": "look_out", "each": "sun", "say": [[1.2, "Glove empty? Ride high, turn hard. The wave fills it.", 3.6]], "until": "on_wave", "cut": true, "least": 5.0},
	{"id": "fight2", "stay": true, "run": "fight2", "music": [&"red", -1.0], "until": "one_left", "most": 60.0, "least": 2.0},
	{"id": "pulled", "stay": true, "run": "wait_for_him", "each": "pulled", "until": "gone", "least": 7.0, "most": 16.0},
	{"id": "hush", "save": true, "wave": [], "run": "look_out", "each": "rest", "until": "off_wave", "least": 1.0, "most": 11.0},
	{"id": "chase", "stay": true, "save": true, "run": "chase", "wave": [10.5, 1, 72.0, []], "music": [&"red", 1.0], "say": [[1.0, "A Hound! It has a big gun and a hot engine.", 3.4]], "until": "gone", "most": 150.0, "least": 3.0},
	{"id": "won", "run": "over", "wave": [], "music": [&"red", 0.0], "say": [[1.2, "The sun goes. Rest. They will be back in the dark.", 4.0]], "least": 5.6, "until": "off_wave", "most": 7.5},
	{"id": "end", "run": "dark", "least": 5.2, "until": "true_"},
]
var S
const Shade := preload("shade.gd")
var shade: Shade
func make() -> void: shade = Shade.new(); S.add_child(shade)
func warm() -> void: await shade.warm()
func each(dt: float) -> void:
	shade.update(dt)
	if S.id() in ["fight1", "fight2"] and not S.clear() or S.id() == "eye" and S.t < 0.5: Sim.waves.keep(7.0)      # the wave lasts as long as the fight, then it runs out
	if S.id() == "pulled" and S.t < 1.0: Sim.waves.keep(5.5)
	if S.id() == "chase" and not S.clear(): Sim.waves.keep(15.0)      # his wave stays good as long as the Hound lives: the chase does not stop in its middle
	if S.id() == "eye" and S.t > 3.0 and S.ocean and S.ocean.giant.body: S.look(S.ocean.giant.body.eye_l.lerp(S.ocean.giant.body.eye_r, 0.5), 0.9 * smoothstep(3.0, 4.5, S.t))
func start() -> void: S.veil.to(Color.BLACK, 1.0, 0.0)
func wake() -> void: S.veil.to(Color.BLACK, 0.0, 3.2)
func true_() -> bool: return true
## Between the waves: flat red water, the picture turns to the sun, he looks at it. Then the next wave comes and opens to the other side
func look_out() -> void: pass
func rest(_dt: float) -> void: S.tip("let go for a moment, let her pass" if S.t > 9.0 and S.sea.on_wave and Sim.waves.left > 5.0 else "", []); if S.off_wave(): sun(0.0)
func sun(_dt: float) -> void:
	var d: Vector3 = S.world.mood.sun_dir if S.world else Sim.SUN_DIR; var f := Vector3(d.x, 0, d.z).normalized(); var n := Sim.waves.next_in()
	var free: bool = not S.sea.on_wave and (n < 0.0 or n > 3.4) and S.t < 5.0; S.view = f if free else Vector3.ZERO; if free: S.look(Sim.rider.pos + f * 200.0 + Vector3.UP * 12.0, 0.8)
func gone() -> bool: return S.clear()
func one_left() -> bool: return S.fight_left() <= 1
func fight1() -> void: S.fight([["gull", 9, 0.0, "low"], ["gull", 9, 0.6, "high"], ["rider", 1, 0.8, "ram"]], 1.3)
func fight2() -> void: S.fight([["gull", 9, 0.0, "low"], ["gull", 9, 0.4, "high"], ["rider", 9, 1.0, "block"], ["rider", 0, 1.2, "ram"]], 1.15)
func chase() -> void: S.fight([["hound", 9, 0.0, ""]], 1.2)
func eye() -> void:
	S.giant(&"wall", 4.0, 0.9, 0.45); if S.ocean: S.ocean.giant.kind = &"eye"; S.ocean.giant.ahead = 7.0
	S.get_tree().call_group(&"audio", &"giant", &"far")
## A dark shape under the last Rider, and he is gone
var _pull := -1.0
func wait_for_him() -> void: _pull = -1.0
func pulled(dt: float) -> void:
	if _pull >= 0.0:
		var was := _pull; _pull += dt; if was < 2.2 and _pull >= 2.2: S.nalu("Where did he go? I did not see. Did you see?", 3.4)
	elif S.t > 3.0 and S.sea.on_wave and S.action and S.action.pull_under():
		_pull = 0.0; for e in S.action.enemies: if e.state == &"pulled": shade.pass_below(e, Vector3(-float(Sim.rider.line.get("side", 1.0)), 0, 0.12))
		S.get_tree().call_group(&"audio", &"giant", &"near")
func over() -> void: S.stop_fight()
func dark() -> void: S.veil.to(Color.BLACK, 1.0, 1.6); S.tell_result()
