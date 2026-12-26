class_name OceanMesh
extends Node3D
## MESH - patches of the water surface. Every wave cell is cut into patches along x. The corners stand on a fixed world lattice (a binary tree), and rows run across the wave:
## dense on the face, very dense at the lip. Rows and columns slide into the next coarser set before a patch changes, so nothing pops and there are no cracks.
## One extra fine patch travels with the rider. Beyond the wave cells long strips go to the horizon.
const COLS := 32
const ROWS := 480
const FAR_ROWS := 56
const SHELL_ROWS := 72
const L := 104.0
const H0 := 11.0
const NEAR_N: Array[int] = [112, 160, 208, 320]      ## points per side of the fine square, per quality level
const NEAR_HALF := 11.0
const MAXI := 192

var water: ShaderMaterial; var near_mat: ShaderMaterial; var shell_mat: ShaderMaterial
var hot_waves := 0                          ## waves that have broken near the camera
var _mm: Array[MultiMesh] = []; var _nodes: Array[MultiMeshInstance3D] = []; var _near: MeshInstance3D
var _buf: Array[PackedFloat32Array] = []; var _n := PackedInt32Array([0, 0, 0, 0, 0, 0, 0])
var _pl := PackedFloat32Array(); var _row_dist := PackedFloat32Array([26.0, 62.0, 190.0, 420.0, 1e9]); var _lev0 := 0; var _size0 := 8.0; var _end := 1e9
var _cx := 0.0; var _wave := 0; var _zd := 0.0; var _min := 16.0; var _hs := 1.0; var _front := -1.0; var _z0 := 0.0; var _z1 := 0.0; var _far := 0; var _calm := 0

var _arr: Array = []
## Thread: all points of the patches and of the fine square for a level.
func prepare(level: int) -> void:
	var rows := _wave_rows(ROWS); _arr = [_grid(rows), _grid(_skip(rows, 2)), _grid(_skip(rows, 4)), _grid(_skip(rows, 8)), _grid(_lin(FAR_ROWS)), _grid(_lin(SHELL_ROWS)), _grid(_skip(rows, 16)), _near_grid(NEAR_N[clampi(level, 0, 3)])]
func steps(m_water: ShaderMaterial, m_near: ShaderMaterial, m_shell: ShaderMaterial, level: int) -> Array[Callable]:
	water = m_water; near_mat = m_near; shell_mat = m_shell; var o: Array[Callable] = []
	for i in 7: o.append(_patch.bind(i))
	o.append(func() -> void:
		_near = MeshInstance3D.new(); _near_meshes[NEAR_N[clampi(level, 0, 3)]] = _to_mesh(_arr[7]); _near.mesh = _near_for(level); _near.material_override = near_mat; _near.custom_aabb = AABB(Vector3(-1e5, -200, -1e5), Vector3(2e5, 400, 2e5)); _near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _near.layers = 4; _near.name = "WaterNear"; _near.visible = false; add_child(_near); _arr.clear())
	return o
func _patch(i: int) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _to_mesh(_arr[i]); mm.instance_count = MAXI; mm.visible_instance_count = 0; mm.custom_aabb = AABB(Vector3(-1e5, -200, -1e5), Vector3(2e5, 400, 2e5)); _mm.append(mm)
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = shell_mat if i == 5 else water; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.layers = 4; n.sorting_offset = [1000.0, 2000.0, 3000.0, 4000.0, 6000.0, 0.0, 5000.0][i]; n.name = ["Water0", "Water1", "Water2", "Water3", "Far", "WhiteWater", "Water4"][i]; n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(n); _nodes.append(n)
	var b := PackedFloat32Array(); b.resize(MAXI * 12); _buf.append(b)

var _near_meshes := {}      ## made once per level
func _near_for(level: int) -> ArrayMesh:
	var n := NEAR_N[clampi(level, 0, 3)]
	if not _near_meshes.has(n): _near_meshes[n] = _to_mesh(_near_grid(n))
	return _near_meshes[n]
func set_quality(level: int) -> void: _lev0 = 1 if level == 0 else 0; _size0 = 16.0 if level == 0 else 8.0; _row_dist = PackedFloat32Array([[20.0, 34.0, 95.0, 230.0, 1e9], [22.0, 50.0, 150.0, 330.0, 1e9], [26.0, 62.0, 190.0, 420.0, 1e9], [75.0, 150.0, 400.0, 900.0, 1e9]][clampi(level, 0, 3)]); _near.mesh = _near_for(level)

