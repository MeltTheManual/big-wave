extends Control
## SWELL - Heat and Free surf: the first good wave comes soon, and a small sign shows from where. The story and the fights order their waves themselves.
##   Heat        first wave 6 to 8 s after the start, and never long flat water: when none is near, the next one is ordered
##   Free surf   first wave 10 to 15 s after he starts to ride, then the calm sea as it is. Only after a long flat time one more comes
const S := preload("style.gd")
const HEAT_FIRST := 6.0
const FREE_FIRST := 11.0
const FREE_LONG := 40.0                ## s of riding without a good wave in free surf
var mode := &""                        ## heat, free or "" = off
var calm := false
var aim := Vector2.ZERO                ## metres from him: the part of the wave that he should take now (hud.gd), ZERO = the sign looks for the wave itself
var waited := 0.0                      ## seconds without a wave, for the tests: `first` = when the first good one reached him
var first := -1.0
var _view := Vector2(1920, 1080); var _edge := Vector2(88, 56)
var _ask := 0.0; var _flat := 0.0; var _ride := 0.0; var _side := 1; var _a := 0.0; var _next := -1.0; var _t := 0.0; var _went := false
var _rng := RandomNumberGenerator.new()

func build() -> void: mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(PRESET_FULL_RECT); _rng.seed = int(Shot.arg("seed", "0")) if Shot.arg("seed") != "" else Time.get_ticks_usec()
func layout(v: Vector2, e: Vector2) -> void: _view = v; _edge = e
func start(m: StringName) -> void: mode = m; _ask = 0.0; _flat = 0.0; _ride = 0.0; _a = 0.0; _went = false; first = -1.0; waited = 0.0; _side = 1 if _rng.randf() < 0.5 else -1

func _order(sec: float, high: float) -> void: _side = -_side; Sim.waves.request(sec, high, _side); _ask = 3.0      # always with a side: with 0 the wave may break where he is

func update(dt: float, on: bool) -> void:
	_t += dt; var r = Sim.rider; var ready: bool = on and mode != &"" and Sim.native != null; _next = Sim.waves.next_in() if ready else -1.0
	if ready:
		var his: bool = not r.line.is_empty() or r.mode == &"tube" or (r.H > 4.0 and r.alert > 0.5); waited += dt
		if his and first < 0.0: first = waited
		if r.speed > 3.0: _went = true; _ride += dt
		_flat = 0.0 if his else _flat + dt; _ask -= dt; var near := _next > 0.0 and _next < 9.0
		if _ask <= 0.0 and not his and not near and r.mode == &"ride":
			if mode == &"heat": _order(HEAT_FIRST, 9.0)
			elif _went and (first < 0.0 or _flat > FREE_LONG): _order(FREE_FIRST if _ride < 2.0 else HEAT_FIRST, 8.0)
		if his: _ask = maxf(_ask, 1.0)
	var show: bool = ready and (aim != Vector2.ZERO or (_next > 0.6 and _next < 9.0)) and r.line.is_empty() and r.mode == &"ride"
	_look -= dt; if aim != Vector2.ZERO: _want = aim; _look = 0.0
	elif show and _look <= 0.0: _find_top()
	_up = lerpf(_up, maxf(4.0, Sim.native.height(r.pos.x + aim.x, r.pos.z + aim.y)) if aim != Vector2.ZERO else 4.0, 1.0 - exp(-dt * 5.0)) if ready else 4.0
	_top = _top.lerp(_want, 1.0 - exp(-dt * 5.0)) if _a > 0.02 else _want
	_a = move_toward(_a, 1.0 if show else 0.0, dt * 3.0); visible = _a > 0.0; if visible: queue_redraw()

var _up := 4.0; var _look := 0.0; var _top := Vector2(0, -90); var _want := Vector2(0, -90)      ## the highest part of the coming wave, metres from him (x, z)
## Where does he see it? The wave is high at its sides and flat in the middle until it is near, so: first its distance, then its highest part that is in the picture. Only when the picture shows none of it: the highest part of all, with the sign at the edge
func _find_top() -> void:
	_look = 0.25; var r = Sim.rider; var far := -20.0; var high := -1e9
	for x: float in [-160.0, 160.0]:
		for i in int(_next * 2.2) + 3: var z := -20.0 - i * 11.0; var y: float = Sim.native.height(r.pos.x + x, r.pos.z + z); if y > high: high = y; far = z
	var best := -1e9; var pick := Vector2(0.0, far); var top := 0.0
	for i in 21:
		var x := (i - 10) * 20.0
		for k: float in [-12.0, 0.0, 12.0]:
			var y: float = Sim.native.height(r.pos.x + x, r.pos.z + far + k); var here := Vector2(x, far + k); var score := y - absf(x) * 0.004 + (0.5 if absf(x - _want.x) < 30.0 else 0.0) + (100.0 if y > 0.7 and seen(here) else 0.0)
			if score > best: best = score; pick = here; top = y
	_want = pick if top > 0.7 else Vector2(0.0, far)
## The place in the picture of a point that is `m` metres (x, z) from him; z < 0 = behind the camera
func _place(m: Vector2) -> Vector3:
	var q: Vector3 = Sim.cam_transform.affine_inverse() * Vector3(Sim.rider.pos.x + m.x, _up, Sim.rider.pos.z + minf(m.y, -14.0)); var f := tan(deg_to_rad(Sim.cam_fov_deg) * 0.5); var h := _view.y * 0.5; var z := maxf(-q.z, 0.05)
	return Vector3(_view.x * 0.5 + q.x / (z * f) * h, h - q.y / (z * f) * h, -q.z)
func seen(m: Vector2) -> bool: var a := _place(m); return a.z > 1.0 and a.x > 70.0 and a.x < _view.x - 70.0
## The sign: a small wave in a circle over the place at the horizon from which it comes, or at the edge with an arrow when that place is not in the picture
func _draw() -> void:
	var q := _place(_top); var at := Vector2(q.x, q.y); var out := not seen(_top); var turn := 0.0
	if out: var left := (q.x < _view.x * 0.5); at = Vector2(74.0 if left else _view.x - 74.0, _view.y * 0.44); turn = PI if left else 0.0
	else: at.y = clampf(at.y - 74.0, _view.y * 0.25, _view.y * 0.6); turn = PI * 0.5
	var c := Color(S.LIP, _a * 0.95); var back := Color(S.TROUGH, 0.62 * _a); var r := 27.0; draw_circle(at, r, back, true, -1.0, true); draw_arc(at, r, 0.0, TAU, 40, Color(S.FOAM, 0.35 * _a), 2.0, true)
	var gone := clampf(1.0 - _next / 9.0, 0.0, 1.0) if aim == Vector2.ZERO else 1.0; draw_arc(at, r, -PI * 0.5, -PI * 0.5 + TAU * gone, 40, c, 3.2, true)      # the ring closes until it is there
	var l := PackedVector2Array(); for i in 17: var x := i / 16.0; l.append(at + Vector2(lerpf(-16.0, 16.0, x), 7.0 - 17.0 * exp(-pow((x - 0.62) * (2.6 if x < 0.62 else 5.5), 2.0))))
	draw_polyline(l, c, 3.4, true); var u := Vector2.from_angle(turn); var s := Vector2(-u.y, u.x); var b := at + u * (r + 5.0 + (0.0 if calm else 2.5 * sin(_t * 4.0))); draw_polyline(PackedVector2Array([b + s * 8.0, b + u * 8.0, b - s * 8.0]), c, 3.2, true)
