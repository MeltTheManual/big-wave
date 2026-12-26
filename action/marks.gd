extends CanvasLayer
## MARKS - what he must see in the fight: TIDE, lights, the target, warnings, who is outside of the picture, and one short text. A test design: the ui helper makes the final one.
const T := preload("tune.gd")
const S := preload("res://ui/style.gd")
var A
var board: Control
var text: Label
var sub: Label
var red: ColorRect
var _t := 0.0
var _word := 0.0
var _queue: Array = []
var _long := 1.0
var _hurt := 0.0
var _shake := 0.0
var _bar := 40.0
var _lit := PackedFloat32Array([1, 1, 1, 1, 1])
var _k := 1.0
var _view := Vector2(1920, 1080)
var _tp := Vector2.ZERO                ## the target mark glides from one machine to the next
var _tr := 40.0
var _ta := 0.0
var tip: Label
var _tip_on := 0.0

func build(a) -> void:
	A = a; layer = 2; red = ColorRect.new(); red.mouse_filter = Control.MOUSE_FILTER_IGNORE; red.set_anchors_preset(Control.PRESET_FULL_RECT); var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = "shader_type canvas_item; uniform float k = 0.0; void fragment() { vec2 q = abs(UV - 0.5) * 2.0; float d = pow(q.x, 9.0) + pow(q.y, 9.0); COLOR = vec4(1.0, 0.27, 0.06, clamp(d, 0.0, 1.0) * k); }"; red.material = m; red.visible = false; add_child(red)
	board = Control.new(); board.mouse_filter = Control.MOUSE_FILTER_IGNORE; board.set_anchors_preset(Control.PRESET_FULL_RECT); board.draw.connect(_draw); add_child(board)
	text = S.label(board, 40); text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; text.modulate.a = 0.0; sub = S.label(board, 24, &"text"); sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; sub.modulate.a = 0.0; tip = S.label(board, 26, &"text"); tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tip.modulate.a = 0.0

func word(t: String, tone: StringName, sec: float, later := false) -> void:
	if t == "": return
	var c: Color = {&"help": T.HELP, &"hurt": T.HURT}.get(tone, Color.WHITE)
	if later and _word > 0.0: _queue.append([t, tone, sec]); return   # news of the director wait until the praise is read
	text.text = t; text.label_settings.font_color = c.lerp(Color.WHITE, 0.35); _word = sec; _long = 0.0; sub.text = ""
func finished(d: Dictionary) -> void:
	word("%s     %s" % [d.rank, d.reason], &"help", 9999.0); sub.text = "%d s   %d hits   %d of %d with style   %d perfect        Shoot = play again" % [int(d.seconds), d.hits, d.style, d.kills, d.perfect]
## All letters once, so that no text costs time in the ride.
func warm() -> void: word("ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz 0123456789 :,.+", &"help", 1.0); sub.text = text.text; tip.text = text.text; tip.modulate.a = 0.01
func clear_word() -> void: _word = 0.0; _queue.clear(); sub.text = ""
func hurt() -> void: _hurt = 1.0
func shake_bar() -> void: _shake = 1.0

func update(dt: float) -> void:
	_t += dt; _word -= dt; _long += dt; if _word < -0.1 and _queue.size(): var q: Array = _queue.pop_front(); word(q[0], q[1], q[2])
	_hurt = maxf(0.0, _hurt - dt * 2.2); _shake = maxf(0.0, _shake - dt * 3.0); var v := board.size; if v.y < 10.0: return
	_view = v; _k = v.y / 1080.0; red.visible = _hurt > 0.0; if red.visible: (red.material as ShaderMaterial).set_shader_parameter(&"k", _hurt * _hurt * 0.55)
	var a := clampf(minf(_long / 0.12, _word / 0.35), 0.0, 1.0); text.modulate.a = a; sub.modulate.a = a if sub.text != "" else 0.0; text.size = Vector2(v.x, 60); text.position = Vector2(0, v.y * 0.13); text.pivot_offset = text.size * 0.5; text.scale = Vector2.ONE * maxf(_k, 0.72) * (1.0 + 0.16 * exp(-_long * 14.0)); sub.size = Vector2(v.x, 36); sub.position = Vector2(0, v.y * 0.13 + 54.0 * maxf(_k, 0.72)); sub.pivot_offset = sub.size * 0.5; sub.scale = Vector2.ONE * maxf(_k, 0.72)
	var say: String = A._tip; if say != "" and tip.text != say and tip.modulate.a <= 0.01: tip.text = say
	tip.modulate.a = move_toward(tip.modulate.a, 1.0 if say != "" and say == tip.text else 0.0, dt * 6.0); tip.size = Vector2(v.x, 36); tip.position = Vector2(0, v.y * 0.20); tip.pivot_offset = tip.size * 0.5; tip.scale = Vector2.ONE * maxf(_k, 0.72)
	_bar = lerpf(_bar, A.tide, 1.0 - exp(-dt * 12.0)); for i in 5: _lit[i] = move_toward(_lit[i], 1.0 if i < A.lights else 0.0, dt * 4.0)
	var e = A.target
	if e: var p := _at(e.ndc); var r := clampf(1.5 * v.y / (maxf(e.ndc.z, 4.0) * tan(deg_to_rad(Sim.cam_fov_deg) * 0.5)) * 0.62, 20.0 * _k, 90.0 * _k); _tp = p if _ta <= 0.01 else _tp.lerp(p, 1.0 - exp(-dt * 26.0)); _tr = lerpf(_tr, r, 1.0 - exp(-dt * 14.0))
	_ta = move_toward(_ta, 1.0 if e else 0.0, dt * 8.0); board.queue_redraw()

