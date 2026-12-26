extends RefCounted
## ACT - the effects of the fight for fx.gd. All flight is worked out on the graphics card: here are only short records (one per event) and the place of each shot.
const RECS := 96          ## as in act.gdshader
const PER := 28
const LINES := 260
const SLOTS := 26         ## 14 shots, 8 balls and some that still fall
const TAIL := 40          ## as PER in shot.gdshader
var F                                      ## fx.gd
var dash_on := false
var _act: MultiMeshInstance3D
var _shot: MultiMeshInstance3D
var _wall: MultiMeshInstance3D
var _img: Image
var _tex: ImageTexture
var _simg: Image
var _stex: ImageTexture
var _wimg: Image
var _wtex: ImageTexture
var _head := 0
var _dirty := false
var _until := 0.0
var _shot_until := 0.0
var _wall_until := 0.0
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _kind := PackedFloat32Array()
var _born := PackedFloat32Array()
var _end := PackedFloat32Array()           ## time at which it ends by itself
var _gone := PackedFloat32Array()          ## 0 = it flies, else the time of its end
var _gen := PackedInt32Array()
var _fed := PackedByteArray()
var _next := 0
var _sdirty := false
var _dash := 0.0
var _col := 0
var _s := 0.0
var _last := Vector3.ZERO
var _foam := 0.0
var _smoke_dt := 1.0 / 60.0

func build(f) -> void:
	F = f; _img = Image.create_empty(RECS, 5, false, Image.FORMAT_RGBAF); _tex = ImageTexture.create_from_image(_img); _simg = Image.create_empty(SLOTS, 3, false, Image.FORMAT_RGBAF); _stex = ImageTexture.create_from_image(_simg); _wimg = Image.create_empty(64, 4, false, Image.FORMAT_RGBAF); _wtex = ImageTexture.create_from_image(_wimg)
	var quad: ArrayMesh = F._grid(2, 2, -1.0, 1.0)
	_wall = F._add("sheet", F._grid(62, 14, 0.0, 61.0), 7); _act = F._add("act", quad, 8); _shot = F._add("shot", quad, 9); _wall.name = "Fx7wall"
	F._mat(_wall).set_shader_parameter(&"hist", _wtex); F._mat(_wall).set_shader_parameter(&"dash", true); F._mat(_wall).set_shader_parameter(&"layers", 2)
	F._mat(_act).set_shader_parameter(&"rec", _tex); F._mat(_act).set_shader_parameter(&"mist_p", load("res://fx/tex/mist_p.png")); F._mat(_act).set_shader_parameter(&"mist_n", load("res://fx/tex/mist_n.png")); F._mat(_shot).set_shader_parameter(&"slot", _stex)
	_wall.multimesh.instance_count = 4; _act.multimesh.instance_count = RECS * PER + LINES; _shot.multimesh.instance_count = SLOTS * TAIL
	for m: MultiMeshInstance3D in [_wall, _act, _shot]: F._identity(m.multimesh); m.visible = false
	_pos.resize(SLOTS); _vel.resize(SLOTS); _kind.resize(SLOTS); _born.resize(SLOTS); _end.resize(SLOTS); _gone.resize(SLOTS); _gen.resize(SLOTS); _fed.resize(SLOTS)
	for i in SLOTS: _gone[i] = -1.0

func clear() -> void:
	_img.fill(Color(0, 0, 0, -1e4)); _simg.fill(Color(0, 0, 0, 0)); _wimg.fill(Color(0, 0, 0, 0)); for i in RECS: _img.set_pixel(i, 1, Color(0, 0, 0, 0))
	for i in 64: _wimg.set_pixel(i, 0, Color(0, -5000, 0, -1e4))
	for i in SLOTS: _gone[i] = -1.0
	_dirty = true; _sdirty = true; _until = 0.0; _shot_until = 0.0; _wall_until = 0.0; _dash = 0.0; _last = Vector3.ZERO; _wtex.update(_wimg)

func warm(p: Vector3) -> void:
	sparks(p, Vector3.UP, 1.0); tide_hit(p, Vector3.UP, true); ring_light(p); _put(p, Vector3.UP, 1.0, Vector3.ZERO, 0.3, 3, 0.2, 0.5, 1.0); slot_new(p, Vector3.RIGHT, 1.0, 1.0, 0.2); slot_new(p + Vector3.UP, Vector3.RIGHT, 2.0, 1.0, 0.2); _wall_until = F._t + 0.2; _dash = 0.5; spray_blade(0.5, Vector3.RIGHT)

