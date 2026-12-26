class_name Gull extends Node3D
## GULL: drone of NAUTRA, 1.2 m. Its eye looks to +Z of this node. Place and heading come from the node transform.
## bank -1..1 (1 = leans to its left, +X), pitch -1..1 (1 = nose down, flies forward), warning 0..1 (light before the shot), broken 0..1 (0 to 0.3 soot and shaking, from 0.3 the parts fly away; at 1 all is gone).
## Public after each frame: muzzle (world place of the shot), eye (world place of the eye).

@export_range(-1.0, 1.0) var bank := 0.0
@export_range(-1.0, 1.0) var pitch := 0.0
@export_range(0.0, 1.0) var warning := 0.0
@export_range(0.0, 1.0) var broken := 0.0
@export var fan_speed := 1.0                       ## 0 = stands still, 1 = normal, 2 = fast
@export_range(0.0, 1.0) var wet := 0.8
@export var hover := true                          ## small own movement in the air
@export var far_distance := 28.0                   ## farther than this: simple body in one piece
@export var detail := 0                            ## 0 automatic, 1 far, 2 near
@export var impulse := Vector3(0, 0.6, -0.4)       ## direction in which the parts fly when it breaks (local, metres in the first second)
var muzzle := Vector3.ZERO; var eye := Vector3.ZERO
var mat: ShaderMaterial; var lens: ShaderMaterial
const FANS := {"fan_l": "wing_l", "fan_r": "wing_r", "fan_b": "tail"}
const WAY := {"wing_l": Vector3(1.9, 0.9, -0.4), "wing_r": Vector3(-1.7, 0.5, 0.5), "tail": Vector3(0.3, 0.7, -1.9), "brow": Vector3(-0.3, 1.7, 0.9), "eye": Vector3(0.5, 0.2, 1.6), "body": Vector3(0, -0.3, 0)}
var _p := {}; var _rest := {}; var _way := {}; var _axis := {}; var _far: MeshInstance3D; var _body := Node3D.new(); var _t := 0.0; var _spin := 0.0; var _b := 0.0; var _q := 0.0; var _blur: Array[MeshInstance3D] = []; var _seed := 0.0

func _ready() -> void:
	add_to_group("gull"); _seed = fposmod(float(get_instance_id()) * 0.618, 6.28); add_child(_body); var src := (load("res://machines/model/gull.glb") as PackedScene).instantiate(); mat = ShaderMaterial.new(); mat.shader = load("res://machines/mech.gdshader"); lens = ShaderMaterial.new(); lens.shader = mat.shader; lens.set_shader_parameter("lens", true)
	for n: String in ["albedo", "orm", "normal"]: mat.set_shader_parameter("t_" + n, load("res://machines/tex/gull_%s.png" % n))
	for m: ShaderMaterial in [mat, lens]: m.set_shader_parameter("t_drops", load("res://machines/tex/drops.png")); m.set_shader_parameter("drop_scale", 15.0)
	var r := RandomNumberGenerator.new(); r.seed = 3
	for c in src.find_children("*", "MeshInstance3D", true, false):
		var m := c as MeshInstance3D; var n := String(m.name); m.get_parent().remove_child(m); m.owner = null; _body.add_child(m); m.material_override = lens if n == "eye" else mat
		if n == "far": _far = m
		else: _p[n] = m; _rest[n] = m.position; _way[n] = Vector3(r.randf_range(-0.25, 0.25), r.randf_range(-0.1, 0.5), r.randf_range(-0.25, 0.25)) + (WAY.get(n, Vector3.ZERO) as Vector3); _axis[n] = Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized()
	src.free(); var ds := Shader.new()   # soft disc of the turning blades
	ds.code = "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled; uniform float a = 0.3; void fragment(){ vec2 p=UV*2.0-1.0; float r=length(p); float w=atan(p.y,p.x); ALBEDO=vec3(0.035,0.038,0.042)*(1.0+0.25*sin(w*5.0+TIME*3.0)); ALPHA=a*smoothstep(1.0,0.94,r)*smoothstep(0.12,0.22,r)*(0.75+0.25*sin(w*5.0+TIME*3.0)); }"
	for n: String in FANS: var q := MeshInstance3D.new(); var pm := PlaneMesh.new(); var s := 0.215 if n != "fan_b" else 0.127; pm.size = Vector2(s, s); q.mesh = pm; var m := ShaderMaterial.new(); m.shader = ds; q.material_override = m; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (_p[n] as Node3D).add_child(q); q.position.y = 0.008; _blur.append(q)
	update(0.0)

func _process(dt: float) -> void: update(dt)

