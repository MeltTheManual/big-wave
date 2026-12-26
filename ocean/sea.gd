class_name OceanSea
extends RefCounted
## SEA - the living surface: 4 x 65536 waves, each with its own real speed, added up by a fast Fourier transform on the graphics card in every frame.
## Tiles 0..2 use the spectrum of the native core (core/mock/sea_*.bin), so the board floats on exactly this water. Tile 3 is a finer one of our own: wind ripples from 9 cm down to 2 cm.
## Results (global shader parameters, addressed by rest coordinates / tile size, see sea.gdshaderinc): g_sea_disp, g_sea_slope.
const N := 256
const TILES := 4
const SIZE: Array[float] = [173.0, 41.7, 10.3, 2.63]

var disp := Texture2DArrayRD.new()
var slope := Texture2DArrayRD.new()
var _rows: RID; var _cols: RID; var _mip: RID
var _p_rows: RID; var _p_cols: RID; var _p_mip: RID
var _set_rows: RID; var _set_cols: RID
var _mips: Array = []        ## per step: [uniform set, size]
var _owned: Array[RID] = []

var _data: Array[PackedByteArray] = []
## The start in parts: prepare() may run in a worker thread, then each of steps() on the render thread, one per frame.
func prepare(spectrum: Array[PackedByteArray]) -> void: var f := _fine(); _data = [_load(spectrum[0], f[0]), _load(spectrum[1], f[1])]
func steps() -> Array[Callable]: return [func() -> void: _rows = OceanGpu.shader("res://ocean/comp/sea_rows.gdshaderinc"), func() -> void: _cols = OceanGpu.shader("res://ocean/comp/sea_cols.gdshaderinc"), func() -> void: _mip = OceanGpu.shader("res://ocean/comp/mip_array.gdshaderinc"), _start]
func update(t: float, dt: float) -> void: RenderingServer.call_on_render_thread(_update.bind(t, dt))
func stop() -> void: RenderingServer.call_on_render_thread(_stop)

func publish() -> void:
	RenderingServer.global_shader_parameter_set(&"g_sea_disp", disp); RenderingServer.global_shader_parameter_set(&"g_sea_slope", slope)

## Spectrum of tile 3. Short waves: the slope energy per octave stays about the same down to 5 cm, then capillary waves lose it. They spread to all sides.
func _fine() -> Array[PackedFloat32Array]:
	var r := RandomNumberGenerator.new(); r.seed = 5; var a := PackedFloat32Array(); a.resize(N * N * 2); var kw := PackedFloat32Array(); kw.resize(N * N * 4); var d := TAU / SIZE[3]; var w0 := TAU / 240.0; var e := 0.0
	for j in N:
		for i in N:
			var kx := float(i if i < N / 2 else i - N) * d; var kz := float(j if j < N / 2 else j - N) * d; var k := sqrt(kx * kx + kz * kz); var o := j * N + i
			kw[o * 4] = kx; kw[o * 4 + 1] = kz; kw[o * 4 + 2] = roundf(sqrt(9.81 * k + 7.3e-5 * k * k * k) / w0) * w0; kw[o * 4 + 3] = 1.0 / k if k > 0.0 else 0.0
			if k < 72.0 or k > 290.0 or i == N / 2 or j == N / 2: continue
			var c := (kx * sin(0.42) + kz * cos(0.42)) / k; var m := sqrt(pow(k, -4.0) * (0.25 + 0.75 * pow(0.5 + 0.5 * c, 1.6)) * smoothstep(72.0, 95.0, k) * smoothstep(290.0, 170.0, k))
			a[o * 2] = r.randfn() * m; a[o * 2 + 1] = r.randfn() * m; e += 2.0 * k * k * (a[o * 2] * a[o * 2] + a[o * 2 + 1] * a[o * 2 + 1])
	var s := sqrt(0.0046 / e); var h := PackedFloat32Array(); h.resize(N * N * 4)     # 0.0046 = slope variance of this tile
	for j in N:
		for i in N:
			var o := j * N + i; var m := ((N - j) % N) * N + (N - i) % N; h[o * 4] = a[o * 2] * s; h[o * 4 + 1] = a[o * 2 + 1] * s; h[o * 4 + 2] = a[m * 2] * s; h[o * 4 + 3] = a[m * 2 + 1] * s
	return [h, kw]

