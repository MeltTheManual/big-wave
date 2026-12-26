extends Control
## FIGHT - what he must see in the action, drawn beside the thing that it is about:
##   the TIDE line    a thin arc on the side of his wake. It fills from below like water. The lowest piece is the price of a dash. The five lights stand along it
##   attack           a ring that closes on the machine (the beam from it to him is made by action/shots.gd). When the ring meets the small circle, it shoots
##   turn now         a teal shield between him and the ball. It gets shorter while the time runs out, white = the perfect moment. Grey and broken = he turned too early
##   in the tube      the same place on his other side: how deep he is (full = BLAST), orange when the white water is near, a small dot runs up to the moment of the spit
##   target           an eye: two lids. Closed and grey = armour, open and teal = now
##   edge sign        who is out of the picture: arrow, kind and metres
const S := preload("style.gd")
const Act := preload("act.gd")
const SPAN := 0.84                     ## half of the arc, rad
const BACK := Color(0.008, 0.075, 0.115)

var act: Act
var calm := false
var easy := false
var off := false                       ## a scene like in the cinema: nothing of the fight is drawn
var him := Rect2()                     ## the surfer in the picture, logical units
var _view := Vector2(1920, 1080)
var _edge := Vector2(88, 56)
var _t := 0.0
var _c := Vector2(960, 700)            ## where his chest is, a little soft
var _r := 120.0
var _side := 1.0                       ## 1 = the arc stands on the right of him, -1 = left: the side of his wake
var _want := -1.0
var _swap := 1.0                       ## 0 = the arc is dark because it changes the side
var _tide := 40.0
var _lit := PackedFloat32Array([1, 1, 1, 1, 1])
var _pop := PackedFloat32Array([0, 0, 0, 0, 0])      ## a light that goes out or comes back
var _busy := 4.0                       ## seconds until the arc goes quiet
var _a := 0.0
var _no := 0.0                         ## the dash was not possible: the lowest piece shakes
var _gain := 0.0
var _tp := Vector2.ZERO; var _tr := 34.0; var _ta := 0.0; var _open := 0.0
var _hurt := 0.0
var _red: ColorRect
var _fresh := true
var _last_tide := 40.0
var _num: Font
var _ball := -1.0                      ## direction to the nearest ball, rad
var _spray := 0.0; var _was_spray := 0.0; var _block := 0.0; var _deep := 0.0; var _tube_a := 0.0; var _spit_full := 6.0

func build(a: Act) -> void:
	act = a; mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(PRESET_FULL_RECT); _num = S.font(&"num")
	_red = ColorRect.new(); _red.mouse_filter = MOUSE_FILTER_IGNORE; _red.set_anchors_and_offsets_preset(PRESET_FULL_RECT); var m := ShaderMaterial.new(); m.shader = preload("hurt.gdshader"); _red.material = m; _red.visible = false; add_child(_red)
	act.happened.connect(_on_event)
func layout(v: Vector2, e: Vector2) -> void: _view = v; _edge = e
func reset() -> void: _fresh = true; _busy = 4.0; _hurt = 0.0; _ta = 0.0; _no = 0.0; _a = 0.0; _red.visible = false

func _on_event(type: StringName, _d: Dictionary) -> void:
	match type:
		&"hurt": _hurt = 1.0; _busy = 5.0
		&"dash", &"light", &"lost", &"wave": _busy = 5.0
		&"kill", &"ball_back": _gain = 1.0; _busy = 4.0

func at(p: Vector3) -> Vector3:        ## x, y in logical units, z = metres before the camera
	var q: Vector3 = Sim.cam_transform.affine_inverse() * p; var f := tan(deg_to_rad(Sim.cam_fov_deg) * 0.5); var z := maxf(-q.z, 0.05); var h := _view.y * 0.5; return Vector3(_view.x * 0.5 + q.x / (z * f) * h, h - q.y / (z * f) * h, -q.z)
func _place(n: Vector3) -> Vector2: return Vector2((n.x * 0.5 + 0.5) * _view.x, (0.5 - n.y * 0.5) * _view.y)

