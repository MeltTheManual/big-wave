extends Control
## A line of key caps with a text after them: [W] Go surfing
const S := preload("style.gd")
var keys: Array = []
var text := ""
var px := 24                       ## size of the text
var good := false: set = _set_good ## the player did it: the caps turn green
var halo_steps := 5
var _box := StyleBoxFlat.new()

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE; _box.set_corner_radius_all(9); _box.corner_detail = 6; _box.anti_aliasing_size = 0.8

func show_keys(k: Array, t: String, text_px := px, kind := &"disp") -> void:
	if k == keys and t == text and px == text_px: return
	keys = k; text = t; px = text_px; _kind = kind; size = Vector2(_run(false), px * 1.95); queue_redraw()

var _kind := &"disp"
func _set_good(v: bool) -> void: if good != v: good = v; queue_redraw()
func _draw() -> void: _run(true)

func _cap(k: String) -> String:   # the letter that is printed on this keyboard (Z in place of W on a French one)
	if k.length() != 1: return k
	var code := OS.find_keycode_from_string(k); var lab := DisplayServer.keyboard_get_label_from_physical(code) if DisplayServer.get_name() != "headless" else code
	var s := OS.get_keycode_string(lab); return s if s.length() == 1 else k

func _run(paint: bool) -> float:
	var x := 0.0; var h := px * 1.72; var f := S.font(&"disp"); var ft := S.font(_kind); var tone := S.LIP if good else S.FOAM; var mid := h * 0.5
	for k: String in keys:
		if k == "+" or k == "/":
			var w := S.font(&"text").get_string_size("or" if k == "/" else "+", 0, -1, px).x; x += px * 0.12
			if paint: _word(S.font(&"text"), Vector2(x, mid), "or" if k == "/" else "+", px, S.FOAM)
			x += w + px * 0.42; continue
		var t := k if keys_are_pad else _cap(k); var tw := f.get_string_size(t, 0, -1, px).x; var bw := maxf(h * 0.98, tw + px * 1.05)
		if paint:
			_box.shadow_size = 0; _box.bg_color = Color(S.TROUGH, 0.62); draw_style_box(_box, Rect2(x - 1.0, 0.5, bw + 2.0, h + 3.5))
			_box.bg_color = tone; draw_style_box(_box, Rect2(x, 0, bw, h)); draw_string(f, Vector2(x + (bw - tw) * 0.5, mid + _drop(f, px)), t, 0, -1, px, S.TROUGH)
		x += bw + px * 0.32
	if text != "":
		x += px * 0.3
		if paint: _word(ft, Vector2(x, mid), text, px, S.FOAM)
		x += ft.get_string_size(text, 0, -1, px).x
	return x

var keys_are_pad := false
func _drop(f: Font, p: int) -> float: return f.get_ascent(p) * 0.5 - f.get_descent(p) * 0.5 - p * 0.035

func _word(f: Font, at: Vector2, t: String, p: int, c: Color) -> void:
	var o := at + Vector2(0, _drop(f, p))
	for i in range(halo_steps - 1, -1, -1): draw_string_outline(f, o, t, 0, -1, p, S.HALO[i][0], Color(S.TROUGH, S.HALO[i][1]))
	draw_string(f, o, t, 0, -1, p, c)
