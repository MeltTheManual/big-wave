extends Node
## Measures the drawn water above the drawn board over a whole recorded ride: main.tscn plus a small flat camera above the deck that sees only the water (see the end of fragment() in water.gdshaderinc).
##   godot res://ocean/test_deck.tscn --resolution 480x270 --fixed-fps 60 -- --only=ocean,surfer --ride=auto --every=4 --csv=shots/ocean/deck.csv
## deck = highest water above the deck at 21 points between the rails, m (negative = dry). hid_* = how many of the 21 points the cameras of the rail pictures (2.3 m beside the board, 0.7 m above it, two places) and the game camera can not see because water stands in front:
## from the side of the low rail (14 points in the middle and at the high rail, then the 7 at the low rail), and from the side of the high rail (all 21).
const Shape := preload("res://surfer/board_shape.gd")
const W := 2.6                        ## m, side of the picture
const N := 130                        ## pixels: 2 cm each
var view := SubViewport.new(); var cam := Camera3D.new(); var surfer: Node; var n := 0; var rows: Array = []; var out: FileAccess; var last := -1.0; var clock := 0.0; var ended := false; var missing := 0

func _ready() -> void:
	process_priority = 95; add_child((load("res://main/main.tscn") as PackedScene).instantiate())
	view.size = Vector2i(N, N); view.use_hdr_2d = true; view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; view.msaa_3d = Viewport.MSAA_DISABLED; add_child(view); view.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = W; cam.near = 0.01; cam.far = 3.0; cam.cull_mask = 4; cam.current = true
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; cam.environment = e
	out = FileAccess.open("res://" + Shot.arg("csv", "shots/ocean/deck.csv"), FileAccess.WRITE); out.store_line("t,mode,speed,roll,sit,y01,b,deck,at_x,at_z,low_side,hid_low_mid,hid_low_rail,hid_high,hid_game")

func _process(_d: float) -> void:
	if surfer == null:
		for x: Node in get_tree().get_nodes_in_group("surfer"): if "board_transform" in x: surfer = x
		return
	if n == 0 and Shot.arg("old") != "": var o: Node = get_tree().get_first_node_in_group("ocean"); o.m_water.shader = load("res://ocean/_old/v4/tmp_old_water.gdshader"); o.m_near.shader = load("res://ocean/_old/v4/tmp_old_water_near.gdshader")      # compare with an older shader
	var live := Sim.native != null; clock = Sim.time if live else Sim._clock
	n += 1; if (n > int(Shot.arg("frames", "900"))) if live else (clock < last and n > 30): ended = true
	last = clock
	if ended: _report(); return
	var b: Transform3D = (surfer.get("board_transform") as Transform3D).orthonormalized()
	cam.global_transform = Transform3D(Basis(-b.basis.x, b.basis.z, b.basis.y), b.origin + b.basis.y * 0.75)
	if n > 40 and n % int(Shot.arg("every", "4")) == 0 and (Sim.rider.mode == &"ride" or Sim.rider.mode == &"tube"): _measure(b)