func update(dt: float, playing: bool) -> void:
	_t += dt; var r = Sim.rider; var chest: Vector3 = r.pos + r.basis.y * (0.95 if r.sit < 0.5 else 0.55); var p := at(chest); var m := _view.y * 0.5 / (maxf(p.z, 1.5) * tan(deg_to_rad(Sim.cam_fov_deg) * 0.5))      # one metre at his place
	him = Rect2(Vector2(p.x, p.y) - Vector2(0.95, 1.15) * m, Vector2(1.9, 2.4) * m) if p.z > 1.0 else Rect2()
	# the arc
	var goal := Vector2(p.x, p.y); if _fresh or Sim.cam_cut or _c.distance_to(goal) > 420.0: _c = goal; _tide = act.tide; _last_tide = act.tide
	_c = _c.lerp(goal, 1.0 - exp(-dt * 13.0)); var far := goal - _c; if far.length() > 18.0: _c = goal - far.normalized() * 18.0
	_r = lerpf(clampf(1.42 * m, 84.0, 400.0), _r, 0.0 if _fresh else exp(-dt * 4.0))
	var way := at(chest + r.vel.normalized() * 2.0) if r.speed > 1.5 else p; var vx := (way.x - p.x) / maxf(m, 1.0)
	if absf(vx) > 0.55: _want = -signf(vx)
	if _c.x - _r < 30.0 and _want < 0.0: _want = 1.0
	elif _c.x + _r > _view.x - 30.0 and _want > 0.0: _want = -1.0
	if _fresh: _side = _want; _swap = 1.0
	_fresh = false; _swap = move_toward(_swap, 0.0 if _side != _want else 1.0, dt * 9.0); if _swap <= 0.0: _side = _want
	# what it shows
	if absf(act.tide - _last_tide) > 0.6: _busy = maxf(_busy, 2.6); _last_tide = act.tide
	if act.fighting or act.in_tube or act.lights < 5 or act.tide < Act.DASH_COST or act.surge: _busy = maxf(_busy, 1.0)
	_busy -= dt; _a = move_toward(_a, 1.0 if act.on and act.show and not off and playing and _busy > 0.0 and p.z > 1.0 and r.mode != &"wipeout" else 0.0, dt * (2.5 if act.told else (6.0 if _busy > 0.0 else 1.6)))
	_tide = lerpf(_tide, act.tide, 1.0 - exp(-dt * 12.0)); _no = maxf(0.0, _no - dt * 2.6); _gain = maxf(0.0, _gain - dt * 2.4); _hurt = maxf(0.0, _hurt - dt * 2.0)
	for i in 5: var w := 1.0 if i < act.lights else 0.0; if signf(w - _lit[i]) != 0.0 and _pop[i] <= 0.0 and absf(w - _lit[i]) > 0.95: _pop[i] = 1.0
	for i in 5: _lit[i] = move_toward(_lit[i], 1.0 if i < act.lights else 0.0, dt * 4.0); _pop[i] = maxf(0.0, _pop[i] - dt * 1.8)
	if act.on and act.show and playing and InputMap.has_action(&"dash") and Input.is_action_just_pressed(&"dash") and (act.tide < Act.DASH_COST or act.dash_wait > 0.05) and act.dash_on <= 0.0: _no = 1.0; _busy = 3.0
	# turn now: the way to the ball that is nearest
	_spray = act.spray; _block = move_toward(_block, 1.0 if act.blocked > 0.0 else 0.0, dt * 8.0); if _spray > 0.0: _find_ball()
	_deep = lerpf(_deep, clampf(act.tube_depth, 0.0, 1.0), 1.0 - exp(-dt * 8.0)); _tube_a = move_toward(_tube_a, 1.0 if act.on and act.show_tube and not off and playing and p.z > 1.0 else 0.0, dt * 5.0); if act.spit_in < 0.0: _spit_full = 3.0
	else: _spit_full = maxf(_spit_full, act.spit_in)
	_red.visible = _hurt > 0.0; if _red.visible: (_red.material as ShaderMaterial).set_shader_parameter(&"k", _hurt * _hurt * (0.62 if not calm else 0.35))
	# the target: the eye glides from one machine to the next
	var e = act.target
	if e and act.on:
		var q := _place(e.ndc); var s := clampf(1.35 * _view.y * 0.5 / (maxf(e.ndc.z, 4.0) * tan(deg_to_rad(Sim.cam_fov_deg) * 0.5)) * (1.0 if e.kind == &"gull" else 1.5), 26.0, 96.0); _tp = q if _ta <= 0.01 else _tp.lerp(q, 1.0 - exp(-dt * 26.0)); _tr = lerpf(_tr, s, 1.0 - exp(-dt * 14.0)); _open = move_toward(_open, 1.0 if e.open() else 0.0, dt * 9.0)
	_ta = move_toward(_ta, 1.0 if e and act.on and playing else 0.0, dt * 8.0); visible = act.on; queue_redraw()