func _at(n: Vector3) -> Vector2: return Vector2((n.x * 0.5 + 0.5) * _view.x, (0.5 - n.y * 0.5) * _view.y)

func _draw() -> void:
	var c := board; var k := _k
	# machines: a ring that closes on the one that attacks, a sign at the edge for the one outside
	for e in A.enemies:
		var w: float = e.warning(); var out: bool = e.ndc.z < 1.0 or absf(e.ndc.x) > 0.97 or absf(e.ndc.y) > 0.97
		if out:
			if not A.on_wave or (e.dist > 32.0 and w < 0.3): continue
			var d := Vector2(e.ndc.x, -e.ndc.y) * signf(e.ndc.z); if e.ndc.z < 1.0: d = Vector2(signf(d.x) if d.x != 0.0 else 1.0, 0.35)
			d = d / maxf(absf(d.x), absf(d.y)); var p := _view * 0.5 + d * (_view * 0.5 - Vector2.ONE * 46.0 * k); var u := d.normalized(); var s := Vector2(-u.y, u.x); var z := (15.0 + 9.0 * w * (0.6 + 0.4 * sin(_t * 22.0))) * k; var h := Color(T.HURT, 0.55 + 0.45 * w)
			c.draw_colored_polygon(PackedVector2Array([p + u * z * 1.3, p - u * z * 0.5 + s * z, p - u * z * 0.5 - s * z]), Color(0.02, 0.08, 0.12, 0.5)); c.draw_colored_polygon(PackedVector2Array([p + u * z, p - u * z * 0.3 + s * z * 0.7, p - u * z * 0.3 - s * z * 0.7]), h)
		elif w > 0.3 and e.attacking():
			var p := _at(e.ndc); var r := (22.0 + 60.0 * (1.0 - w)) * k; c.draw_arc(p, r, 0, TAU, 40, Color(0.05, 0.02, 0.0, 0.45), 6.0 * k, true); c.draw_arc(p, r, 0, TAU, 40, T.HURT_HOT if w > 0.7 else T.HURT, 3.5 * k, true)
	# the lip reaches out: arrows on the wall, up to it
	if A.offer > 0.0 and Sim.native:
		for i in 3:
			var p0: Dictionary = Sim.face_point(3.0 + 2.6 * i, 0.50); var p1: Dictionary = Sim.face_point(3.0 + 2.6 * i, 0.80); if p0.is_empty() or p1.is_empty(): continue
			for j in 3:
				var f := fposmod(_t * 1.1 + j / 3.0 + i * 0.12, 1.0); var n: Vector3 = A.project((p0.pos as Vector3).lerp(p1.pos, f) + p0.normal * 0.15); if n.z < 2.0: continue
				var q := _at(n); var n2: Vector3 = A.project((p0.pos as Vector3).lerp(p1.pos, f + 0.12) + p0.normal * 0.15); var u := (_at(n2) - q).normalized(); var s := Vector2(-u.y, u.x); var z := clampf(130.0 / n.z, 6.0, 20.0) * k; var al := sin(f * PI) * minf(1.0, A.offer * 2.0)
				c.draw_polyline(PackedVector2Array([q - u * z * 0.6 + s * z, q + u * z * 0.4, q - u * z * 0.6 - s * z]), Color(0.0, 0.1, 0.12, 0.45 * al), 8.0 * k, true); c.draw_polyline(PackedVector2Array([q - u * z * 0.6 + s * z, q + u * z * 0.4, q - u * z * 0.6 - s * z]), Color(T.HELP_HOT, al), 4.0 * k, true)
	# target: four corners and its life
	if _ta > 0.01:
		var r := _tr; var is_open: bool = A.target != null and A.target.open(); var col := Color(T.HELP if is_open else Color(0.62, 0.72, 0.76), (1.0 if is_open else 0.7) * _ta)   # grey = its eye is closed, bright = now
		for i in 4: var a := PI * 0.25 + i * PI * 0.5; c.draw_arc(_tp, r, a - 0.34, a + 0.34, 8, Color(0.0, 0.1, 0.13, 0.5 * _ta), 6.0 * k, true); c.draw_arc(_tp, r, a - 0.34, a + 0.34, 8, col, (4.5 if is_open else 2.5) * k, true)
		if A.target and A.target.life < A.target.most: var q: float = A.target.life / A.target.most; var b := _tp + Vector2(-26, r / k + 9.0) * Vector2(k, k); c.draw_rect(Rect2(b, Vector2(52, 5) * k), Color(0, 0.05, 0.08, 0.6)); c.draw_rect(Rect2(b, Vector2(52.0 * q, 5) * k), T.HELP)
	# TIDE and lights, low on the left
	var o := Vector2(88, 1080.0 - 92.0) * k + Vector2(6.0 * sin(_t * 50.0) * _shake * k, 0); o.y = _view.y - 92.0 * k; var wide := 380.0 * k; var low: bool = A.tide < T.DASH_COST
	c.draw_rect(Rect2(o - Vector2(4, 4) * k, Vector2(wide + 8.0 * k, 24.0 * k)), Color(0.0, 0.06, 0.09, 0.62)); var fill: Color = T.HELP if not low else T.HELP.lerp(T.HURT, 0.75 + 0.25 * sin(_t * 9.0)); c.draw_rect(Rect2(o, Vector2(wide * _bar / 100.0, 16.0 * k)), fill); c.draw_rect(Rect2(o + Vector2(wide * T.DASH_COST / 100.0 - 1.0 * k, 0), Vector2(2.0 * k, 16.0 * k)), Color(0, 0.06, 0.09, 0.8))
	c.draw_rect(Rect2(o + Vector2(wide * T.STRONG / 100.0 - 1.0 * k, -4.0 * k), Vector2(2.0 * k, 24.0 * k)), Color(1, 1, 1, 0.9)); if A.tide >= T.STRONG: c.draw_rect(Rect2(o + Vector2(wide * T.STRONG / 100.0, 0), Vector2(wide * (_bar - T.STRONG) / 100.0, 16.0 * k)), T.HELP_HOT)
	if A.spray_window > 0.0 or A.dash_t > 0.0: c.draw_rect(Rect2(o - Vector2(4, 4) * k, Vector2(wide + 8.0 * k, 24.0 * k)), Color(1, 1, 1, 0.8), false, 2.0 * k)
	c.draw_rect(Rect2(o + Vector2(0, 22.0 * k), Vector2(wide * T.DASH_COST / 100.0 * A.dash_ready, 5.0 * k)), T.HELP_HOT if A.dash_ready >= 1.0 and A.tide >= T.DASH_COST else Color(0.5, 0.6, 0.65)); if A.surge_ready: c.draw_rect(Rect2(o - Vector2(7, 7) * k, Vector2(wide + 14.0 * k, 30.0 * k)), Color(T.HELP_HOT, 0.6 + 0.4 * sin(_t * 8.0)), false, 4.0 * k)
	for i in 5: var p := o + Vector2(13.0 + 34.0 * i, -26.0) * k; c.draw_circle(p, 12.0 * k, Color(0.0, 0.06, 0.09, 0.62)); c.draw_circle(p, 9.0 * k * (0.45 + 0.55 * _lit[i]), T.HELP_HOT.lerp(Color(0.25, 0.3, 0.33), 1.0 - _lit[i]))
	c.draw_string(S.font(&"disp"), o + Vector2(wide + 14.0 * k, 16.0 * k), "TIDE", HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * k), Color(1, 1, 1, 0.9))