func _measure(b: Transform3D) -> void:
	var r := Sim.rider; var head := "%.3f,%s,%.1f,%.2f,%.2f,%.2f,%.2f" % [clock, r.mode, r.speed, rad_to_deg(asin(clampf(b.basis.x.dot(r.water_normal), -1, 1))), r.sit, r.y01, r.b]; var up := r.water_normal; var t := clock; var mode := r.mode; var sit := r.sit
	await RenderingServer.frame_post_draw
	var im := view.get_texture().get_image(); im.convert(Image.FORMAT_RGBAF); var d := im.get_data().to_float32_array(); var h := func(x: float, z: float) -> float: var c := d[(clampi(int((0.5 - z / W) * N), 0, N - 1) * N + clampi(int((0.5 - x / W) * N), 0, N - 1)) * 4]; return c - 2.0 if c > 0.2 else -9.0
	var worst := -9.0; var wx := 0.0; var wz := 0.0
	for s: float in [-0.92, -0.65, -0.38, -0.08, 0.22, 0.52, 0.80]:
		for q: float in [-0.7, 0.0, 0.7]: var x := q * Shape.half_width(s); var z := s * Shape.HALF; var e: float = h.call(x, z) - Shape.deck_y(x, z); if e > worst: worst = e; wx = q; wz = s
	var lb := b.affine_inverse(); var low := 1.0 if b.basis.x.dot(up) < 0.0 else -1.0; var hid := [0, 0, 0, 0]      # low side: middle and high rail | low rail | high side: all | game camera: all
	for k in 5:
		var sg := low if k % 2 == 0 else -low; var eye := Vector3(sg * 2.3, 0.7, -0.6 if k < 2 else 0.5) if k < 4 else lb * Sim.cam_transform.origin
		if k < 4: var wn := b.basis.inverse() * up; eye += wn * maxf(0.0, 0.35 - eye.dot(wn))       # in a hard turn this camera would dive: at least 35 cm above the water
		for s: float in [-0.92, -0.65, -0.38, -0.08, 0.22, 0.52, 0.80]:
			for q: float in [-0.7, 0.0, 0.7]:
				var x := q * Shape.half_width(s); var z := s * Shape.HALF; var p := Vector3(x, Shape.deck_y(x, z), z); var dir := eye - p; var len := Vector2(dir.x, dir.z).length(); var hide := false
				for i in range(1, 60):
					var f := i * 0.02 / len; var m := p + dir * f; if absf(m.x) > 1.25 or absf(m.z) > 1.25: break
					if h.call(m.x, m.z) > m.y + 0.004: hide = true; break
				if hide: hid[3 if k == 4 else (2 if k % 2 == 1 else (1 if q * low > 0.1 else 0))] += 1
	if worst < -1.0: missing += 1; return             # no water in the picture: a broken shader must not count as a dry deck
	rows.append([worst, hid[0] * 0.5, hid[1] * 0.5, hid[2] * 0.5, t, String(mode), wx, wz, sit, hid[3]]); out.store_line("%s,%.4f,%.2f,%.2f,%d,%d,%d,%d,%d" % [head, worst, wx, wz, int(low), hid[0], hid[1], hid[2], hid[3]])
func _report() -> void:
	set_process(false); await get_tree().process_frame; var q := func(a: Array, f: float) -> float: a.sort(); return a[int((a.size() - 1) * f)]
	for m: String in ["all", "sit", "ride", "tube"]:
		var sel := rows.filter(func(r: Array) -> bool: return m == "all" or (m == "sit" and r[8] > 0.5) or (r[5] == m and r[8] <= 0.5)); if sel.is_empty(): continue
		var c := func(i: int) -> Array: return sel.map(func(r: Array) -> float: return float(r[i]))
		var a: Array = c.call(0); var wet := a.filter(func(x: float) -> bool: return x > 0.0).size(); var l: Array = c.call(1); var lr: Array = c.call(2); var hh: Array = c.call(3); var sum := func(x: Array) -> float: return x.reduce(func(p: float, v: float) -> float: return p + v, 0.0) / x.size()
		print("DECK %-5s n %4d  above deck cm: worst %.1f  99%% %.1f  median %.1f  wet %.1f %%  | hidden from the low side: middle + high rail mean %.1f %% 99%% %.0f %%, low rail mean %.0f %% | from the high side mean %.1f %% 99%% %.0f %% | game camera mean %.1f %% 99%% %.0f %%" % [m, sel.size(), q.call(a, 1.0) * 100, q.call(a, 0.99) * 100, q.call(a, 0.5) * 100, 100.0 * wet / sel.size(), sum.call(l) / 0.14, q.call(l, 0.99) / 0.14, sum.call(lr) / 0.07, sum.call(hh) / 0.21, q.call(hh, 0.99) / 0.21, sum.call(c.call(9)) / 0.21, q.call(c.call(9), 0.99) / 0.21])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0]); for i in mini(4, rows.size()): print("DECK worst: ", rows[i])
	print("DECK pictures without water (must be 0): ", missing); out.close(); get_tree().quit()
