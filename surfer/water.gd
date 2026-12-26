extends RefCounted
## Questions about single points of the water (hand on the water, wipeout). The native core answers (Sim.native.surface). Only for recorded rides, where there is no core, this file has its own copy of the wave model.
const WL := 104.0
var pos := Vector3.ZERO
var n := Vector3.UP
var vel := Vector3.ZERO
var tx := Vector3.RIGHT
var tz := Vector3.BACK
var foam := 0.0
var b := 0.0
static var _t0 := PackedFloat32Array()
static var _a := PackedFloat32Array(); static var _b := PackedFloat32Array(); static var _time := 0.0

func _init() -> void:
	if _t0.is_empty() and Sim.table0:
		var im: Image = Sim.table0.get_image(); if im: _t0 = im.get_data().to_float32_array()
static func ready() -> bool: return Sim.native != null or not _t0.is_empty() and Sim.wave_a.size() >= 32

static func _tab(u: float, ph: float) -> Vector4:
	var x := clampf(u, 0.0, 1.0) * 511.0; var y := clampf(ph / 2.0, 0.0, 1.0) * 191.0; var ix := mini(int(x), 510); var iy := mini(int(y), 190); var fx := x - ix; var fy := y - iy; var i := (iy * 512 + ix) * 4; var j := i + 2048
	var w0 := (1.0 - fx) * (1.0 - fy); var w1 := fx * (1.0 - fy); var w2 := (1.0 - fx) * fy; var w3 := fx * fy
	return Vector4(_t0[i] * w0 + _t0[i + 4] * w1 + _t0[j] * w2 + _t0[j + 4] * w3, _t0[i + 1] * w0 + _t0[i + 5] * w1 + _t0[j + 1] * w2 + _t0[j + 5] * w3, _t0[i + 2] * w0 + _t0[i + 6] * w1 + _t0[j + 2] * w2 + _t0[j + 6] * w3, _t0[i + 3] * w0 + _t0[i + 7] * w1 + _t0[j + 3] * w2 + _t0[j + 7] * w3)
static func _bend(x: float) -> float: return 5.0 * sin(x * 0.0113) + 3.0 * sin(x * 0.0271 + 1.3)
static func _raw(a: float, base: float) -> float:
	if a >= 75.0: return base
	if a >= 28.0: return lerpf(0.37, base, (a - 28.0) / 47.0)
	if a >= 8.0: return lerpf(0.455, 0.37, (a - 8.0) / 20.0)
	if a >= -6.0: return lerpf(0.565, 0.455, (a + 6.0) / 14.0)
	if a >= -21.0: return lerpf(0.72, 0.565, (a + 21.0) / 15.0)
	if a >= -46.0: return lerpf(0.88, 0.72, (a + 46.0) / 25.0)
	if a >= -60.0: return lerpf(1.0, 0.88, (a + 60.0) / 14.0)
	return lerpf(2.0, 1.0, (a + 175.0) / 115.0) if a >= -175.0 else 2.0
static func _phase(x: float, c: int) -> Vector2:
	var q := (fposmod((x - _a[c + 2]) / 420.0, 1.0) - 0.5) * 420.0; var d := sqrt(q * q + 144.0) - 12.0; var e := 210.0 - d; var s := _b[c + 1]; var a := 210.0 - (sqrt(e * e + 144.0) - 12.0) - _a[c + 3] + 1.5 * sin(x * 0.21 + s) + 0.6 * sin(x * 0.53 + s * 2.0); var k := Sim.quiet * (1.0 - smoothstep(45.0, 210.0, absf(x - Sim.quiet_x))); var bs := _b[c]
	return Vector2((1.0 - k) * (_raw(a - 7.0, bs) + 2.0 * _raw(a - 3.5, bs) + 2.0 * _raw(a, bs) + 2.0 * _raw(a + 3.5, bs) + _raw(a + 7.0, bs)) / 8.0, _a[c + 1] * (1.0 - k * 0.97) * (1.0 + 0.085 * sin(x * 0.021 + s) + 0.06 * sin(x * 0.047 + s * 2.0) + 0.028 * sin(x * 0.118 + s * 3.0)))
static func _chop(x: float, z: float) -> float: return 0.17 * sin(0.028 * x + 0.088 * z - 0.7 * _time + 0.3) + 0.09 * sin(-0.062 * x + 0.128 * z - 0.9 * _time + 2.1) + 0.03 * sin(0.11 * x + 0.21 * z - 1.2 * _time + 4.0)
static func _cell(x: float, z: float) -> int:
	var q := z - _bend(x)
	for i in 8: if absf(q - _a[i * 4]) <= WL * 0.5: return i * 4
	return -1
static func _at(x: float, z: float, c: int, shift := 0.0, out: Array = []) -> Vector3:
	if c < 0: return Vector3(x, _chop(x, z), z)
	var ph := _phase(x, c); var t := _tab((z - _bend(x) - _a[c] - shift) / WL + 0.5, ph.x); var fade := lerpf(1.0, 0.2, smoothstep(0.15, 0.6, t.y)) * (1.0 - t.z)
	if out.size(): out[0] = t.w; out[1] = ph.x
	return Vector3(x, ph.y * t.y + _chop(x, z) * fade, z + 11.0 * pow(clampf(ph.y / 7.0, 0.0, 1.0), 1.5) * t.x)
## Height of the water over a world place. hint = rest coordinate near it. Returns the rest coordinate.
static func rest_of(px: float, pz: float, hint: float) -> float:
	if Sim.native:
		for k in 3: hint += clampf((pz - (Sim.native.surface(px, hint).pos as Vector3).z) * 0.8, -4.0, 4.0)
		return hint
	_a = Sim.wave_a; _b = Sim.wave_b; _time = Sim.time
	for k in 3: var q := _at(px, hint, _cell(px, hint)); hint += clampf((pz - q.z) * 0.8, -4.0, 4.0)
	return hint
## Everything at a rest point.
func eval(x: float, z: float) -> void:
	if Sim.native: var d: Dictionary = Sim.native.surface(x, z); pos = d.pos; n = d.normal; vel = d.velocity; foam = d.foam; b = d.b; tx = ((Sim.native.surface(x + 0.25, z).pos as Vector3) - pos) * 4.0; tz = ((Sim.native.surface(x, z + 0.25).pos as Vector3) - pos) * 4.0; return
	_a = Sim.wave_a; _b = Sim.wave_b; _time = Sim.time; var c := _cell(x, z); var o := [0.0, 0.0]; pos = _at(x, z, c, 0.0, o); foam = o[0]; b = o[1]; var e := 0.2
	tx = (_at(x + e, z, c) - _at(x - e, z, c)) / (2.0 * e); tz = (_at(x, z + e, c) - _at(x, z - e, c)) / (2.0 * e); n = tz.cross(tx).normalized(); vel = (_at(x, z, c, 0.26) - pos) / 0.02
## Closest water surface to a world point, starting at the rest point `from`.
func closest(w: Vector3, from: Vector2) -> void:
	var x := from.x; var z := from.y; eval(x, z)
	for k in 3: var r := w - pos; x += r.dot(tx) / maxf(tx.length_squared(), 0.2); z += clampf(r.dot(tz) / maxf(tz.length_squared(), 0.2), -2.5, 2.5); eval(x, z)