func update(dt: float) -> void:
	_t += dt; _b += (bank - _b) * (1.0 - exp(-dt * 7.0)) if dt > 0.0 else bank - _b; _q += (pitch - _q) * (1.0 - exp(-dt * 7.0)) if dt > 0.0 else pitch - _q; _spin = fposmod(_spin + dt * 46.0 * fan_speed, TAU); var t := _t + _seed
	var sh := smoothstep(0.02, 0.3, broken); var hv := Vector3(sin(t * 1.3) * 0.02, sin(t * 2.1) * 0.03, 0) if hover else Vector3.ZERO; hv += Vector3(sin(t * 41.0), sin(t * 37.0), sin(t * 33.0)) * 0.012 * sh * (1.0 - broken)
	_body.transform = Transform3D(Basis(Vector3.BACK, -_b * 0.85 + sin(t * 1.7) * 0.03 * float(hover) + sh * 0.5 * sin(t * 9.0) * (1.0 - broken)) * Basis(Vector3.RIGHT, _q * 0.50 + sh * 0.25), hv)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null; var near := true
	if cam and detail == 0: near = cam.global_position.distance_to(global_position) * tan(deg_to_rad(cam.fov * 0.5)) / 0.52 < far_distance
	elif detail == 1: near = false
	near = near or broken > 0.3; _far.visible = not near; var fly := maxf(broken - 0.3, 0.0) / 0.7
	for n: String in _p:
		var m := _p[n] as MeshInstance3D; m.visible = near; var host: String = FANS.get(n, n); var bs := Basis.IDENTITY; var pos: Vector3 = _rest[n]
		if n == "wing_l" or n == "fan_l": bs = Basis(Vector3.RIGHT, (_q * 0.55 - _b * 0.45))       # rings tilt with the flight
		elif n == "wing_r" or n == "fan_r": bs = Basis(Vector3.RIGHT, (_q * 0.55 + _b * 0.45))
		elif n == "tail" or n == "fan_b": bs = Basis(Vector3.BACK, -_b * 0.6)
		if host != n: pos = (_rest[host] as Vector3) + bs * (pos - (_rest[host] as Vector3))
		if fly > 0.0:
			var tr := Transform3D(Basis(_axis[host], fly * 7.5), (_rest[host] as Vector3) + ((_way[host] as Vector3) + impulse) * fly * 1.35 + Vector3(0, -2.4, 0) * fly * fly); pos = tr * (pos - (_rest[host] as Vector3)); bs = tr.basis * bs; bs = bs.scaled(Vector3.ONE * maxf(1.0 - smoothstep(0.88, 1.0, fly), 0.001))
		if host != n: bs = bs * Basis(Vector3.UP, _spin * (1.0 if n == "fan_l" else -1.0) * (1.0 - fly))
		m.transform = Transform3D(bs, pos)
	var on := 1.0 - smoothstep(0.35, 0.6, broken); if broken > 0.02 and broken < 0.6: on *= 0.35 + 0.65 * float(sin(t * 57.0) + sin(t * 23.0) > 0.0)
	var pul := 0.75 + 0.25 * sin(t * (6.0 + 26.0 * warning)); lens.set_shader_parameter("warning", warning); lens.set_shader_parameter("light", on * lerpf(1.0, pul * 1.3, warning)); mat.set_shader_parameter("light", on * (0.9 + 11.0 * warning * pul)); mat.set_shader_parameter("broken", broken); mat.set_shader_parameter("wet", wet); lens.set_shader_parameter("broken", broken * 0.6)
	for q in _blur: (q.material_override as ShaderMaterial).set_shader_parameter("a", 0.42 * clampf(fan_speed, 0.0, 1.0) * (1.0 - smoothstep(0.1, 0.4, broken)))
	if is_inside_tree(): var g := _body.global_transform; muzzle = g * Vector3(0, -0.094, 0.31); eye = g * Vector3(0, 0, 0.334)

func test_view(v: String, st: Node3D) -> void:       # pictures for test_machines.gd
	broken = 0.0; warning = 0.0; bank = 0.0; pitch = 0.15; detail = 2; position = Vector3(0, 2, 0); rotation = Vector3.ZERO; hover = false; st.sea.position.y = 0.0; st._stage(2, Vector3(-0.5, 0.55, 0.65), 3.2, 12.0)
	match v:
		"front": st._look(Vector3(0.55, 1.98, 1.25), Vector3(0.03, 2.0, 0.02), 42.0)
		"back": st._look(Vector3(-0.8, 2.75, -1.15), Vector3(0, 2.0, -0.05), 42.0)
		"under": bank = 0.5; st._look(Vector3(0.35, 1.05, 0.95), Vector3(0, 2.0, 0.0), 48.0)
		"face": warning = 1.0; st._look(Vector3(0.16, 1.98, 0.86), Vector3(0.0, 1.99, 0.25), 36.0)
		"wing": st._look(Vector3(0.75, 2.42, 0.42), Vector3(0.33, 2.05, -0.02), 40.0)
		"dusk": warning = 0.8; bank = -0.4; st._stage(1, Vector3(-0.72, 0.12, -0.5), 3.0, 12.0, Color(1, 0.62, 0.40)); st._look(Vector3(0.75, 1.75, 1.4), Vector3(0, 2.0, 0), 44.0)
		"far": detail = 1; st._look(Vector3(0.9, 2.5, 1.3), Vector3(0, 2.0, 0), 42.0)
		"broken1", "broken2", "broken3": broken = {"broken1": 0.28, "broken2": 0.5, "broken3": 0.72}[v]; st._look(Vector3(1.5, 2.5, 2.3), Vector3(0, 2.05, 0), 42.0)
	for i in 3: update(0.0)
	await st._snap(v, 8)
