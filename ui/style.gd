extends RefCounted
## Colours, type and small parts of the interface. The colours come from the scene: foam, trough, backlit lip, board nose, sun.
const FOAM := Color("fff6e6")
const TROUGH := Color("041b2b")
const LIP := Color("8ff0dc")
const SUN := Color("ffd06b")
const LOST := Color("ffb7a3")
const SAIRA := preload("res://ui/art/Saira.ttf")

const HALO := [[3, 0.29], [6, 0.12], [10, 0.075], [15, 0.05], [21, 0.03]]      ## width and strength: many thin steps look like one soft shadow

static var _fonts := {}

## One family with two voices: narrow and heavy for names, numbers and menus; normal width and medium weight for sentences.
static func font(kind: StringName) -> Font:
	if not _fonts.has(kind):
		var f := FontVariation.new(); f.base_font = SAIRA; var ts := TextServerManager.get_primary_interface()
		f.variation_opentype = {ts.name_to_tag("wght"): {&"text": 560, &"voice": 690}.get(kind, 800), ts.name_to_tag("wdth"): 100 if kind == &"text" or kind == &"voice" else 88}
		if kind == &"num": f.opentype_features = {ts.name_to_tag("tnum"): 1}
		_fonts[kind] = f
	return _fonts[kind]

## halo: a soft dark edge, for text that stands on bright water. steps: use only the first ones (menus have a dark shade behind them; each step costs draw calls and glyph memory)
static func label(parent: Node, px: int, kind := &"disp", color := FOAM, halo := true, steps := 0) -> Label:
	var l := Label.new(); var s := LabelSettings.new(); s.font = font(kind); s.font_size = px; s.font_color = color
	if halo:
		for i in (HALO.size() if steps == 0 else steps): s.add_stacked_outline(i); s.set_stacked_outline_size(i, HALO[i][0]); s.set_stacked_outline_color(i, Color(TROUGH, HALO[i][1]))
	l.label_settings = s; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; parent.add_child(l); return l

static func width(l: Label) -> float: return l.label_settings.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.label_settings.font_size).x

## 12480 -> 12,480
static func number(n: float) -> String:
	var s := str(absi(roundi(n))); var o := ""
	while s.length() > 3: o = "," + s.right(3) + o; s = s.left(-3)
	return ("-" if n < -0.5 else "") + s + o

static func clock(sec: float) -> String:
	var t := maxi(0, ceili(sec)); return "%d:%02d" % [t / 60, t % 60]

## First value of these names that a dictionary has
static func pick(d: Dictionary, names: Array, def: Variant = null) -> Variant:
	for n in names: if d.has(n) and d[n] != null: return d[n]
	return def