## One record. kind: 0 sparks, 1 flash, 2 ring, 3 smoke, 4 teal drops, 5 lights that come together. For 1 and 2 spread is the colour: 0 teal, 1 orange.
func _put(p: Vector3, v: Vector3, life: float, carry: Vector3, spread: float, kind: int, share: float, size: float, strength: float, normal := Vector3.ZERO, late := 0.0) -> void:
	var i := _head; _head = (_head + 1) % RECS; var m := _img; m.set_pixel(i, 0, Color(p.x, p.y, p.z, F._t + late)); m.set_pixel(i, 1, Color(v.x, v.y, v.z, life)); m.set_pixel(i, 2, Color(carry.x, carry.y, carry.z, spread)); m.set_pixel(i, 3, Color(kind, share, size, F._r())); m.set_pixel(i, 4, Color(normal.x, normal.y, normal.z, strength)); _dirty = true; _until = maxf(_until, F._t + late + life)

## Machines fly beside him, so an effect in the air goes on with most of his speed
func _along(k := 0.85) -> Vector3: var v: Vector3 = Sim.rider.vel; return Vector3(v.x, 0.0, v.z) * k

## Height of the water under p: in a tube the floor, not the roof
func floor_at(p: Vector3) -> float:
	if Sim.native == null: return -99.0
	var c: PackedVector2Array = Sim.native.column(p.x, p.z); return c[c.size() - 1].x if c.size() else 0.0

func _rest(p: Vector3) -> Vector2:
	if Sim.native:
		var c: PackedVector2Array = Sim.native.column(p.x, p.z); var best := Vector2(p.x, p.z); var d := 1e9
		for q in c: if absf(q.x - p.y) < d: d = absf(q.x - p.y); best.y = q.y
		return best
	return Vector2(p.x, p.z)

# ------------------------------------------------------------ shots and balls
func slot_new(p: Vector3, v: Vector3, kind: float, _k: float, life: float) -> int:
	var i := _next
	for n in SLOTS: # a free place, else the oldest
		var j := (_next + n) % SLOTS
		if _gone[j] < 0.0 or (_gone[j] > 0.0 and F._t - _gone[j] > 0.5): i = j; break
	_next = (i + 1) % SLOTS; _pos[i] = p; _vel[i] = v; _kind[i] = kind; _born[i] = F._t; _end[i] = F._t + life; _gone[i] = 0.0; _gen[i] += 1; _fed[i] = 1; _write(i); _simg.set_pixel(i, 2, Color(kind, F._r(), 1.0, 0.0)); _shot_until = maxf(_shot_until, F._t + life + 0.5); return i + _gen[i] * SLOTS
func _ok(id: int) -> int: var i := posmod(id, SLOTS); return i if id >= 0 and _gen[i] == id / SLOTS and _gone[i] == 0.0 else -1
func slot_move(id: int, p: Vector3, v: Vector3) -> void:
	var i := _ok(id); if i < 0: return
	_pos[i] = p; _vel[i] = v; _fed[i] = 1; _end[i] = F._t + 0.25; _shot_until = maxf(_shot_until, F._t + 0.8); _write(i)
func slot_end(id: int) -> void: var i := _ok(id); if i >= 0: _gone[i] = F._t; _shot_until = maxf(_shot_until, F._t + 0.5); _write(i)
func _write(i: int) -> void: var p := _pos[i]; var v := _vel[i]; _simg.set_pixel(i, 0, Color(p.x, p.y, p.z, _born[i])); _simg.set_pixel(i, 1, Color(v.x, v.y, v.z, maxf(_gone[i], 0.0))); _sdirty = true

# ------------------------------------------------------------ events
func sparks(p: Vector3, v: Vector3, amount: float) -> void:
	amount = clampf(amount, 0.0, 1.0); _put(p, v, 0.45 + 0.5 * amount, _along(0.8), 3.0 + 5.5 * amount, 0, 0.25 + 0.75 * amount, 1.0 + 0.6 * amount, 1.0); if amount > 0.4: _put(p, Vector3.ZERO, 0.14, _along(), 1.0, 1, 0.1, 0.9 + 1.4 * amount, 0.8)

