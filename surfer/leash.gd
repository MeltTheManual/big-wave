extends MeshInstance3D
## The leash: a Verlet cord from the cuff on the rear ankle to the plug of the board. It keeps loose curves like real urethane: hangs under the surface at rest, trails in a wavy line on the water in a ride, flies in the air.
const Shape := preload("res://surfer/board_shape.gd")
const N := 18
const LEN := 1.55
var x := PackedVector3Array()
var o := PackedVector3Array()
var _new := true
var _t := 0.0
func _init() -> void:
	x.resize(N); o.resize(N); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rows := 120; var sides := 8
	for i in rows + 1: for j in sides + 1: st.set_uv(Vector2(float(j) / sides, float(i) / rows)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(cos(TAU * j / sides), sin(TAU * j / sides), float(i) / rows))
	for i in rows: for j in sides: var a := i * (sides + 1) + j; var b := a + sides + 1; for k in [a, b, a + 1, a + 1, b, b + 1]: st.add_index(k)
	mesh = st.commit(); layers = 2; custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0); var m := ShaderMaterial.new(); m.shader = load("res://surfer/leash.gdshader"); material_override = m; top_level = true
func again() -> void: _new = true
## All in axes that move with the rider (org), so high speed does not matter. ankle = end at the cuff, out = way out of the cuff.
func follow(dt: float, org: Vector3, vel: Vector3, ankle: Vector3, out: Vector3, board: Transform3D, wp: Vector3, wn: Vector3) -> void:
	var a := ankle - org; var bx := board.basis; var y0 := Shape.deck_y(0.0, -0.88); var plug := board * Vector3(0, y0 + 0.004, -0.88) - org; var edge := board * Vector3(0, Shape.deck_y(0.0, -0.92) + 0.003, -0.940) - org; var back := -bx.z; var right := -bx.x; var inv := board.affine_inverse(); var calm := 1.0 - smoothstep(0.6, 4.0, vel.length()); _t += dt
	if _new:
		for i in N: var t := float(i) / (N - 1); x[i] = a.lerp(plug, t) + (back * 0.30 + right * 0.24 - Vector3.UP * 0.10) * sin(PI * t) + right * 0.12 * sin(TAU * 1.5 * t); o[i] = x[i]
		_new = false
	var seg := LEN / (N - 1); var n := clampi(ceili(dt / 0.009), 1, 4); var h := dt / n; var sp := vel.length()
	for s in n:
		for i in range(1, N - 2):
			var p := x[i]; var v := (p - o[i]) / h; var u := float(i) / (N - 1); var dep := -(p + org - wp).dot(wn); var g := Vector3(0, -9.81, 0); var k := 1.0; var flow := -vel
			if dep > -0.01:      # in the water: it nearly floats, deeper in the middle when he rests. The flow is never even, so the line meanders
				var want := lerpf(0.015, 0.10 + 0.20 * sin(PI * u), calm); g = wn * clampf((dep - want) * 40.0, -7.0, 9.0); k = lerpf(6.0, 3.0, calm)
				var side := right * (sin(u * 9.0 - _t * 5.3) + 0.6 * sin(u * 17.0 - _t * 8.1 + 1.0)); flow += side * (0.12 * minf(sp, 12.0) + 0.05) + wn * 0.05 * minf(sp, 12.0) * sin(u * 13.0 - _t * 9.0)
				g += (right * (0.55 + 0.9 * sin(u * 10.5 + 0.4)) + back * 0.35) * calm        # the memory of its curl
			v += (g + (flow - v) * k) * h; v = v.limit_length(26.0); o[i] = p; x[i] = p + v * h
		for it in 9:
			x[0] = a; x[N - 1] = plug; x[N - 2] = edge; x[1] = x[1].lerp(a + out * seg, 0.35)
			for i in N - 2:
				var d := x[i + 1] - x[i]; var l := maxf(d.length(), 1e-5)
				if l > seg: d *= (l - seg) / l * 0.5; if i > 0: x[i] += d
				if l > seg and i + 1 < N - 2: x[i + 1] -= (x[i + 1] - x[i]) * ((l - seg) / l * 0.5)
			for i in range(0, N - 2):       # no sharp folds: a thick cord bends in a wide curve
				var d := x[i + 2] - x[i]; var l := maxf(d.length(), 1e-4); var need := seg * 1.62
				if l < need:
					d *= (need - l) / l * 0.22
					if i > 0: x[i] -= d
					if i + 2 < N - 2: x[i + 2] += d
					if i + 1 < N - 2: x[i + 1] = x[i + 1].lerp((x[i] + x[i + 2]) * 0.5, 0.10)
		for i in range(1, N - 2):       # stay out of the board: on the deck when it came from above, else beside the rail
			var q := inv * (x[i] + org); var hw := Shape.half_width(clampf(q.z / Shape.HALF, -1.0, 1.0)) + 0.006
			if absf(q.z) < Shape.HALF and absf(q.x) < hw:
				var top := Shape.stand_y(q.x, q.z) + 0.006; var bot := Shape.bottom_y(q.z / Shape.HALF) - 0.006
				if q.y >= top or q.y <= bot: continue
				if (inv * (o[i] + org)).y > top - 0.03: q.y = top
				else: q.x = (hw if q.x > 0.0 else -hw)
				x[i] = board * q - org; o[i] = o[i].lerp(x[i], 0.35)
	global_transform = Transform3D(Basis.IDENTITY, org); (material_override as ShaderMaterial).set_shader_parameter(&"pts", x)
