class_name OceanBuffers
extends RefCounted
## BUFFERS - water that remembers the rider. Three square fields in rest coordinates, centred on him:
##   ripple  40 m  wave equation: rings, bow wave, wake (g_ripple: height m, slope x, slope z, foam. g_ripple_rect: centre x, z, 1 / size, on)
##   foam   176 m  foam that sticks to the water and fades (material parameter)
##   wake    72 m  ribbon behind the board, drawn new in each frame (material parameter)
const RIP := 40.0
const FOAM := 176.0
const WAKE := 72.0
const RSTEP := 1.0 / 75.0
const LIFE := 4.2            ## s, wake
const NODES := 192

var ripple := Texture2DRD.new(); var foam := Texture2DRD.new(); var wake := Texture2DRD.new()
var rip_rect := Vector4.ZERO; var foam_rect := Vector4.ZERO; var wake_rect := Vector4.ZERO
var _rn := 512; var _fn := 1024; var _wn := 1024
var _r := {}                 ## everything that lives on the render thread
var _rings: Array[Vector4] = []; var _stamps: Array[Vector4] = []; var _nodes: Array = []
var _head := {}            ## the tail itself: the ribbon always reaches the board
var _last := {}; var _left := 0.0; var _path := 0.0; var _strip := 0

## The start in parts, each on the render thread, one per frame.
func steps() -> Array[Callable]: return [func() -> void: _r.s_r = OceanGpu.shader("res://ocean/comp/ripple.gdshaderinc"), func() -> void: _r.s_f = OceanGpu.shader("res://ocean/comp/foam.gdshaderinc", true), func() -> void: _r.s_w = OceanGpu.shader("res://ocean/comp/wake.gdshaderinc"), _start]
func stop() -> void: RenderingServer.call_on_render_thread(_stop)
func add_ring(rest: Vector2, radius: float, depth: float) -> void: if _rings.size() < 8: _rings.append(Vector4(rest.x, rest.y, radius, depth))
func add_foam(rest: Vector2, radius: float, strength: float) -> void: if _stamps.size() < 64: _stamps.append(Vector4(rest.x, rest.y, maxf(radius, 0.2), strength))
func add_light(rest: Vector2, radius: float, strength: float) -> void: if _stamps.size() < 64: _stamps.append(Vector4(rest.x, rest.y, -maxf(radius, 0.2), strength))      ## a line of light (night, hand of the rider)
func reset() -> void: _nodes.clear(); _last = {}; _head = {}

## Wake: call once per frame with the rest place of the tail while the board is in the water.
func wake_to(rest: Vector2, width: float, strength: float) -> void:
	_head = {}
	if strength <= 0.01: _strip += 1; return
	var e: Dictionary = _nodes[-1] if _nodes.size() else {}
	_head = {"p": rest, "w": width, "k": strength, "t": 0.0}
	if e and e.id == _strip:
		var l := rest.distance_to(e.p)
		if l > 6.0: _strip += 1
		elif l < 0.38: return
		else: _path = fmod(_path + l, 4096.0)
	if not e or e.id != _strip: strength *= 0.3
	_nodes.append({"p": rest, "s": _path, "w": width, "k": strength, "t": 0.0, "id": _strip})
	if _nodes.size() > NODES: _nodes.pop_front()