## The machine calls this in every frame. Puffs are laid along its real way: a soft chain, not a row of balls.
var _trails: Array = []          ## [last place, time of the last record, time of the last call]
func smoke(p: Vector3, _v: Vector3, amount: float) -> void:
	if amount < 0.04: return
	var t: float = F._t; var best: Array = []; var d := 9.0
	for q: Array in _trails: var e := (q[0] as Vector3).distance_to(p); if e < d and t - q[2] < 0.2: d = e; best = q
	if best.is_empty():
		if _trails.size() > 9: _trails.pop_front()
		_trails.append([p, t, t]); return
	best[2] = t; var gap: float = t - best[1]; if gap < 0.17: return
	var way: Vector3 = (p - best[0]) / gap; _put(best[0] + Vector3.UP * (0.3 + 0.5 * amount), Vector3(way.x, maxf(way.y, 0.0), way.z) * 0.25 + Vector3.UP * 2.2, 1.5 + 0.9 * amount, way, 0.35, 3, 0.2, 0.42 + 0.75 * amount, 0.45 + 0.55 * amount, Vector3(gap, 0, 0), -gap); best[0] = p; best[1] = t

func tide_hit(p: Vector3, n: Vector3, on_eye: bool) -> void:
	var c := _along(); n = n.normalized() if n.length() > 0.1 else Vector3.UP
	if on_eye:
		_put(p, Vector3.ZERO, 0.18, c, 0.0, 1, 0.1, 2.3, 1.0); _put(p, Vector3.ZERO, 0.30, c, 0.0, 2, 0.1, 1.6, 0.8); _put(p, n * 9.0, 0.75, c, 5.5, 4, 1.0, 1.5, 1.0); _put(p, n * 5.0, 0.5, c, 5.0, 0, 0.5, 1.0, 1.0)
		for i in 3: F.jet(p, (n + Vector3(F._g(), F._g(), F._g()) * 0.9).normalized(), 9.0 + 4.0 * F._r(), c, 0.6, 0.35, 0.9, 0.03, c, 0.9, 0.8, 0.2, 0.2)
	else:
		_put(p, n * 4.5, 0.5, c, 3.2, 4, 0.5, 0.9, 0.8); _put(p, n * 5.0, 0.3, c, 4.0, 0, 0.2, 0.8, 0.8); F.jet(p, n, 5.0, c, 0.45, 0.6, 0.6, 0.03, c, 0.6, 1.2, 0.2, 0.2)

func ball_back(p: Vector3, v: Vector3) -> void:
	var c := _along(); var d := v.normalized() if v.length() > 0.1 else Vector3.UP
	_put(p, Vector3.ZERO, 0.22, c, 0.0, 1, 0.1, 2.9, 1.0); _put(p, Vector3.ZERO, 0.36, c, 0.0, 2, 0.1, 2.2, 0.9, d); _put(p, -d * 7.0, 0.5, c, 5.0, 0, 0.7, 1.2, 1.0); _put(p, d * 12.0, 0.7, c, 6.0, 4, 1.0, 1.5, 1.0)

func ring_light(p: Vector3) -> void:
	var c: Vector3 = Sim.rider.vel; _put(p, Vector3.ZERO, 0.42, c, 0.0, 5, 0.75, 1.5, 1.0); _put(p, Vector3.ZERO, 0.50, c, 0.0, 2, 0.1, 1.5, 0.9, Vector3.ZERO, 0.36); _put(p, Vector3.ZERO, 0.30, c, 0.0, 1, 0.1, 1.5, 0.7, Vector3.ZERO, 0.36)