func _draw() -> void:
	if not act.on or off: return
	_offer(); for e in act.enemies: _enemy(e)
	_target(); if _a > 0.01: _arc()
	if _tube_a > 0.01: _tube()
	_shield()

## A slow light that comes and goes. With reduced motion it stands still
func _beat(speed: float) -> float: return 0.75 if calm else 0.5 + 0.5 * sin(_t * speed)

# ---------------------------------------------------------------- TIDE and lights
## A place on the arc: q 0 = lowest end, 1 = top. out = more outside
func _on_arc(q: float, out := 0.0, side := 0.0) -> Vector2:
	if side == 0.0: side = _side
	var a := (0.0 if side > 0.0 else PI) + side * lerpf(SPAN, -SPAN, q); return _c + Vector2.from_angle(a) * (_r + out + _r * 0.05 * smoothstep(0.75, 1.0, q))
func _line(q0: float, q1: float, col: Color, w: float, out := 0.0, side := 0.0) -> void:
	if q1 - q0 < 0.004: return
	var n := maxi(3, ceili((q1 - q0) * 26.0)); var l := PackedVector2Array(); for i in n: l.append(_on_arc(lerpf(q0, q1, i / float(n - 1)), out, side))
	draw_polyline(l, col, w, true)
func _arc() -> void:
	var a := _a * _swap; var cost := Act.DASH_COST / 100.0; var q := clampf(_tide / 100.0, 0.0, 1.0); var shake := 0.0 if calm else sin(_t * 46.0) * 5.0 * _no * _no
	_line(-0.02, 1.02, Color(BACK, 0.46 * a), 13.0); _line(cost + 0.018, 1.0, Color(S.FOAM, 0.26 * a), 3.0)
	# the price of a dash: its own piece. Bright = ready, a rising light = it loads, orange = not enough TIDE
	var poor := act.tide < Act.DASH_COST; var beat := _beat(8.0); var piece := Act.HELP if act.ready_dash else (Act.HURT if poor else Color(0.55, 0.68, 0.72)); if _no > 0.0: piece = piece.lerp(Act.HURT_HOT, _no)
	_line(0.0, cost - 0.018, Color(piece, (0.34 if not act.ready_dash else 0.30) * a), 5.0, shake)
	var fill := minf(q, cost - 0.018); if act.dash_wait > 0.0: fill = minf(fill, (cost - 0.018) * (1.0 - act.dash_wait))
	_line(0.0, fill, Color(piece, (1.0 if not poor else 0.65 + 0.35 * beat) * a), 6.5, shake)
	# the rest of the water. It gets whiter the more there is; a full line shimmers
	var hot := Act.HELP.lerp(Act.HELP_HOT, smoothstep(0.45, 1.0, q)); if q > cost + 0.02:
		_line(cost + 0.018, q, Color(hot, a), 6.5)
		if _gain > 0.0: _line(cost + 0.018, q, Color(1, 1, 1, 0.65 * _gain * a), 9.0)
		var tip := _on_arc(q); draw_circle(tip, 7.0 + 2.0 * _gain, Color(Act.HELP, 0.35 * a), true, -1.0, true); draw_circle(tip, 4.6, Color(Act.HELP_HOT, a), true, -1.0, true)
	if act.surge:
		var f := fposmod(_t * 0.9, 1.3) - 0.15; if not calm: _line(maxf(f - 0.14, 0.0), clampf(f, 0.0, 1.0), Color(1, 1, 1, 0.95 * a), 9.0)
		_line(0.0, 1.0, Color(Act.HELP_HOT, (0.22 + 0.16 * beat) * a), 15.0)
	# the lights of his glove
	for i in 5:
		var p := _on_arc(0.5 + (i - 2) * 0.125, 23.0); var on := _lit[i]; var last := act.lights == 1 and i == 0; if i == act.lights and act.light_next > 0.02: draw_arc(p, 6.6, -PI * 0.5, -PI * 0.5 + TAU * act.light_next, 24, Color(Act.HELP, a), 3.2, true)
		var col := Act.HELP_HOT if not last else Act.HURT.lerp(Act.HELP_HOT, 0.3 + 0.4 * beat)
		draw_circle(p, 8.4, Color(BACK, 0.55 * a), true, -1.0, true); if on < 0.99: draw_arc(p, 5.2, 0.0, TAU, 20, Color(S.FOAM, 0.42 * a * (1.0 - on)), 1.6, true)
		if on > 0.01: draw_circle(p, 5.6 * (0.4 + 0.6 * on), Color(col, a * on), true, -1.0, true)
		if _pop[i] > 0.0: draw_arc(p, 11.0 if calm else 6.0 + 20.0 * (1.0 - _pop[i]), 0.0, TAU, 28, Color(Act.HURT if i >= act.lights else Act.HELP, _pop[i] * a), 3.0, true)

