extends RefCounted
## Where is the breaking water? Reads the waves of Sim and gives distance, side and strength of the break as sums of energy, so nothing jumps.
## Same wave formulas as core/waves.gdshaderinc (wavePhase), only the parts that the sound needs.
const LIP := -16.0          ## metres behind the start of the break where the lip hits the water
const SECTION := 420.0
const N := 8

var near := 0.0             ## 0..1.2 strength of the falling lip
var pan := 0.0              ## -1..1, + = right in the picture
var height := 8.0           ## height of the waves that break near him, m
var wash := 0.0             ## 0..1.2 strength of the white water
var wash_pan := 0.0
var far := 0.0              ## 0..1 all surf out to some hundred metres
var far_pan := 0.0
var dist := 999.0           ## to the nearest falling lip, m
var peak := 0.0             ## > 0 in the frame in which a new peak starts to break

var _zc := PackedFloat32Array()
var _r := PackedFloat32Array()
var _e := PackedFloat32Array()
var _ex := PackedFloat32Array()
var _h := PackedFloat32Array()
var _d := PackedFloat32Array()
var _w := PackedFloat32Array()
var _wx := PackedFloat32Array()
var _f := PackedFloat32Array()
var _fx := PackedFloat32Array()
var _turn := 0
var _rx := 1.0
var _rz := 0.0
var _cx := 0.0
var _cz := 0.0
var _b := 0.0               # results of _phase
var _hh := 0.0
var _a := 0.0

func _init() -> void:
	_zc.resize(N); _r.resize(N); _e.resize(N); _ex.resize(N); _h.resize(N); _d.resize(N); _w.resize(N); _wx.resize(N); _f.resize(N); _fx.resize(N); _r.fill(-99.0); _d.fill(999.0)

func update(all := false) -> void:
	if Sim.wave_a.size() < 32: return
	var f := -Sim.cam_transform.basis.z; var l := maxf(Vector2(f.x, f.z).length(), 0.001); _rx = -f.z / l; _rz = f.x / l; _cx = Sim.cam_transform.origin.x; _cz = Sim.cam_transform.origin.z; peak = 0.0
	if all:
		for i in N: _scan(i)
	else:
		_scan(_turn); _scan(_turn + 4); _turn = (_turn + 1) % 4
	var e := 1e-9; var ex := 0.0; var h := 0.0; var w := 1e-9; var wx := 0.0; var fa := 1e-9; var fx := 0.0; dist = 999.0
	for i in N: e += _e[i]; ex += _ex[i]; h += _e[i] * _h[i]; w += _w[i]; wx += _wx[i]; fa += _f[i]; fx += _fx[i]; dist = minf(dist, _d[i])
	near = minf(1.2, sqrt(e)); pan = ex / e; wash = minf(1.2, sqrt(w)); wash_pan = wx / w; far = minf(1.0, sqrt(fa)); far_pan = fx / fa
	if e > 1e-6: height = h / e

func _side(x: float, z: float, soft: float) -> float:
	var dx := x - _cx; var dz := z - _cz; return (dx * _rx + dz * _rz) / sqrt(dx * dx + dz * dz + soft * soft)

## The break starts in the middle between two marks (A.z + 210 m) and runs to both sides.
func _scan(i: int) -> void:
	var A := Sim.wave_a; var o := i * 4; var zc := A[o]; var hw := A[o + 1]; var off := A[o + 2] + SECTION * 0.5; var big_r := A[o + 3]; var px := Sim.rider.pos.x; var pz := Sim.rider.pos.z
	_e[i] = 0.0; _ex[i] = 0.0; _w[i] = 0.0; _wx[i] = 0.0; _f[i] = 0.0; _fx[i] = 0.0; _d[i] = 999.0; _h[i] = hw
	if absf(zc - _zc[i]) > 30.0: _r[i] = big_r                         # the wave was taken back out to sea: a new one
	_zc[i] = zc
	if _r[i] < -LIP and big_r >= -LIP: var x := off + roundf((px - off) / SECTION) * SECTION; peak = maxf(peak, hw / 11.0 / (1.0 + Vector2(x - px, zc - pz).length() / 60.0))
	_r[i] = big_r
	var r := big_r + LIP; var grow := clampf(r / 25.0 + 0.2, 0.0, 1.0) * (1.0 - smoothstep(SECTION * 0.44, SECTION * 0.52, r))
	if r > 0.0 and grow > 0.0:
		for s: float in [-1.0, 1.0]:
			var x := off + s * r + roundf((px - off - s * r) / SECTION) * SECTION; _phase(x, i); x += s * clampf(LIP - _a, -20.0, 20.0)
			var z := zc + _bend(x) + 4.0; var d := sqrt((x - px) ** 2 + (z - pz) ** 2 + 9.0); var g := grow * (0.5 + _hh / 20.0) * smoothstep(0.3, 3.0, _hh); var e := (g / (1.0 + d / 32.0)) ** 2
			_e[i] += e; _ex[i] += e * _side(x, z, 7.0); _d[i] = minf(_d[i], d); var ef := (g / (1.0 + d / 170.0)) ** 2 * 0.5; _f[i] += ef; _fx[i] += ef * _side(x, z, 60.0)
	if big_r > 40.0:                                                   # white water, already broken
		for k in range(-3, 4):
			var x := px + k * 44.0; _phase(x, i)
			if _b < 0.95: continue
			var z := zc + _bend(x); var e := exp(-(_b - 0.95) * 2.4) * _hh / 11.0 / (1.0 + ((x - px) ** 2 + (z - pz) ** 2) / 1600.0) * 0.38; _w[i] += e; _wx[i] += e * _side(x, z, 15.0)

func _bend(x: float) -> float: return 5.0 * sin(x * 0.0113) + 3.0 * sin(x * 0.0271 + 1.3)

func _raw(a: float, base: float) -> float:
	if a >= 75.0: return base
	if a >= 28.0: return lerpf(0.37, base, (a - 28.0) / 47.0)
	if a >= 8.0: return lerpf(0.455, 0.37, (a - 8.0) / 20.0)
	if a >= -6.0: return lerpf(0.565, 0.455, (a + 6.0) / 14.0)
	if a >= -21.0: return lerpf(0.72, 0.565, (a + 21.0) / 15.0)
	if a >= -46.0: return lerpf(0.88, 0.72, (a + 46.0) / 25.0)
	if a >= -60.0: return lerpf(1.0, 0.88, (a + 60.0) / 14.0)
	if a >= -175.0: return lerpf(2.0, 1.0, (a + 175.0) / 115.0)
	return 2.0

## breaking phase _b, height _hh and metres ahead of the break _a at x. The small smoothing over x of the shader is left out: it cannot be heard.
func _phase(x: float, i: int) -> void:
	var o := i * 4; var A := Sim.wave_a; var B := Sim.wave_b; var sd := B[o + 1]; var q := (fposmod((x - A[o + 2]) / 420.0, 1.0) - 0.5) * 420.0; var d := sqrt(q * q + 144.0) - 12.0; var e := 210.0 - d; d = 210.0 - (sqrt(e * e + 144.0) - 12.0)
	_a = d - A[o + 3] + 1.5 * sin(x * 0.21 + sd) + 0.6 * sin(x * 0.53 + sd * 2.0); var k := Sim.quiet * (1.0 - smoothstep(45.0, 210.0, absf(x - Sim.quiet_x)))
	_b = (1.0 - k) * _raw(_a, B[o]); _hh = A[o + 1] * (1.0 - k * 0.97) * (1.0 + 0.085 * sin(x * 0.021 + sd) + 0.06 * sin(x * 0.047 + sd * 2.0))