## A column of water that stands for a moment: up for 1.2 s, then it falls back like rain. high = m
func column(p: Vector3, v: Vector3, high: float) -> void:
	var c := Vector3(v.x, 0, v.z) * 1.05; var up := sqrt(high) * 8.4; var k := high / 16.0
	F.crown(p, Vector3.UP, Vector3.RIGHT, c, up * 0.42, 1.0, 3.2 * k, 1.9); F.crown(p, Vector3.UP, Vector3.RIGHT, c, up * 0.27, 1.0, 5.0 * k, 1.6)
	for i in 14: F.jet(p + Vector3(F._g(), 0, F._g()) * 0.9 * k, (Vector3.UP + Vector3(F._g(), 0, F._g()) * 0.10).normalized(), up * (1.0 - 0.035 * i), c, 2.7, 0.085, 13.0 * k, 0.20, c, 1.0, 1.05, 0.5, 1.2 * k, 0.03 * i, 10)
	for i in 11: var a: float = TAU * (i + 0.4 * F._g()) / 11.0; F.jet(p, Vector3(cos(a) * 0.55, 1.0, sin(a) * 0.55).normalized(), up * (0.58 + 0.16 * F._r()), c, 2.1, 0.17, 8.0 * k, 0.12, c, 1.0, 0.8, 0.4, 1.2 * k, 0.05 * F._r(), 10)
	for i in 7: var a: float = TAU * i / 7.0; F.jet(p + Vector3(cos(a), 0.2, sin(a)) * 1.6 * k, Vector3(cos(a) * 0.5, 0.9, sin(a) * 0.5).normalized(), 6.0 + 3.0 * F._r(), c, 1.5, 0.2, 1.1, 0.1, c, 0.8, 1.0, 1.0, 2.3 * k, 0.08 * F._r(), 13)
	for i in 5: F.jet(p + Vector3.UP * high * (0.25 + 0.12 * i), Vector3(F._g(), 0.7, F._g()).normalized(), 4.0, c, 2.8, 0.5, 9.0 * k, 0.2, c, 0.5, 0.5, 1.0, 1.6 * k, 0.35 + 0.12 * i, 12)
	F._tell_foam(p, 5.0 * k, 9)

func splash_big(p: Vector3, v: Vector3, size: float) -> void:
	size = clampf(size, 0.3, 20.0); var k := sqrt(size); var high := 7.0 * pow(size, 0.55); var up := sqrt(2.0 * 9.4 * high) * 1.18; var life := 0.75 + 0.42 * k; var flat := Vector3(v.x, 0, v.z); var c := flat * 0.35; var fw := flat.normalized() if flat.length() > 1.0 else Vector3.RIGHT; var side := Vector3.UP.cross(fw); var r := 0.6 * pow(size, 0.62)
	F.crown(p, Vector3.UP, fw, c, up * 0.72, 1.0, r / 0.5, life * 0.95); F.crown(p, Vector3.UP, fw, c * 0.8, up * 0.46, 1.0, r / 0.36, life * 0.85)
	var n := int(7 + 3.0 * k) ; var ph: float = TAU * F._r(); var l0: float = 9.0 * F._r()
	for i in n: # sheet that is torn into fingers, never twice the same
		var a: float = ph + TAU * (i + 0.5 * F._g()) / n; var l: float = 0.75 + 0.28 * sin(a * 2.0 + l0) + 0.2 * sin(a * 3.0 - l0); var el: float = 0.75 + 0.4 * F._r(); F.jet(p + (fw * cos(a) + side * sin(a)) * r * 0.8, ((fw * cos(a) + side * sin(a)) * cos(el) + Vector3.UP * sin(el)).normalized(), up * 0.95 * l, c, life * 1.25, 0.20, 3.2 * size / sqrt(float(n)) + 1.4, 0.06, c, 1.0, 0.45, 0.25, r * 0.7, 0.05 * F._r(), 10)
	for i in 3 + int(k): # the hole closes: the column
		F.jet(p, (Vector3.UP + Vector3(F._g(), 0, F._g()) * 0.12).normalized(), up * (1.0 + 0.3 * F._r()), c * 0.7, life * 1.5, 0.09, 2.2 * size + 1.5, 0.12 * k, c * 0.5, 1.0, 0.35, 0.2, r * 0.6, 0.10 * k + 0.08 * F._r(), 10)
	for i in 2 + int(k): # white core and mist that hangs
		F.jet(p, Vector3(F._g(), 1.1, F._g()).normalized(), up * 0.45, c, life * 1.1, 0.42, 3.0 * size, 0.08, c, 0.4, 0.8, 0.5, r, 0.0, 11); F.jet(p + Vector3.UP * r, Vector3(F._g(), 0.8, F._g()).normalized(), up * 0.5, c, life * 1.5, 0.40, 2.4 * size, 0.1, c, 0.3, 0.6, 1.0, r, 0.08 * k, 12)
	if F._get_ocean():
		var q := _rest(p); F._ocean.call(&"add_ring", q, 0.9 * r + 0.5, -0.06 * minf(size, 7.0)); for i in 5 + int(2.0 * k): F._ocean.call(&"add_foam", q + Vector2.from_angle(TAU * F._r()) * r * 1.6 * F._r(), r * (0.8 + 0.8 * F._r()) + 0.3, 0.95)
		F._rain_t = 0.0; F._rain_at = q; F._rain_reach = high * 0.7; F._rain_n = 12