## Row places u: dense on the face, very dense at the tip of the lip.
func _wave_rows(n: int) -> PackedFloat32Array:
	const N := 8000; var cum := PackedFloat32Array([0.0]); var s := 0.0
	for i in N:
		var q := ((i + 0.5) / N - 0.5) * L / H0; s += 1.0 + 3.6 * exp(-pow((q + 0.6) / 1.0, 2)) + 6.0 * exp(-pow((q + 1.2) / 0.16, 2)) + 1.6 * exp(-pow((q + 2.6) / 0.6, 2)); cum.append(s)
	var us := PackedFloat32Array([0.0]); var k := 0
	for j in range(1, n):
		var t := s * j / n
		while cum[k + 1] < t: k += 1
		us.append((k + (t - cum[k]) / (cum[k + 1] - cum[k])) / N)
	us.append(1.0)
	# one row of every set (a multiple of 16) stands exactly on the tip of the lip: there the inner side begins, on all patches alike
	var tip := 0.5 - 1.2 * H0 / L; var m := 0
	for j in range(0, n + 1, 16): if absf(us[j] - tip) < absf(us[m] - tip): m = j
	var um := us[m]
	for j in n + 1: us[j] = us[j] * tip / um if j <= m else 1.0 - (1.0 - us[j]) * (1.0 - tip) / (1.0 - um)
	return us

func _skip(a: PackedFloat32Array, k: int) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	for i in range(0, a.size(), k): o.append(a[i])
	return o
func _lin(n: int) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	for i in n + 1: o.append(float(i) / n)
	return o

func _mesh(v: PackedVector3Array, uv: PackedVector2Array, id: PackedInt32Array) -> Array:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = id; return a
static func _to_mesh(a: Array) -> ArrayMesh: var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

## VERTEX = column 0..1, u, u of the even row before it. UV = row distance in m, odd column.
func _grid(us: PackedFloat32Array) -> Array:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var id := PackedInt32Array(); var nr := us.size() - 1
	for j in nr + 1:
		var du := (us[mini(j + 1, nr)] - us[maxi(j - 1, 0)]) * 0.5 * L
		for i in COLS + 1: v.append(Vector3(float(i) / COLS, us[j], us[j & ~1])); uv.append(Vector2(du, float(i & 1)))
	for j in nr:
		for i in COLS: var a := j * (COLS + 1) + i; var b := a + COLS + 1; id.append_array([a, b, a + 1, a + 1, b, b + 1])
	return _mesh(v, uv, id)

## A square, 22 m wide: 7 cm in the middle, 15 cm at the edge.
func _near_grid(NN: int) -> Array:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var id := PackedInt32Array(); var p := PackedFloat32Array()
	for i in NN + 1: var t := 2.0 * i / NN - 1.0; p.append(NEAR_HALF * (0.62 * t + 0.38 * t * absf(t) * absf(t)))
	for j in NN + 1:
		for i in NN + 1: v.append(Vector3(p[i], 0.0, p[j])); uv.append(Vector2(p[mini(i + 1, NN)] - p[mini(i, NN - 1)], p[mini(j + 1, NN)] - p[mini(j, NN - 1)]))
	for j in NN:
		for i in NN: var a := j * (NN + 1) + i; var b := a + NN + 1; id.append_array([a, b, a + 1, a + 1, b, b + 1])
	return _mesh(v, uv, id)