# ---------------------------------------------------------------- machines
func _enemy(e) -> void:
	if e.dead: return
	var w: float = e.warning(); var n: Vector3 = e.ndc; var out: bool = n.z < 1.0 or absf(n.x) > 0.97 or absf(n.y) > 0.97
	if out: _edge_sign(e, w); return
	if w <= 0.02 or not e.attacking(): return
	var p := _place(n); var k := 0.45 + 0.55 * w; var col := Act.HURT.lerp(Act.HURT_HOT, smoothstep(0.6, 1.0, w)); var small := clampf(560.0 / maxf(n.z, 6.0), 15.0, 34.0); var r := small + 62.0 * (1.0 - w)
	draw_arc(p, r, 0.0, TAU, 56, Color(BACK, 0.42 * k), 8.0, true); draw_arc(p, r, 0.0, TAU, 56, Color(col, k), 4.0, true); draw_arc(p, small, 0.0, TAU, 36, Color(col, 0.55 * k), 2.0, true)

func _find_ball() -> void:
	var shots: Variant = act.A.get(&"shots"); var chest: Variant = act.A.get(&"chest_rel"); if shots == null or not &"balls" in shots or not chest is Vector3: return
	var best := 1e9; var anchor: Vector3 = act.A.get(&"anchor")
	for b in shots.balls:
		if not b.on: continue
		var gap: Vector3 = (chest as Vector3) - b.rel; if b.vel.dot(gap) <= 0.0 or gap.length() > best: continue
		best = gap.length(); var q := at(anchor + b.rel); if q.z > 0.5: var d := Vector2(q.x, q.y) - _c; if d.length() > 12.0: _ball = d.angle()

## The answer to a ball: TURN NOW
func _shield() -> void:
	if _spray > 0.0:
		var hot := act.perfect; var half := lerpf(0.10, 0.62, _spray); var r := _r + 6.0 + 26.0 * _spray; var col := Color.WHITE if hot else Act.HELP; var w := 11.0 if hot else 7.5
		draw_arc(_c, r, _ball - half - 0.05, _ball + half + 0.05, 30, Color(BACK, 0.5), w + 7.0, true); draw_arc(_c, r, _ball - half, _ball + half, 30, col, w, true)
		for s: float in [-1.0, 1.0]:      # two small arrows show the turn, one to each side
			var a := _ball + s * (half + 0.17); var p := _c + Vector2.from_angle(a) * r; var u := Vector2.from_angle(a + s * PI * 0.5); var n := Vector2(-u.y, u.x); var l := PackedVector2Array([p - u * 7.0 + n * 11.0, p + u * 7.0, p - u * 7.0 - n * 11.0]); draw_polyline(l, Color(BACK, 0.5), 10.0, true); draw_polyline(l, col, 5.0, true)
	elif _block > 0.02:
		for i in 4: var a := _ball - 0.45 + 0.24 * i; draw_arc(_c, _r + 12.0, a, a + 0.12, 6, Color(0.72, 0.78, 0.80, 0.75 * _block), 4.0, true)