func side_of(u: Vector3, d: Vector3) -> Vector3: return (d - u * d.dot(u)).normalized()
func spray_blade(power: float, dir: Vector3) -> void:
	power = clampf(power, 0.0, 1.0); var r = Sim.rider; var v: Vector3 = r.vel; var n: Vector3 = r.water_normal
	if dir.length() < 0.1: dir = r.basis.x * (signf(F._pow) if F._pow != 0.0 else 1.0)
	dir.y = 0.0; dir = dir.normalized(); var u := (n * 0.25 + Vector3.UP * 0.75); u = (u - dir * u.dot(dir)).normalized(); dir = side_of(u, dir); var p: Vector3 = r.pos - r.basis.z * 0.5; var c := v * 0.88; var sp := 17.0 + 7.0 * power
	F.crown(p, u, dir, c, sp, 1.0, 1.4, 0.62, 1.25, 1.0); F.crown(p, u, dir.rotated(u, 0.16), c, sp * 0.86, 0.9, 1.3, 0.56, 1.15, 0.8)
	for i in 9: var a: float = 1.1 * (i / 4.0 - 1.0); F.jet(p, (dir.rotated(u, a) + u * (0.42 + 0.2 * F._r())).normalized(), sp * (0.95 + 0.25 * F._r()), c, 0.8, 0.12, 0.7, 0.05, c, 1.0, 0.6, 0.1, 0.4)
	_put(p, dir * sp, 0.6, c, 5.0, 4, 1.0, 1.2, 0.9)

# ------------------------------------------------------------ every frame
func update(d: float) -> void:
	_smoke_dt = d; var t: float = F._t
	if t < _shot_until:
		for i in SLOTS:
			if _gone[i] != 0.0: continue
			if t > _end[i]: _gone[i] = t; _write(i); continue
			if _fed[i] == 0: _pos[i] += _vel[i] * d; _write(i)
			_fed[i] = 0
	if _sdirty: _stex.update(_simg); _sdirty = false
	if _dirty: _tex.update(_img); _dirty = false
	var r = Sim.rider; var on: bool = dash_on and r.mode != &"wipeout"; _dash = move_toward(_dash, 1.0 if on else 0.0, d * (9.0 if on else 4.0))
	if _dash > 0.0 or t < _wall_until: _walls(d, on and r.mode != &"air")
	F._mat(_act).set_shader_parameter(&"lines", _dash); _act.visible = t < _until or _dash > 0.0; _shot.visible = t < _shot_until; _wall.visible = t < _wall_until

func _walls(d: float, on: bool) -> void:
	var r = Sim.rider; var p: Vector3 = r.pos - r.basis.z * 0.35; if _last == Vector3.ZERO or _last.distance_to(p) > 5.0: _last = p
	_s += _last.distance_to(p); _last = p; _col = (_col + 1) % 64; var n: Vector3 = r.water_normal; var x: Vector3 = (r.basis.x - n * r.basis.x.dot(n)).normalized(); var u := (n * 0.5 + Vector3.UP * 0.5).normalized(); var c: Vector3 = r.vel * 0.30 + r.water_vel * 0.4
	_wimg.set_pixel(_col, 0, Color(p.x, p.y, p.z, F._t)); _wimg.set_pixel(_col, 1, Color(x.x, x.y, x.z, 6.0 + 7.5 * _dash)); _wimg.set_pixel(_col, 2, Color(c.x, c.y, c.z, _dash if on else 0.0)); _wimg.set_pixel(_col, 3, Color(u.x, u.y, u.z, _s)); _wtex.update(_wimg); F._mat(_wall).set_shader_parameter(&"head", _col)
	if on:
		_wall_until = F._t + 1.2; _foam += d
		if _foam > 0.05 and F._get_ocean(): _foam = 0.0; for s: float in [-1.0, 1.0]: F._ocean.call(&"add_foam", r.rest + Vector2(x.x, x.z) * s * 1.5, 0.55, 0.9); if F._r() < 0.6: F.jet(p + x * s * 0.3, (x * s * 0.8 + u * (0.7 + 0.5 * F._r())).normalized(), 9.0 + 6.0 * F._r(), c, 0.8, 0.16, 1.0, 0.05, r.vel, 1.0, 0.6, 0.15)
