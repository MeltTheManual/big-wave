extends RefCounted
## The one place that names the controls. It must agree with the input of the core: W, A, S, D and Space, like a car. "+" and "/" are plain text between two buttons.
## Each row: action, keyboard, gamepad.
const CONTROLS := [
	["Go: hold. Let go to stop", ["W"], ["RT"]],
	["Turn", ["A", "D"], ["Stick"]],
	["Brake, then slowly back", ["S"], ["LT"]],
	["Ride along a wave: turn on it", ["A", "/", "D"], ["Stick"]],
	["On it: toward the wave is up, away is down", ["A", "D"], ["Stick"]],
	["Jump: hold, let go at the top", ["Space"], ["A"]],
	["Trick: press again in the air", ["Space"], ["A"]],
	["Spin or flip in the air", ["A", "/", "D", "+", "Space"], ["Stick", "+", "A"]],
	["Tide shot: hold", ["Left mouse", "/", "F"], ["X"]],
	["Dash: through balls and small machines", ["Right mouse", "/", "Shift"], ["B"]],
	["Pause", ["Esc", "/", "A", "+", "D"], ["Start"]],
]
const MENU := [[["W"], ["RT"], "Go surfing"], [["W", "S"], ["D-pad"], "Move"], [["Space"], ["A"], "Select"]]
const CHANGE := [["A", "D"], ["D-pad"], "Change"]

## First-ride hints. The first one that is not done and fits the moment is on the screen.
## Each: keyboard, gamepad, text, when (the right moment), done (he did it; ev = game events since the hint came), seconds it must stay done, event that also ends it.
static func hints() -> Array:
	var on_wave := func(r) -> bool: return not r.line.is_empty() and r.mode != &"tube"
	var open := func(r) -> bool: return r.mode == &"ride" and r.line.is_empty()
	return [
		{"keys": ["W"], "pad": ["RT"], "text": "Hold to go. Let go to stop", "when": open, "done": func(r, _ev) -> bool: return r.speed > 6.0, "hold": 0.5, "ev": &""},
		{"keys": ["A", "D"], "pad": ["Stick"], "text": "Turn", "when": func(r) -> bool: return open.call(r) and r.alert < 0.5, "done": func(r, _ev) -> bool: return absf(r.steer) > 0.45, "hold": 0.6, "ev": &""},
		{"keys": ["A", "D"], "pad": ["Stick"], "text": "Toward the wave: up. Away from it: down", "when": on_wave, "done": func(r, _ev) -> bool: return not r.line.is_empty() and absf(r.steer) > 0.35, "hold": 0.8, "ev": &""},
		{"keys": ["Space"], "pad": ["A"], "text": "Hold, then let go to jump", "when": func(r) -> bool: return on_wave.call(r) or (r.mode == &"ride" and r.alert > 0.6), "done": func(_r, ev) -> bool: return ev.has(&"takeoff"), "hold": 0.0, "ev": &"takeoff"},
		{"keys": ["Space"], "pad": ["A"], "text": "Press in the air for a trick", "when": func(r) -> bool: return r.mode == &"air" and r.air.get("time", 0.0) > 0.1, "done": func(_r, ev) -> bool: return ev.has(&"trick"), "hold": 0.0, "ev": &"trick"},
		{"keys": ["A", "/", "D", "+", "Space"], "pad": ["Stick", "+", "A"], "text": "Spin or flip in the air", "when": func(r) -> bool: return r.mode == &"air" and r.air.get("time", 0.0) > 0.1, "done": func(r, _ev) -> bool: return absf(r.trick.get("spin", 0.0)) + absf(r.trick.get("flip", 0.0)) > 1.0, "hold": 0.0, "ev": &""},
		{"keys": ["W"], "pad": ["RT"], "text": "Hold only this to stay inside the wave", "when": func(r) -> bool: return r.mode == &"tube", "done": func(r, _ev) -> bool: return r.mode == &"tube" and r.tube.get("time", 0.0) > 2.5, "hold": 0.0, "ev": &""},
	]