## In the tube: deep pays, and deep is near the white water
func _tube() -> void:
	var a := _tube_a; var s := -_side; var full := _deep > 0.985; var risk := clampf(act.tube_danger, 0.0, 1.0); var beat := _beat((9.0 + 9.0 * risk)); var col := Act.HELP.lerp(Act.HELP_HOT, 0.8 if full else 0.0).lerp(Act.HURT, smoothstep(0.45, 1.0, risk) * (0.55 + 0.45 * beat))
	_line(-0.02, 1.02, Color(BACK, 0.46 * a), 12.0, 0.0, s); _line(0.0, 1.0, Color(S.FOAM, 0.24 * a), 3.0, 0.0, s); _line(0.0, _deep, Color(col, a), 6.5 if not full else 9.0, 0.0, s)
	if act.spit_in >= 0.0: var q := 1.0 - clampf(act.spit_in / _spit_full, 0.0, 1.0); var p := _on_arc(q, 17.0, s); draw_circle(p, 7.0, Color(BACK, 0.5 * a), true, -1.0, true); draw_circle(p, 4.4, Color(S.SUN, a), true, -1.0, true); draw_circle(_on_arc(1.0, 17.0, s), 7.0, Color(S.SUN, 0.8 * a), false, 2.0, true)

func _target() -> void:
	if _ta <= 0.01: return
	var o := _open; var col := Color(0.70, 0.80, 0.84).lerp(Act.HELP, o); var al := lerpf(0.72, 1.0, o) * _ta; var x := _tr * 1.35; var up := _tr * lerpf(0.52, 1.02, o)
	for s: float in [-1.0, 1.0]:      # the two lids, open in the middle so that the machine stays clear
		for h: float in [-1.0, 1.0]:
			var l := PackedVector2Array(); for i in 9: var q := lerpf(1.0, 0.30, i / 8.0); l.append(_tp + Vector2(h * x * q, s * up * pow(1.0 - q * q, 0.8)))
			draw_polyline(l, Color(BACK, 0.42 * al), 7.0 if o > 0.5 else 5.5, true); draw_polyline(l, Color(col, al), lerpf(2.4, 4.4, o), true)
	var e = act.target
	if e and e.get(&"heavy") == true:     # shots do nothing to this one: only the wave breaks it
		var b := _tp + Vector2(0.0, up + 20.0); var l := PackedVector2Array(); for i in 13: var q := i / 12.0; l.append(b + Vector2(lerpf(-20.0, 20.0, q), -13.0 * exp(-pow((q - 0.62) * 3.4, 2.0)) + 5.0))
		draw_polyline(l, Color(BACK, 0.6 * _ta), 8.0, true); draw_polyline(l, Color(Act.HELP, _ta), 3.6, true)
	elif e and e.life < e.most: var q: float = clampf(e.life / e.most, 0.0, 1.0); var b := _tp + Vector2(-26.0, up + 13.0); draw_line(b, b + Vector2(52, 0), Color(BACK, 0.6 * _ta), 7.0); draw_line(b, b + Vector2(52.0 * q, 0), Color(col, al), 3.5)

