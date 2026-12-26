extends Node3D
## FIGHT TEST of fx: the real joined fight with action's test player; a picture is taken shortly after each kind of event.
##   python tools/run.py --timeout=100 godot res://fx/test_fight.tscn --resolution 1280x720 --fixed-fps 60 -- --only=world,ocean,surfer --action=test --mode=free --player=both --seed=7 --mood=sunset --quality=2 --out=shots/fx/fight --len=60
##   --try=1 = my copy fx/_try.   --newglow=1 = the glow text that I propose for action/shapes.gd, set at run time only (docs/gauntlet/progress_fx.md)
const GLOW := "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;
global uniform vec4 g_rider; instance uniform vec4 tint = vec4(1.0); instance uniform float ring = 0.0; varying vec3 v_w; varying flat float v_d;
void vertex() { float s = length(MODEL_MATRIX[0].xyz); vec3 o = MODEL_MATRIX[3].xyz, c = CAMERA_POSITION_WORLD; vec3 p = o + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * s; float d = max(length(o - c), 0.1), n = mix(1.0, clamp(max(d - 2.0 * s - 0.5, d * 0.35) / d, 0.1, 1.0), smoothstep(1.4, 2.6, s)); v_w = c + (p - c) * n; v_d = s > 1.4 ? d : 0.0; VERTEX = (VIEW_MATRIX * vec4(v_w, 1.0)).xyz; }
void fragment() { float r = length(UV - 0.5) * 2.0; float a = mix(0.55 * exp(-r * r * 7.0), smoothstep(0.80, 0.93, r) * smoothstep(1.0, 0.95, r) + 0.05 * smoothstep(0.3, 0.9, r) * smoothstep(1.0, 0.9, r), ring); float core = (1.0 - ring) * 1.6 * exp(-r * r * 90.0); a *= mix(smoothstep(1.0, 0.5, r), 1.0, ring); vec3 m = g_rider.xyz + vec3(0.0, 0.9, 0.0) - CAMERA_POSITION_WORLD, q = normalize(v_w - CAMERA_POSITION_WORLD); float e = length(m - q * dot(m, q)), man = v_d < length(m) - 0.6 ? 1.0 : 1.0 - 0.9 * smoothstep(1.4, 0.5, e); vec3 hue = tint.rgb.b > 0.9 ? vec3(0.36, 0.95, 0.86) : tint.rgb; ALBEDO = (hue * a + tint.rgb * core) * tint.a * man; }"
var _seen := {}
var _wait: Array = []
var _n := 0
var _shards: Array = []
var _cut: Array = []
var _fx: Node
func _ready() -> void:
	process_priority = 20; var m: Node3D = (load("res://main/main.tscn") as PackedScene).instantiate(); add_child(m); for i in 10: await get_tree().process_frame
	_fx = (load("res://fx/_try/fx.tscn" if Shot.arg("try") != "" else "res://fx/fx.tscn") as PackedScene).instantiate(); m.add_child(_fx); _fx.apply_quality(int(Shot.arg("quality", "2"))); await _fx.warm_up(); if Shot.arg("newend") != "": await _fx.wreck_ready()
	for c in m.get_children(): if c.is_in_group(&"action"): c.queue_free()
	await get_tree().process_frame; var a: Node = (load("res://action/action.tscn") as PackedScene).instantiate(); m.add_child(a); a.event.connect(_on)
	if Shot.arg("newglow") != "": load("res://action/shapes.gd")._glow_shader.code = GLOW
	print("TRY fx loaded" if Shot.arg("try") != "" else "live fx"); await get_tree().create_timer(float(Shot.arg("len", "60"))).timeout; print("pictures ", _n); get_tree().quit()
func _on(type: StringName, _d: Dictionary) -> void:
	if type == &"hound_bang" and _d.get("big", false): # the end of the Hound; --newend=1 shows my proposal for action/hound.gd at run time
		if Shot.arg("newend") != "":
			var A: Node = get_tree().get_first_node_in_group(&"action")
			for e in A.enemies: if e.kind == &"hound": _shards = e.parts.shards; _fx.wreck(&"hound", e.parts.root.global_transform, e.vel * 0.4 + A.anchor_v)
			_fx.column(_d.pos, A.anchor_v, 16.0)
		for n: int in [3, 12, 24, 40, 60, 85, 110, 140]: _wait.append([n, "end_%03d" % n, Sim.time])
		get_tree().create_timer(3.5).timeout.connect(func() -> void: get_tree().quit())
	var k: int = _seen.get(type, 0); _seen[type] = k + 1
	if k < int(Shot.arg("each", "2")): _wait.append([4 + 5 * k, "%s_%d" % [type, k], Sim.time])
	if type in [&"kill", &"blast", &"dash"] and k < 5: for n: int in [14, 45, 80]: _wait.append([n, "%s_%d_late%d" % [type, k, n], Sim.time])
func _process(_d: float) -> void:
	for x in _shards: x.visible = false
	var B: Node = get_tree().get_first_node_in_group(&"action") if Shot.arg("newend") != "" else null
	if B: # proposal for the Gull: the model goes away, real pieces fly
		for w in B.wrecks: if w.kind == &"gull" and not _cut.has(w): _cut.append(w); _fx.wreck(&"gull", w.parts.root.global_transform, w.vel + B.anchor_v); w.parts.model.visible = false
		for w in _cut.duplicate(): if not B.wrecks.has(w): w.parts.model.visible = true; _cut.erase(w)
	for w in _wait.duplicate():
		w[0] -= 1
		if w[0] <= 0: _wait.erase(w); _snap(w[1], w[2])
func _snap(n: String, t: float) -> void:
	_n += 1; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://%s_%s.png" % [Shot.arg("out", "shots/fx/fight"), n]); print("PIC ", n, " at ", snappedf(t, 0.01))
