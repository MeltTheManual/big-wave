extends Node
## Only for tests (--hands=1): a fair player for Blackout. He reads the sign on the screen, answers `--late=0.35` s later and holds the key until the danger is past, W all the time. --hands=wrong presses the other key
var S
var _todo: Array = []                  ## [Sim.time, key, down]
func _ready() -> void: _todo.append([0.0, KEY_W, true])
func read(text: String) -> void:
	var late := float(Shot.arg("late", "0.35")); var t := Sim.time + late
	if text.contains("Space"): _press(KEY_SPACE, t + 0.55, 0.25); return
	if text.contains("lock"): _todo = _todo.filter(func(q: Array) -> bool: return q[1] != KEY_F); _press(KEY_F, t, 0.3); return
	if not text.contains(" = "): return
	for k: Key in [KEY_A, KEY_D]: _todo = _todo.filter(func(q: Array) -> bool: return q[1] != k); _todo.append([t - 0.05, k, false])      # the new sign counts, the old key is let go
	var up := text.contains("A = "); if Shot.arg("hands") == "wrong": up = not up
	_press(KEY_A if up else KEY_D, t, 1.55 if text.contains("teel") else 2.9)
func _press(key: Key, at: float, long: float) -> void: _todo.append([at, key, true]); _todo.append([at + long, key, false])
var _rested := false
func _process(_d: float) -> void:
	if not _rested and S.id() == "sunrise" and S.t > 7.5: _rested = true; _todo.append([0.0, KEY_W, false])      # he lets go, as Nalu says
	for q: Array in _todo.duplicate():
		if Sim.time < q[0] or Sim.state != &"free": continue
		_todo.erase(q); var e := InputEventKey.new(); e.keycode = q[1]; e.physical_keycode = q[1]; e.pressed = q[2]; Input.parse_input_event(e)