## Who is out of the picture: an arrow at the edge, the shape of the machine and how far it is
func _edge_sign(e, w: float) -> void:
	if e.dist > 60.0 and w < 0.2: return
	var n: Vector3 = e.ndc; var d := Vector2(n.x, -n.y) * signf(n.z); if n.z < 1.0: d = Vector2(signf(d.x) if d.x != 0.0 else 1.0, clampf(d.y, -0.4, 0.4))
	d /= maxf(maxf(absf(d.x), absf(d.y)), 0.001); var half := _view * 0.5 - Vector2(74.0, 96.0); var p := _view * 0.5 + d * half; var u := (d * half).normalized(); var s := Vector2(-u.y, u.x); var hot := clampf(w * 1.2, 0.0, 1.0); var beat := _beat(20.0); var col := Act.HURT.lerp(Act.HURT_HOT, hot * beat); var al := 0.72 + 0.28 * hot; var r := 31.0 + 4.0 * hot * beat
	draw_circle(p, r, Color(BACK, 0.80 * al), true, -1.0, true); draw_arc(p, r, 0.0, TAU, 44, Color(col, al), 2.6 + 1.6 * hot, true); _shape(PackedVector2Array([p + u * (r + 19.0), p + u * (r + 4.0) + s * 11.0, p + u * (r + 4.0) - s * 11.0]), Color(col, al))
	_sign(e.kind, p, Color(S.FOAM, al)); var t := "%d m" % int(roundf(e.dist)); var tw := _num.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x; var q := p + Vector2(clampf(-tw * 0.5, 14.0 - p.x, _view.x - 14.0 - p.x - tw), r + 24.0 if p.y < _view.y * 0.8 else -r - 12.0)
	draw_string_outline(_num, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 8, Color(BACK, 0.55 * al)); draw_string(_num, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(S.FOAM, al))
## A filled shape with a smooth edge
func _shape(l: PackedVector2Array, c: Color) -> void: draw_colored_polygon(l, c); l.append(l[0]); draw_polyline(l, c, 1.6, true)
func _sign(kind: StringName, p: Vector2, c: Color) -> void:
	match kind:
		&"gull": draw_polyline(PackedVector2Array([p + Vector2(-19, 3), p + Vector2(-9, -7), p + Vector2(0, 2), p + Vector2(9, -7), p + Vector2(19, 3)]), c, 4.2, true); draw_circle(p + Vector2(0, 3), 3.6, c, true, -1.0, true)
		&"rider": _shape(PackedVector2Array([p + Vector2(-17, 3), p + Vector2(-13, 11), p + Vector2(10, 11), p + Vector2(20, 1), p + Vector2(4, 2), p + Vector2(-2, -3), p + Vector2(-11, -3)]), c); draw_circle(p + Vector2(-5, -11), 4.6, c, true, -1.0, true)
		_: _shape(PackedVector2Array([p + Vector2(-21, 0), p + Vector2(-16, 11), p + Vector2(15, 11), p + Vector2(22, 0)]), c); draw_rect(Rect2(p + Vector2(-9, -9), Vector2(14, 8)), c); draw_line(p + Vector2(3, -6), p + Vector2(17, -10), c, 3.0, true)

# ---------------------------------------------------------------- the lip reaches out: arrows on the wall, up to it
func _offer() -> void:
	if act.offer <= 0.0 or Sim.native == null or not Sim.has_method(&"face_point"): return
	for i in 3:
		var p0: Dictionary = Sim.call(&"face_point", 3.0 + 2.6 * i, 0.50); var p1: Dictionary = Sim.call(&"face_point", 3.0 + 2.6 * i, 0.80); if p0.is_empty() or p1.is_empty(): continue
		for j in 3:
			var f := fposmod((0.17 if calm else _t * 1.1) + j / 3.0 + i * 0.12, 1.0); var a: Vector3 = (p0.pos as Vector3).lerp(p1.pos, f) + p0.normal * 0.15; var n := at(a); if n.z < 2.0: continue
			var m := at((p0.pos as Vector3).lerp(p1.pos, f + 0.12) + (p0.normal as Vector3) * 0.15); var q := Vector2(n.x, n.y); var u := (Vector2(m.x, m.y) - q).normalized(); var s := Vector2(-u.y, u.x); var z := clampf(130.0 / n.z, 7.0, 21.0); var al := sin(f * PI) * minf(1.0, act.offer * 2.0); var l := PackedVector2Array([q - u * z * 0.6 + s * z, q + u * z * 0.4, q - u * z * 0.6 - s * z])
			draw_polyline(l, Color(BACK, 0.45 * al), 8.0, true); draw_polyline(l, Color(Act.HELP_HOT, al), 4.2, true)