## rest, nose direction and depth of the hull. Sets the rects and sends one job to the render thread.
func update(dt: float, rest: Vector2, dir: Vector2, depth: float) -> void:
	var job := {"dt": dt}
	# ripple
	var tx := RIP / _rn; var c := (rest / tx).round() * tx; var now := {"p": rest, "d": dir, "w": depth}
	if _last.is_empty() or (_last.p as Vector2).distance_to(rest) > 5.0: _last = now.duplicate(); _last.w = 0.0; job.clear_ripple = Vector2(rip_rect.x, rip_rect.y).distance_to(rest) > RIP * 0.5
	_left = minf(_left + dt, RSTEP * 4.0); var k := int(_left / RSTEP + 1e-5); _left -= k * RSTEP; var steps: Array[PackedByteArray] = []; var c0 := Vector2(rip_rect.x, rip_rect.y); var sh := ((c - c0) / tx).round()
	for i in k:
		var a := float(i) / k; var b := float(i + 1) / k; var p0: Vector2 = (_last.p as Vector2).lerp(rest, a) - c; var p1: Vector2 = (_last.p as Vector2).lerp(rest, b) - c; var ring := Vector4(0, 0, 1, 0)
		if _rings.size(): ring = _rings.pop_front(); ring.x -= c.x; ring.y -= c.y
		var cc := 2.7 / tx; var pc := OceanGpu.floats([p0.x, p0.y, lerpf(_last.w, depth, a), 0, p1.x, p1.y, lerpf(_last.w, depth, b), 0, _last.d.x, _last.d.y, dir.x, dir.y, ring.x, ring.y, ring.z, ring.w, cc * cc * RSTEP, exp(-0.8 * RSTEP), RSTEP, tx]); pc.append_array(PackedInt32Array([int(sh.x) if i == 0 else 0, int(sh.y) if i == 0 else 0, 0, 0]).to_byte_array()); steps.append(pc)
	if k: _last = now; rip_rect = Vector4(c.x, c.y, 1.0 / RIP, 1.0)
	job.ripple = steps
	# foam
	tx = FOAM / _fn; c = (rest / tx).round() * tx; sh = ((c - Vector2(foam_rect.x, foam_rect.y)) / tx).round(); foam_rect = Vector4(c.x, c.y, 1.0 / FOAM, 1.0); var st := PackedFloat32Array()
	for s in _stamps: st.append_array([s.x - c.x, s.y - c.y, s.z, s.w])
	job.stamps = st; var pf := OceanGpu.floats([c.x, c.y, tx, dt, exp(-dt / 1.7), exp(-dt / 7.5), 1.0 - exp(-dt * 0.5), 0]); pf.append_array(PackedInt32Array([int(sh.x), int(sh.y), _stamps.size(), 0]).to_byte_array()); job.foam = pf; _stamps.clear()
	job.g = PackedFloat32Array([Sim.quiet, Sim.quiet_x, Sim.zone, 0.0, Sim.time, 0, dt, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]).to_byte_array(); var wv := Sim.wave_a.to_byte_array(); wv.append_array(Sim.wave_b.to_byte_array()); wv.append_array(wv.duplicate()); job.waves = wv
	# wake: the ribbon gets wider with its age
	c = rest; wake_rect = Vector4(c.x, c.y, 1.0 / WAKE, 1.0); while _nodes.size() and _nodes[0].t > LIFE: _nodes.pop_front()
	var nd := PackedFloat32Array(); var tail := false
	if _head and _nodes.size() and _nodes[-1].id == _strip and _nodes[-1].p.distance_to(_head.p) > 0.02: _head.s = _path + _nodes[-1].p.distance_to(_head.p); _head.id = _strip; _nodes.append(_head); tail = true
	var n := _nodes.size(); nd.resize(n * 8); var pv: Dictionary = {}
	for i in n:
		var e: Dictionary = _nodes[i]; e.t += dt; var nx: Dictionary = _nodes[i + 1] if i + 1 < n and _nodes[i + 1].id == e.id else e; var pr: Dictionary = pv if pv and pv.id == e.id else e; var d: Vector2 = ((nx.p as Vector2) - pr.p).normalized(); var o := i * 8; var hw: float = e.w * 0.3 + 0.9 * e.w * (1.0 - exp(-e.t / 0.4)) + 0.26 * e.t
		if pr == e: d = Vector2.ZERO
		nd[o] = e.p.x - c.x; nd[o + 1] = e.p.y - c.y; nd[o + 2] = e.s; nd[o + 3] = hw; nd[o + 4] = e.t; nd[o + 5] = e.k; nd[o + 6] = d.x; nd[o + 7] = d.y
		if e.t > LIFE * 0.45 and not e.has("old"): e.old = true; if i % 3 == 0: add_foam(e.p, hw * 0.9, 0.42 * e.k)
		pv = e
	job.path = _head.s if tail else _path
	if tail: _nodes.pop_back()
	job.nodes = nd; job.n = n; RenderingServer.call_on_render_thread(_run.bind(job))
	RenderingServer.global_shader_parameter_set(&"g_ripple_rect", rip_rect)

