extends RefCounted
## Simple shapes of the grey test, all made in code. One place, so that the real models can replace them later.
const T := preload("tune.gd")
static var _glow_shader: Shader
static var _line_shader: Shader

static func paint(c: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal; m.rim_enabled = true; m.rim = 0.4; return m

static func light(c: Color, power := 3.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(c.r * power, c.g * power, c.b * power); m.disable_fog = true; return m

## A soft round light that always looks at the camera. Colour and strength come from the instance, so all of them share one material.
static func glow() -> ShaderMaterial:
	if _glow_shader == null:
		_glow_shader = Shader.new(); _glow_shader.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;
global uniform vec4 g_rider; instance uniform vec4 tint = vec4(1.0); instance uniform float ring = 0.0; varying vec3 v_w; varying flat float v_d;
void vertex() { float s = length(MODEL_MATRIX[0].xyz); vec3 o = MODEL_MATRIX[3].xyz, c = CAMERA_POSITION_WORLD; vec3 p = o + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * s; float d = max(length(o - c), 0.1), n = mix(1.0, clamp(max(d - 2.0 * s - 0.5, d * 0.35) / d, 0.1, 1.0), smoothstep(1.4, 2.6, s)); v_w = c + (p - c) * n; v_d = s > 1.4 ? d : 0.0; VERTEX = (VIEW_MATRIX * vec4(v_w, 1.0)).xyz; }
void fragment() { float r = length(UV - 0.5) * 2.0; float a = mix(0.55 * exp(-r * r * 7.0), smoothstep(0.80, 0.93, r) * smoothstep(1.0, 0.95, r) + 0.05 * smoothstep(0.3, 0.9, r) * smoothstep(1.0, 0.9, r), ring); float core = (1.0 - ring) * 1.6 * exp(-r * r * 90.0); a *= mix(smoothstep(1.0, 0.5, r), 1.0, ring); vec3 m = g_rider.xyz + vec3(0.0, 0.9, 0.0) - CAMERA_POSITION_WORLD, q = normalize(v_w - CAMERA_POSITION_WORLD); float e = length(m - q * dot(m, q)), man = v_d < length(m) - 0.6 ? 1.0 : 1.0 - 0.9 * smoothstep(1.4, 0.5, e); vec3 hue = tint.rgb.b > 0.9 ? vec3(0.36, 0.95, 0.86) : tint.rgb; ALBEDO = (hue * a + tint.rgb * core) * tint.a * man; }"
	var m := ShaderMaterial.new(); m.shader = _glow_shader; return m

## A thin beam along +z, length 1, that fades to its end.
static func beam() -> ShaderMaterial:
	if _line_shader == null:
		_line_shader = Shader.new(); _line_shader.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
instance uniform vec4 tint = vec4(1.0);
void fragment() { ALBEDO = tint.rgb * tint.a; }"
	var m := ShaderMaterial.new(); m.shader = _line_shader; return m

static func node(mesh: Mesh, mat: Material, parent: Node3D, shadow := false) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = mat; n.layers = 8; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(n); return n

static func box(parent: Node3D, mat: Material, size: Vector3, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = size; var n := node(b, mat, parent, true); n.position = at; n.rotation = turn; return n

static func ball(parent: Node3D, mat: Material, r: float, at: Vector3, squash := 1.0) -> MeshInstance3D:
	var b := SphereMesh.new(); b.radius = r; b.height = r * 2.0; b.radial_segments = 16; b.rings = 8; var n := node(b, mat, parent, true); n.position = at; n.scale = Vector3(1, squash, 1); return n

static func quad(parent: Node3D, mat: Material, size: float) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2.ONE; var n := node(q, mat, parent); n.scale = Vector3.ONE * size; n.extra_cull_margin = 2.0; return n

## A light rim around the body, so that it stands out before the dark land. It grows with the distance.
static func rim(m: Node3D) -> void:
	if _rim_shader == null:
		_rim_shader = Shader.new(); _rim_shader.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
void fragment() { float d = length(VERTEX); float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), mix(4.0, 2.4, smoothstep(12.0, 38.0, d))); ALBEDO = vec3(0.50, 0.66, 0.74) * f * mix(0.35, 0.95, smoothstep(10.0, 34.0, d)); }"
	var r := ShaderMaterial.new(); r.shader = _rim_shader; m.mat.next_pass = r
static var _rim_shader: Shader

## The Gull of machines/, with a light before its eye. +z = its nose.
static func gull(parent: Node3D, glow_mat: Material) -> Dictionary:
	var root := Node3D.new(); parent.add_child(root); var m: Node3D = (load("res://machines/gull.tscn") as PackedScene).instantiate(); m.hover = false; root.add_child(m); rim(m); var g := quad(root, glow_mat, 0.4); g.position = Vector3(0, -0.02, 0.42); return {"root": root, "model": m, "glow": g}

## The jet ski of machines/ with a guard: a simple dark figure on the seat places. +z = nose, origin on the water line.
static func jet(parent: Node3D, glow_mat: Material) -> Dictionary:
	var root := Node3D.new(); parent.add_child(root); var m: Node3D = (load("res://machines/rider.tscn") as PackedScene).instantiate(); m.beams = false; root.add_child(m); rim(m); var g := quad(root, glow_mat, 1.0); g.position = Vector3(0, 0.55, 1.75)
	var suit := paint(Color(0.055, 0.06, 0.07), 0.7); var visor := light(T.HURT, 0.9); var man := Node3D.new(); man.position = Vector3(0, 0.70, -0.30); root.add_child(man); var q: Dictionary = m.MARKS
	var at := func(n: String) -> Vector3: return (q[n] as Vector3) - man.position
	var hip := Vector3(0, 0.10, 0.0); var neck := Vector3(0, 0.62, 0.13); limb(man, suit, hip, neck, 0.17); var head := ball(man, suit, 0.145, at.call("look") + Vector3(0, 0.0, -0.05), 1.1); head.name = "head"; box(man, visor, Vector3(0.17, 0.045, 0.05), at.call("look") + Vector3(0, 0.02, 0.09))
	for k: String in ["l", "r"]:
		var x := 1.0 if k == "l" else -1.0; var sh := Vector3(0.21 * x, 0.55, 0.10); var hand: Vector3 = at.call("hand_" + k); var el := (sh + hand) * 0.5 + Vector3(0.10 * x, -0.07, -0.06); limb(man, suit, sh, el, 0.062); limb(man, suit, el, hand, 0.052)
		var foot: Vector3 = at.call("foot_" + k); var hp := Vector3(0.12 * x, 0.08, 0.0); var kn := Vector3(0.30 * x, 0.02, 0.34); limb(man, suit, hp, kn, 0.09); limb(man, suit, kn, foot, 0.07)
	return {"root": root, "model": m, "man": man, "glow": g}

## The gunboat of machines/, and the pieces of the glowing line that shows where its shells fall (two rows of 9).
## Where shells will fall: chevrons of light on the water that run to him. Drawn over the water, so that no small wave hides them.
static func chevrons() -> ShaderMaterial:
	var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
instance uniform vec4 tint = vec4(1.0); instance uniform float run = 0.0;
void fragment() { vec2 q = vec2(UV.x * 2.0 - 1.0, UV.y); float v = fract(q.y * 1.0 + abs(q.x) * 0.42 - run); float a = smoothstep(0.0, 0.10, v) * smoothstep(0.42, 0.14, v); float edge = smoothstep(1.0, 0.72, abs(q.x)); float core = exp(-q.x * q.x * 22.0) * 0.35; ALBEDO = tint.rgb * tint.a * (a * edge + core); }"
	var m := ShaderMaterial.new(); m.shader = sh; return m
static func search_beam() -> ShaderMaterial:
	var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float power = 1.0; varying vec3 wp;
float hs(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float ns(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(hs(i), hs(i + vec3(1, 0, 0)), f.x), mix(hs(i + vec3(0, 1, 0)), hs(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(hs(i + vec3(0, 0, 1)), hs(i + vec3(1, 0, 1)), f.x), mix(hs(i + vec3(0, 1, 1)), hs(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { float side = abs(dot(normalize(NORMAL), normalize(VIEW))); float t = clamp(UV.y * 2.0, 0.0, 1.0); float a = pow(side, 3.0) * pow(1.0 - t, 1.5) * smoothstep(0.0, 0.01, t); float mist = ns(wp * 0.9 + vec3(TIME * 0.7, 0.0, TIME)); float dust = smoothstep(0.80, 0.98, ns(wp * 7.0 + vec3(TIME * 1.6, TIME * 0.8, 0.0))); a *= 0.22 + 0.45 * mist * mist + 1.3 * dust * (1.0 - t); ALBEDO = vec3(1.0, 0.80, 0.52) * a * power * smoothstep(0.5, 3.0, -VERTEX.z); }"
	var m := ShaderMaterial.new(); m.shader = sh; return m
static func hound(parent: Node3D, glow_mat: Material) -> Dictionary:
	var root := Node3D.new(); parent.add_child(root); var m: Node3D = (load("res://machines/hound.tscn") as PackedScene).instantiate(); root.add_child(m); rim(m); var g := quad(root, glow_mat, 3.0); var line: Array = []; var b := PlaneMesh.new(); b.size = Vector2.ONE; var mat := chevrons()
	for i in 18: var x := node(b, mat, parent); x.extra_cull_margin = 2.0; x.visible = false; line.append(x)
	var c := CylinderMesh.new(); c.top_radius = 0.16; c.bottom_radius = 1.35; c.height = 36.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 32; c.rings = 6; m._cone.mesh = c; m._cone.material_override = search_beam(); m._spot.spot_angle = 4.2; m._spot.spot_range = 60.0   # a thin beam with dust: the wide cone looks like a flat strip before a bright sky
	return {"root": root, "model": m, "glow": g, "line": line}
static func limb(parent: Node3D, mat: Material, a: Vector3, b: Vector3, r: float) -> void:
	var c := CapsuleMesh.new(); c.radius = r; c.height = a.distance_to(b) + r * 2.0; c.radial_segments = 10; c.rings = 3; var n := node(c, mat, parent, true); n.position = (a + b) * 0.5; n.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
