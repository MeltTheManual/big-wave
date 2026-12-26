extends Control
## Text in the shape of a wave: the title, the loading picture and the score at the end of a heat. Capital letters, digits and the comma, at most 12 without the spaces.
const SHADER := preload("lettering.gdshader")
const ATLAS := preload("res://ui/art/lettering.png")
const EDGE := 90.0                 ## free space around the letters for the soft shade, font units
const HIGH := 1240.0               ## top of a full wave, font units

static var _info: Dictionary = {}

var text := "": set = set_text
var crest := 0.77: set = _crest
var amp := 1.0: set = _amp
var fill := 1.0: set = _fill
var word := 1.0                    ## width of the word, font units
var unit := 0.4                    ## pixels for one font unit
var _m := ShaderMaterial.new()

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE; _m.shader = SHADER; _m.set_shader_parameter(&"atlas", ATLAS); material = _m
	if _info.is_empty(): _info = JSON.parse_string(FileAccess.get_file_as_string("res://ui/art/lettering.json"))

func set_text(t: String) -> void:
	t = t.to_upper()
	if t == text: return
	text = t; var g := PackedVector4Array(); var cells: Dictionary = _info.cells; var x := -float(cells[t[0]].lsb) if t != "" and cells.has(t[0]) else 0.0; var kern: Dictionary = _info.kern
	for i in t.length():
		var ch := t[i]; var k: float = kern.get(t.substr(i, 2), 0.0)
		if ch == " ": x += float(_info.space) + k; continue
		if not cells.has(ch): continue
		var c: Dictionary = cells[ch]; g.append(Vector4(x - 60.0, c.w * 2.0, c.u * 2.0, (1.0 if c.lin else 0.0) + 2.0 * float(c.row))); x += float(c.adv) + k
	word = maxf(x, 1.0); var n := g.size(); g.resize(12); _m.set_shader_parameter(&"g", g); _m.set_shader_parameter(&"n", n); _m.set_shader_parameter(&"word", word); _m.set_shader_parameter(&"span", maxf(word, 2300.0))
	_m.set_shader_parameter(&"box", Vector4(-EDGE, HIGH + EDGE, word + 210.0 + EDGE * 2.0, HIGH + EDGE * 3.0)); queue_redraw()

func _crest(v: float) -> void: crest = v; _m.set_shader_parameter(&"crest", v)
func _amp(v: float) -> void: amp = v; _m.set_shader_parameter(&"amp", v)
func _fill(v: float) -> void: fill = v; _m.set_shader_parameter(&"fill", v)

## The first letter starts at pos.x and the letters stand on pos.y
func place(pos: Vector2, px_per_unit: float) -> void:
	unit = px_per_unit; position = pos - Vector2(EDGE, HIGH + EDGE) * unit; queue_redraw()

func _draw() -> void:
	size = Vector2(word + 210.0 + EDGE * 2.0, HIGH + EDGE * 3.0) * unit; draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