func _visible(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> bool:
	for i in range(0, 20, 4):
		var a := _pl[i]; var b := _pl[i + 1]; var c := _pl[i + 2]
		if a * (x1 if a < 0.0 else x0) + b * (y1 if b < 0.0 else y0) + c * (z1 if c < 0.0 else z0) > _pl[i + 3]: return false
	return true

func _add(k: int, x0: float, s: float, dist: float) -> void:
	var n := _n[k]
	if n >= MAXI: return
	var b := _buf[k]; var o := n * 12; b[o] = x0; b[o + 1] = s; b[o + 2] = _wave if _far == 0 else _far; b[o + 3] = _hs; b[o + 4] = _front; b[o + 5] = dist; b[o + 6] = _zd; b[o + 7] = _end if is_equal_approx(s, _min) else 1e9; _n[k] = n + 1

func _walk(x0: float, s: float) -> void:
	var x1 := x0 + s; var d := x0 - _cx if _cx < x0 else (_cx - x1 if _cx > x1 else 0.0)
	if _far: 
		if not _visible(x0, x1, -3.0, 3.0, _z0, _z1): return
	elif not _visible(x0, x1, -3.0, 16.0, _z0 - 9.0, _z1 + 12.0): return
	if s > _min and d < s:
		var h := s * 0.5
		if _cx < x0 + h: _walk(x0, h); _walk(x0 + h, h)
		else: _walk(x0 + h, h); _walk(x0, h)
		return
	if _far: _add(4, x0, s, 0.0); return
	var e := sqrt(d * d + _zd * _zd); var l := maxi(_lev0, _calm)
	while l < 4 and e >= _row_dist[l]: l += 1
	_add(l if l < 4 else 6, x0, s, _row_dist[l])

static func bend(x: float) -> float: return 5.0 * sin(x * 0.0113) + 3.0 * sin(x * 0.0271 + 1.3)
static func peak_dist(x: float) -> float: var q := (fposmod(x / 420.0, 1.0) - 0.5) * 420.0; var e := 210.0 - (sqrt(q * q + 144.0) - 12.0); return 210.0 - (sqrt(e * e + 144.0) - 12.0)

## Foam rolls where the break has passed (a < -30 m) and the bore is still alive (a > -185 m). Rough and generous, the shader is exact.
func _shell_walk(x0: float, s: float) -> void:
	var x1 := x0 + s; var d := x0 - _cx if _cx < x0 else (_cx - x1 if _cx > x1 else 0.0); var zc := (_z0 + _z1) * 0.5
	if not _visible(x0, x1, -2.0, 16.0, zc - 40.0, zc + 24.0): return
	if s > 16.0 and d < s * 1.2: _shell_walk(x0, s * 0.5); _shell_walk(x0 + s * 0.5, s * 0.5); return
	var n := maxi(2, int(ceil(s / 16.0))); var hot := false; var tip := false; var px := Sim.wave_a[_wave * 4 + 2]; var br := Sim.wave_a[_wave * 4 + 3]
	for i in n + 1:
		var a := peak_dist(x0 + s * i / n - px) - br
		if a < -22.0 and a > -190.0: hot = true
		if a < -32.0 and a > -64.0: tip = true
	if hot: _add(5, x0, s, 0.0); hot_waves += 1
	if tip and s <= 64.0: var fr := _front; _front = -9.0; _add(5, x0, s, 0.0); _front = fr          # foam roll on the tip of the falling lip

func _reverse(k: int) -> void:
	var n := _n[k]; var b := _buf[k]; var o := b.duplicate()
	for i in n:
		for j in 8: b[i * 12 + j] = o[(n - 1 - i) * 12 + j]
	_buf[k] = b

func build(cam: Camera3D, rider_rest: Vector2, show_near: bool) -> void:
	var c := cam.global_position; _cx = c.x; var f := cam.get_frustum(); _pl.resize(24); var k := 0; hot_waves = 0
	for i in [2, 3, 4, 5, 0]: var p: Plane = f[i]; _pl[k] = p.normal.x; _pl[k + 1] = p.normal.y; _pl[k + 2] = p.normal.z; _pl[k + 3] = p.d; k += 4
	_n.fill(0); var A := Sim.wave_a; var lo := 0; var hi := 0; var bc := bend(_cx); var order: Array = []
	if A.size() < 32: return
	for i in 8:
		order.append([absf(A[i * 4] + bc - c.z), i])
		if A[i * 4] < A[lo * 4]: lo = i
		if A[i * 4] > A[hi * 4]: hi = i
	order.sort(); const R := 2048.0; var n0 := int(floor((_cx - 7000.0) / R)); var n1 := int(floor((_cx + 7000.0) / R)); var zlo := A[lo * 4]
	for e: Array in order:
		_wave = e[1]; var zc := A[_wave * 4]; _z0 = zc - L * 0.5; _z1 = zc + L * 0.5; _zd = maxf(0.0, e[0] - L * 0.5 - 6.0); var zi := 0 if _zd < 30.0 else (1 if _zd < 110.0 else (2 if _zd < 240.0 else 3)); _min = _size0 * [1.0, 2.0, 4.0, 8.0][zi]; _end = [30.0, 110.0, 240.0, 1e9][zi]; _far = 0; _calm = 1 if A[_wave * 4 + 3] < -80.0 else 0       # a wave that does not break needs no dense rows at the lip
		# waves enter at the sea end and leave at the shore end of the train: they grow and shrink there, far from the player
		var t := clampf((zc - Sim.zone - 2.2 * L) / (0.9 * L), 0.0, 1.0); var t2 := clampf((zc - Sim.zone + 4.8 * L) / L, 0.0, 1.0); _hs = (1.0 - t) * t2; _hs = _hs * _hs * (3.0 - 2.0 * _hs); _front = -1.0
		for j in 8:
			if absf(A[j * 4] - zc - L) < 1.0: _front = j
		for j in range(n0, n1 + 1): _walk(j * R, R)
		if _zd < 1500.0 and A[_wave * 4 + 3] > -75.0:
			for j in range(int(floor((_cx - 1500.0) / 256.0)), int(floor((_cx + 1500.0) / 256.0)) + 1): _shell_walk(j * 256.0, 256.0)
	_min = _size0 * 4.0; _end = 1e9; _zd = 0.0; _hs = 1.0; _far = -1; _front = lo; _z1 = zlo - L * 0.5 + 9.0; _z0 = _z1 - 11000.0
	for j in range(n0, n1 + 1): _walk(j * R, R)
	_far = -2; _front = hi; _z0 = A[hi * 4] + L * 0.5 - 9.0; _z1 = _z0 + 11000.0
	for j in range(n0, n1 + 1): _walk(j * R, R)
	_reverse(5)                          # white water is soft: far pieces first
	for i in 7:
		_nodes[i].visible = _n[i] > 0
		if _n[i]: _mm[i].buffer = _buf[i]; _mm[i].visible_instance_count = _n[i]
	_near.visible = show_near
