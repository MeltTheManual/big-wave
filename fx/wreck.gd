extends RefCounted
## WRECK - few big pieces of a broken machine that one can know: tower, bow, engine, gun. Real parts of the model, with a glowing cut. They turn, smoke and fall into the sea.
## Meshes are built once by build(): action asks for it before the fight, so nothing stops when the first machine breaks.
const G := 9.5
## kind -> model file and pieces: names of the parts, cut plane (direction, place), way out, size of the glowing band
const KINDS := {
	&"hound": ["res://machines/model/hound.glb", 0.8, [[["hull"], Vector4(0.0, 0.12, 0.99, 2.2), Vector3(0.5, 9.0, 6.5)], [["mast", "radar"], Vector4(0, 1, 0, -99), Vector3(-3.0, 14.0, 1.0)], [["engine", "nozzle_l", "nozzle_r"], Vector4(0.2, 0.1, -0.97, -1.2), Vector3(4.5, 11.0, -4.0)], [["turret", "gun", "barrel"], Vector4(0, 1, 0, -99), Vector3(-5.5, 12.0, 3.5)]]],
	&"rider": ["res://machines/model/rider.glb", 0.32, [[["hull"], Vector4(0.0, 0.1, 0.99, 0.25), Vector3(1.0, 5.0, 3.0)], [["hull"], Vector4(0.0, 0.1, -0.99, -0.35), Vector3(-1.0, 4.0, -2.5)], [["hood", "bars"], Vector4(0, 1, 0, -99), Vector3(-2.5, 7.5, 0.5)]]],
	&"gull": ["res://machines/model/gull.glb", 0.10, [[["wing_l", "fan_l"], Vector4(0.98, 0, 0.2, 0.04), Vector3(3.5, 3.0, 0.5)], [["wing_r", "fan_r"], Vector4(-0.98, 0, 0.2, 0.04), Vector3(-3.5, 3.5, 0.0)], [["body", "tail", "brow"], Vector4(0, 1, 0, -99), Vector3(0.0, 1.5, 1.0)]]]}
const SETS := {&"hound": 1, &"rider": 2, &"gull": 4}
var F
var _sets := {}                 ## kind -> Array of sets, a set = Array of pieces {node, mats, way, vel, turn, t, on, smoke, hot}
var _next := {}
var live := 0

func build(f, kinds: Array) -> void:
	F = f
	for kind: StringName in kinds:
		if _sets.has(kind): continue
		var d: Array = KINDS[kind]; var scene: Node = (load(d[0]) as PackedScene).instantiate(); var sets: Array = []
		for n in int(SETS[kind]):
			var pieces: Array = []
			for p: Array in d[2]:
				var root := Node3D.new(); root.name = "Wreck_" + kind; root.visible = false; F.add_child(root); var m := ShaderMaterial.new(); m.shader = load("res://fx/shaders/wreck.gdshader"); m.set_shader_parameter(&"size", d[1]); m.set_shader_parameter(&"cut", p[1]); var mid := Vector3.ZERO; var parts: Array = []
				for q: String in p[0]:
					var src := scene.find_child(q, true, false) as MeshInstance3D; if src == null: continue
					var x := MeshInstance3D.new(); x.mesh = src.mesh; x.material_override = m; x.layers = 8; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(x); var t := Transform3D.IDENTITY; var o: Node = src
					while o != scene and o is Node3D: t = (o as Node3D).transform * t; o = o.get_parent()
					x.transform = t; parts.append(x); var a := src.mesh.get_aabb(); var c := a.get_center(); if (p[1] as Vector4).w > -50.0 and q == "hull": c.z = lerpf(c.z, a.end.z if (p[1] as Vector4).z > 0.0 else a.position.z, 0.62)
					mid += t * c
				mid /= maxf(parts.size(), 1.0); for x: MeshInstance3D in parts: x.position -= mid   # it turns round its own middle
				F._mats.append(m); pieces.append({"root": root, "mat": m, "mid": mid, "way": p[2], "vel": Vector3.ZERO, "turn": Vector3.UP, "t": 0.0, "on": false, "big": float(d[1])})
			sets.append(pieces)
		_sets[kind] = sets; _next[kind] = 0; scene.free()
	F.refresh_light()

func wreck(kind: StringName, at: Transform3D, v: Vector3) -> void:
	if not _sets.has(kind): build(F, [kind])
	var i: int = _next[kind]; _next[kind] = (i + 1) % (_sets[kind] as Array).size()
	for p: Dictionary in _sets[kind][i]:
		var b := at.basis.orthonormalized(); p.on = true; p.t = 0.0; p.root.transform = Transform3D(at.basis, at * (p.mid as Vector3)); p.root.visible = true; p.vel = Vector3(v.x, clampf(v.y, -2.0, 1.0), v.z) + b * (p.way as Vector3) * (0.85 + 0.3 * F._r()) * Vector3(1, 0, 1) + Vector3.UP * (p.way as Vector3).y * (0.50 + 0.16 * F._r()); p.turn = Vector3(F._g(), F._g(), F._g()).normalized() * (1.6 + 1.6 * F._r()) / sqrt(maxf(p.big, 0.15)); p.mat.set_shader_parameter(&"heat", 1.0); live += 0 if live > 90 else 1

## Behind the loading picture: every piece is drawn once, so its shader is ready.
func show_once(cam: Transform3D) -> void:
	for k in _sets: for s: Array in _sets[k]: for p: Dictionary in s: p.root.transform = Transform3D(Basis.IDENTITY, cam * Vector3(0, 0, -25.0)); p.root.visible = true

func clear() -> void:
	live = 0
	for k in _sets: for s: Array in _sets[k]: for p: Dictionary in s: p.on = false; p.root.visible = false

func update(d: float) -> void:
	if live == 0 or d <= 0.0: return
	live = 0
	for k in _sets:
		for s: Array in _sets[k]:
			for p: Dictionary in s:
				if not p.on: continue
				live += 1; p.t += d; p.vel += Vector3.DOWN * G * d; var r: Node3D = p.root; r.position += p.vel * d; var w: Vector3 = p.turn; r.basis = r.basis.rotated(w.normalized(), w.length() * d); p.mat.set_shader_parameter(&"heat", exp(-p.t * 0.75))
				F.act.smoke(r.position, p.vel, clampf(0.18 + p.big * 0.42, 0.0, 1.0) * exp(-p.t * 0.5))
				var q: Vector3 = r.position; var sea := -1.0
				if Sim.native: sea = F.act.floor_at(q)
				if (p.vel.y < 0.0 and q.y < sea - 0.3 * p.big) or p.t > 5.0: p.on = false; r.visible = false; if p.t < 5.0: F.act.splash_big(Vector3(q.x, sea, q.z), p.vel, clampf(p.big * 2.2, 0.3, 2.2))
