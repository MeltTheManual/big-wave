extends CanvasLayer
## VEIL - black at the start of a chapter, light at the end of the tunnel, and simple texts when the interface is not there (small test scenes).
var rect := ColorRect.new()
var _a := 0.0; var _to := 0.0; var _speed := 1.0
var _text: Label; var _tip: Label; var _text_t := 0.0
func _ready() -> void:
	layer = 40; process_mode = Node.PROCESS_MODE_ALWAYS; rect.set_anchors_preset(Control.PRESET_FULL_RECT); rect.mouse_filter = Control.MOUSE_FILTER_IGNORE; rect.color = Color(0, 0, 0, 0); rect.visible = false; add_child(rect)
## amount 0..1 of this colour, reached in `seconds` (0 = at once)
func to(color: Color, amount: float, seconds: float) -> void:
	rect.color = Color(color, rect.color.a); _to = amount; _speed = 1.0 / maxf(seconds, 0.001)
	if seconds <= 0.0: _a = amount; _draw()
func level() -> float: return _a
func update(dt: float) -> void:
	if _a != _to: _a = move_toward(_a, _to, dt * _speed); _draw()
	if _text_t > 0.0: _text_t -= dt; if _text_t <= 0.0: _text.text = ""
func _draw() -> void: rect.color.a = _a * _a * (3.0 - 2.0 * _a); rect.visible = _a > 0.001
func _label(y: float, px: int) -> Label:
	var l := Label.new(); l.set_anchors_preset(Control.PRESET_TOP_WIDE); l.offset_top = y; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_size_override(&"font_size", px); l.add_theme_color_override(&"font_outline_color", Color(0, 0.1, 0.17, 0.6)); l.add_theme_constant_override(&"outline_size", 8); add_child(l); return l
func say(t: String, sec: float) -> void:
	if _text == null: _text = _label(40, 22)
	_text.text = t; _text_t = sec
func tip(t: String) -> void:
	if _tip == null: _tip = _label(80, 16)
	_tip.text = t