## The files hold the 3 tiles side by side (row by row). The buffers hold tile after tile.
func _load(src: PackedByteArray, fine: PackedFloat32Array) -> PackedByteArray:
	var out := PackedByteArray(); var row := N * 16
	for c in 3:
		for j in N: out.append_array(src.slice((j * 3 + c) * row, (j * 3 + c + 1) * row))
	out.append_array(fine.to_byte_array()); return out

func _start() -> void:
	var rd := OceanGpu.rd(); var h0 := _data[0]; var kw := _data[1]
	var bh := rd.storage_buffer_create(h0.size(), h0); var bk := rd.storage_buffer_create(kw.size(), kw); var bw := rd.storage_buffer_create(TILES * N * N * 32); var zero := PackedByteArray(); zero.resize(2 * N * N * 4); var bc := rd.storage_buffer_create(zero.size(), zero)
	var fmt := RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT; var mips := 9; var td := OceanGpu.tex(N, N, fmt, TILES, mips); var ts := OceanGpu.tex(N, N, fmt, TILES, mips)
	var slice := func(t: RID, m: int) -> RID: var v := rd.texture_create_shared_from_slice(RDTextureView.new(), t, 0, m, 1, RenderingDevice.TEXTURE_SLICE_2D_ARRAY); return v
	_p_rows = rd.compute_pipeline_create(_rows); _p_cols = rd.compute_pipeline_create(_cols); _p_mip = rd.compute_pipeline_create(_mip)
	_set_rows = rd.uniform_set_create([OceanGpu.buffer(0, bh), OceanGpu.buffer(1, bk), OceanGpu.buffer(2, bw)], _rows, 0)
	_set_cols = rd.uniform_set_create([OceanGpu.buffer(2, bw), OceanGpu.image(3, slice.call(td, 0)), OceanGpu.image(4, slice.call(ts, 0)), OceanGpu.buffer(5, bc)], _cols, 0)
	for t: RID in [td, ts]:
		for m in range(1, mips): _mips.append([rd.uniform_set_create([OceanGpu.image(0, slice.call(t, m - 1)), OceanGpu.image(1, slice.call(t, m))], _mip, 0), N >> m, m])
	disp.texture_rd_rid = td; slope.texture_rd_rid = ts; _owned = [td, ts, bh, bk, bw, bc, _rows, _cols, _mip]
	_data.clear(); _update(0.0, 0.016)

func _update(t: float, dt: float) -> void:
	var rd := OceanGpu.rd(); var pc := OceanGpu.floats([t, dt, 0.0, 0.0]); rd.capture_timestamp("Ocean FFT"); var l := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(l, _p_rows); rd.compute_list_bind_uniform_set(l, _set_rows, 0); rd.compute_list_set_push_constant(l, pc, 16); rd.compute_list_dispatch(l, N, TILES, 1); rd.compute_list_add_barrier(l)
	rd.compute_list_bind_compute_pipeline(l, _p_cols); rd.compute_list_bind_uniform_set(l, _set_cols, 0); rd.compute_list_set_push_constant(l, pc, 16); rd.compute_list_dispatch(l, N, TILES, 1); rd.compute_list_add_barrier(l)
	rd.compute_list_bind_compute_pipeline(l, _p_mip)
	for m: Array in _mips: rd.compute_list_bind_uniform_set(l, m[0], 0); var g := maxi(1, (m[1] + 7) / 8); rd.compute_list_dispatch(l, g, g, TILES); rd.compute_list_add_barrier(l)
	rd.compute_list_end(); rd.capture_timestamp("Ocean end")

func _stop() -> void:
	disp.texture_rd_rid = RID(); slope.texture_rd_rid = RID()
	for r in _owned: if r.is_valid(): OceanGpu.rd().free_rid(r)
	_owned.clear()
