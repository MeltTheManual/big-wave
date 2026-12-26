extends Node
## Finds slow frames and tells how much of them was the code of the interface (it calls ui._process by hand) and the step after it (layout and text, until the drawing starts)
var _last := 0
var _t := 0.0
var _slow := []
var _n := 0
var _own := 0.0
var _end := 0
var _pre := 0.0
var _max_own := 0.0
var _max_pre := 0.0
var _sum := 0.0
@onready var _ui: Node = get_parent().ui
func _ready() -> void: process_priority = 2000; _ui.set_process(false); RenderingServer.frame_pre_draw.connect(func() -> void: _pre = (Time.get_ticks_usec() - _end) / 1000.0)
func _process(d: float) -> void:
	_t += d; var n := Time.get_ticks_usec(); var ms := (n - _last) / 1000.0; _last = n
	if _t > 3.0:
		_n += 1; _sum += _own; _max_own = maxf(_max_own, _own); _max_pre = maxf(_max_pre, _pre)
		if ms > 17.0: _slow.append("%.2fs %.0fms ui %.2f pre %.2f" % [_t, ms, _own, _pre])
	var a := Time.get_ticks_usec(); _ui._process(d); _end = Time.get_ticks_usec(); _own = (_end - a) / 1000.0
	if _t > 11.0: print("SPIKES %d of %d frames, ui code mean %.3f max %.2f ms, text step max %.2f ms: %s" % [_slow.size(), _n, _sum / _n, _max_own, _max_pre, _slow.slice(0, 12)]); get_tree().quit()