func _start() -> void:
	var rd := OceanGpu.rd(); var f := RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT; var t := func(n: int) -> RID: return OceanGpu.tex(n, n, f)
	var s_r: RID = _r.s_r; var s_f: RID = _r.s_f; var s_w: RID = _r.s_w
	_r = {"ra": t.call(_rn), "rb": t.call(_rn), "rp": t.call(_rn), "fa": t.call(_fn), "fb": t.call(_fn), "wp": t.call(_wn), "s_r": s_r, "s_f": s_f, "s_w": s_w}
	_r.bs = rd.storage_buffer_create(64 * 16); _r.bn = rd.storage_buffer_create((NODES + 1) * 32); _r.ub = rd.uniform_buffer_create(80); _r.wt = OceanGpu.tex(8, 4, RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT); _r.smp = OceanGpu.sampler(false, true)
	_r.fp = t.call(_fn)
	_r.p_r = rd.compute_pipeline_create(s_r); _r.p_f = rd.compute_pipeline_create(s_f); _r.p_w = rd.compute_pipeline_create(s_w)
	for k: Array in [["r_ab", "ra", "rb"], ["r_ba", "rb", "ra"], ["r_ap", "ra", "rp"], ["r_bp", "rb", "rp"]]: _r[k[0]] = rd.uniform_set_create([OceanGpu.image(0, _r[k[1]]), OceanGpu.image(1, _r[k[2]])], s_r, 0)
	for k: Array in [["f_ab", "fa", "fb"], ["f_ba", "fb", "fa"]]: _r[k[0]] = rd.uniform_set_create([OceanGpu.image(0, _r[k[1]]), OceanGpu.image(1, _r[k[2]]), OceanGpu.buffer(2, _r.bs)], s_f, 0)
	var rs := RenderingServer; _r.gw = rd.uniform_set_create([OceanGpu.buffer(0, _r.ub, RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER), OceanGpu.sampled(1, _r.smp, _r.wt), OceanGpu.sampled(2, _r.smp, rs.texture_get_rd_texture(Sim.table0.get_rid())), OceanGpu.sampled(3, _r.smp, rs.texture_get_rd_texture(Sim.table1.get_rid()))], s_f, 1)
	_r.w = rd.uniform_set_create([OceanGpu.image(0, _r.wp), OceanGpu.buffer(1, _r.bn)], s_w, 0); _r.cr = 0; _r.cf = 0; ripple.texture_rd_rid = _r.rp; foam.texture_rd_rid = _r.fp; wake.texture_rd_rid = _r.wp

func _run(job: Dictionary) -> void:
	if _r.is_empty(): return
	var rd := OceanGpu.rd(); var v := Vector3(_rn, _rn, 1)
	if job.get("clear_ripple", false): rd.texture_clear(_r.ra, Color(0, 0, 0, 0), 0, 1, 0, 1); rd.texture_clear(_r.rb, Color(0, 0, 0, 0), 0, 1, 0, 1)
	rd.buffer_update(_r.ub, 0, 80, job.g); rd.texture_update(_r.wt, 0, job.waves)
	if job.stamps.size(): var b: PackedByteArray = job.stamps.to_byte_array(); rd.buffer_update(_r.bs, 0, b.size(), b)
	if job.n: var b: PackedByteArray = job.nodes.to_byte_array(); rd.buffer_update(_r.bn, 0, b.size(), b)
	rd.capture_timestamp("Ocean buffers"); var l := rd.compute_list_begin(); var g := _rn / 8
	if job.ripple.size():
		rd.compute_list_bind_compute_pipeline(l, _r.p_r)
		for pc: PackedByteArray in job.ripple: rd.compute_list_bind_uniform_set(l, _r.r_ab if _r.cr == 0 else _r.r_ba, 0); rd.compute_list_set_push_constant(l, pc, pc.size()); rd.compute_list_dispatch(l, g, g, 1); rd.compute_list_add_barrier(l); _r.cr ^= 1
		var pc: PackedByteArray = job.ripple[-1]; pc.encode_s32(80, 0); pc.encode_s32(84, 0); pc.encode_s32(92, 1); rd.compute_list_bind_uniform_set(l, _r.r_ap if _r.cr == 0 else _r.r_bp, 0); rd.compute_list_set_push_constant(l, pc, pc.size()); rd.compute_list_dispatch(l, g, g, 1); rd.compute_list_add_barrier(l)
	g = _fn / 8; rd.compute_list_bind_compute_pipeline(l, _r.p_f); rd.compute_list_bind_uniform_set(l, _r.f_ab if _r.cf == 0 else _r.f_ba, 0); rd.compute_list_bind_uniform_set(l, _r.gw, 1); rd.compute_list_set_push_constant(l, job.foam, job.foam.size()); rd.compute_list_dispatch(l, g, g, 1); _r.cf ^= 1
	g = _wn / 8; var pw := OceanGpu.floats([WAKE / _wn, LIFE, job.path, 0]); pw.append_array(PackedInt32Array([job.n, 0, 0, 0]).to_byte_array()); rd.compute_list_bind_compute_pipeline(l, _r.p_w); rd.compute_list_bind_uniform_set(l, _r.w, 0); rd.compute_list_set_push_constant(l, pw, pw.size()); rd.compute_list_dispatch(l, g, g, 1); rd.compute_list_end()
	rd.texture_copy(_r.fb if _r.cf == 1 else _r.fa, _r.fp, Vector3.ZERO, Vector3.ZERO, Vector3(_fn, _fn, 1), 0, 0, 0, 0); rd.capture_timestamp("Ocean end")

func _stop() -> void:
	ripple.texture_rd_rid = RID(); foam.texture_rd_rid = RID(); wake.texture_rd_rid = RID(); var rd := OceanGpu.rd()
	for k in ["ra", "rb", "rp", "fa", "fb", "fp", "wp", "wt", "bs", "bn", "ub", "smp", "s_r", "s_f", "s_w"]: if _r.has(k) and (_r[k] as RID).is_valid(): rd.free_rid(_r[k])
	_r = {}
