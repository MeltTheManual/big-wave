extends Node3D
## Test of fx/ alone: a moving stand-in sea from the shared wave model, a simple board and rider, sun and sky. With --ocean=1 the real ocean is used when it exists.
var _cam: Camera3D
var _board: Node3D
func _ready() -> void:
	process_priority = 10
	get_window().borderless = true; get_window().size = Vector2i(1920, 1080); add_to_group("test"); _cam = Camera3D.new(); _cam.far = 6000.0; _cam.near = 0.1; add_child(_cam); _cam.current = true; _cam.add_to_group("main_camera")
	var e := Environment.new(); var we := WorldEnvironment.new(); we.environment = e; add_child(we); var ps := PhysicalSkyMaterial.new(); ps.energy_multiplier = 3.2; ps.turbidity = 3.0; ps.ground_color = Color(0.10, 0.22, 0.30); var sky := Sky.new(); sky.sky_material = ps; e.sky = sky; e.background_mode = Environment.BG_SKY; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.0; e.glow_enabled = true; e.glow_intensity = 0.35; e.fog_enabled = true; e.fog_density = 0.0004; e.fog_light_color = Color(0.72, 0.78, 0.84); e.fog_sky_affect = 0.0
	var l := DirectionalLight3D.new(); add_child(l); l.look_at_from_position(Sim.SUN_DIR * 10.0, Vector3.ZERO); l.light_color = Color(1.0, 0.89, 0.74); l.light_energy = 2.2; l.shadow_enabled = true; l.directional_shadow_max_distance = 120.0
	var real := Shot.arg("real") != ""   # --real=1: with the real ocean and surfer when they exist
	if (real or Shot.arg("ocean") != "") and ResourceLoader.exists("res://ocean/ocean.tscn"): add_child((load("res://ocean/ocean.tscn") as PackedScene).instantiate())
	else: _sea()
	_board = Node3D.new(); add_child(_board); _part(_board, BoxMesh.new(), Vector3(0.47, 0.05, 1.85), Vector3(0, 0.03, 0), Color(0.85, 0.82, 0.78)); _part(_board, CapsuleMesh.new(), Vector3(0.36, 0.75, 0.30), Vector3(0, 0.75, 0), Color(0.55, 0.36, 0.25))
	if real and ResourceLoader.exists("res://surfer/surfer.tscn"): _board.visible = false; add_child((load("res://surfer/surfer.tscn") as PackedScene).instantiate())
	if Shot.arg("mem2") != "": await _mem_steps(); get_tree().quit(); return
	if Shot.arg("nofx") == "": var fx := (load("res://fx/fx.tscn") as PackedScene).instantiate(); add_child(fx); fx.apply_quality(int(Shot.arg("level", "3"))); await fx.warm_up()
	if Shot.arg("mem") != "":
		await get_tree().create_timer(1.0).timeout; print("TOTAL MB ", Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, " tex ", Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, " buf ", Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0)
		get_tree().quit()
	if Shot.arg("side") != "": _side = float(Shot.arg("side"))
var _side := 0.0
func _part(p: Node3D, m: Mesh, s: Vector3, o: Vector3, c: Color) -> void:
	var i := MeshInstance3D.new(); i.mesh = m; if m is BoxMesh: m.size = s
	else: i.scale = s
	i.position = o; var k := StandardMaterial3D.new(); k.albedo_color = c; k.roughness = 0.5; i.material_override = k; i.layers = 2; p.add_child(i)
func _sea() -> void:
	var m := PlaneMesh.new(); m.size = Vector2(2, 2); m.subdivide_width = 700; m.subdivide_depth = 500; var i := MeshInstance3D.new(); i.mesh = m; i.extra_cull_margin = 16000.0; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.layers = 4; add_child(i); var s := Shader.new()
	s.code = "shader_type spatial; render_mode cull_disabled;\n#include \"res://core/waves.gdshaderinc\"\nvarying vec3 wn; varying vec4 w; varying vec2 rr;\nvoid vertex(){ vec2 q=VERTEX.xz; vec2 r=vec2(sign(q.x)*pow(abs(q.x),2.6)*1500.0,sign(q.y)*pow(abs(q.y),1.9)*420.0)+floor(g_rider.xz); int i=waveCell(r); if(i>=0){ WaveS s=waveEval(r,waveA(i),waveB(i),g_time.x); VERTEX=s.pos; wn=s.n; w=vec4(s.foam,s.sunPath,s.y01*smoothstep(2.0,6.0,s.H),s.b); } else { VERTEX=vec3(r.x,0.0,r.y); wn=vec3(0.0,1.0,0.0); w=vec4(0.0,99.0,0.0,0.0); } rr=r; NORMAL=wn; }\nvoid fragment(){ vec3 n=wn; float f=1.0-smoothstep(10.0,90.0,length(VERTEX)); n.x+=(gnoise(rr*1.3+g_time.x*0.4)*0.16+gnoise(rr*4.1)*0.12)*f; n.z+=(gnoise(rr*1.7-g_time.x*0.4+9.0)*0.16+gnoise(rr*3.7+4.0)*0.12)*f; float foam=clamp(w.x*(0.6+0.8*gnoise(rr*0.9)+0.5*gnoise(rr*3.0)),0.0,1.0); float g=exp(-w.y*0.40)*smoothstep(0.25,1.0,w.z); ALBEDO=mix(vec3(0.006,0.06,0.09),vec3(0.75),foam); EMISSION=(1.0-foam)*g*vec3(0.02,0.42,0.40)*0.9; ROUGHNESS=mix(mix(0.6,0.14,f),0.8,foam); NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n)*(FRONT_FACING?1.0:-1.0),0.0)).xyz); }"
	var mat := ShaderMaterial.new(); mat.shader = s; i.material_override = mat
var _ab := {}; var _abf := 0; var _abv: Array = []
## --ab=2.5: stops the game after 2.5 s and measures the GPU time of each part of fx in this frozen picture, against nothing. It takes the 15th percentile, because other programs use the card too.
func _ab_step() -> void:
	var rid := get_viewport().get_viewport_rid(); var fx := get_node_or_null("Fx"); if fx == null or (_abf == 0 and Sim._clock < float(Shot.arg("start", "0")) + float(Shot.arg("ab"))): return
	var parts: Array = [null]; for c in fx.get_children(): if c is MultiMeshInstance3D: parts.append(c)
	if _abf == 0: RenderingServer.viewport_set_measure_render_time(rid, true); Sim.paused = true; for p in parts: _abv.append(p != null and p.visible)
	_abf += 1; var n := parts.size() + 1; var j := (_abf / 5) % n; var k := _abf % 5   # j = 0 nothing, 1.. one part, n-1 all
	if k == 0: for i in range(1, parts.size()): parts[i].visible = _abv[i] and (j == i or j == n - 1)
	if k >= 3: if not _ab.has(j): _ab[j] = []
	if k >= 3: _ab[j].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	if _abf == n * 5 * 45:
		var o := "AB t=%.1f " % Sim.time; var v := {}
		for i in n: var s: Array = _ab[i]; s.sort(); v[i] = s[int(s.size() * 0.15)]
		o += "nothing %.2f  " % v[0]
		for i in range(1, n): if i == n - 1 or _abv[i]: o += "%s %.2f  " % ["ALL" if i == n - 1 else String(parts[i].name), v[i] - v[0]]
		print(o, "tex MB ", int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0)); get_tree().quit()
var _last_us := 0
var _us: Array[int] = []; var _worst := 0
## --cpu=60: runs the script part of fx by hand and prints how long it takes (microseconds), over so many seconds of game.
func _cpu_step(d: float) -> void:
	var fx := get_node_or_null("Fx"); if fx == null: return
	fx.set_process(false); var t0 := Time.get_ticks_usec(); fx._process(d); var u := Time.get_ticks_usec() - t0; _us.append(u); if u > _worst and _us.size() > 30: _worst = u; print("CPU new worst ", u, " us at ", snappedf(Sim._clock, 0.01))
	if _us.size() > int(float(Shot.arg("cpu")) * 60.0): _us.sort(); print("CPU median ", _us[_us.size() / 2], " us, p95 ", _us[int(_us.size() * 0.95)], " p99 ", _us[int(_us.size() * 0.99)], " max ", _us[-1]); get_tree().quit()
func _process(_d: float) -> void:
	if Shot.arg("ab") != "": _ab_step()
	if Shot.arg("cpu") != "": _cpu_step(_d)
	if Shot.arg("hitch") != "": # prints every frame that took longer than so many ms, with the time in the ride
		var now := Time.get_ticks_usec(); if _last_us > 0 and Shot._t > 3.0 and now - _last_us > float(Shot.arg("hitch")) * 1000.0: print("HITCH ", snappedf(Sim._clock, 0.01), " s: ", (now - _last_us) / 1000, " ms")
		_last_us = now
	if Shot.arg("only") != "": # shows only one part of fx, for example --only=Fx1veil
		for c in get_node("Fx").get_children(): if c is MultiMeshInstance3D and not String(c.name).begins_with(Shot.arg("only")): c.visible = false
	_cam.global_transform = Sim.cam_transform; _cam.fov = Sim.cam_fov_deg; _board.global_transform = Transform3D(Sim.rider.basis, Sim.rider.pos)
	if _side != 0.0: # second camera: looks at him from another side (degrees around him)
		var p := Sim.rider.pos + Vector3.UP * 1.5; var o := (Sim.cam_transform.origin - p); o.y = 0; _cam.look_at_from_position(p + o.normalized().rotated(Vector3.UP, deg_to_rad(_side)) * float(Shot.arg("dist", "8")) + Vector3.UP * float(Shot.arg("up", "1.2")), p)
	if Shot.arg("eye") != "": # free camera: place and target relative to (x of the rider, 0, crest of the nearest big wave): --eye=x,y,z --at=x,y,z
		var a := Shot.arg("eye").split_floats(","); var b := Shot.arg("at", "0,4,0").split_floats(","); var z := 0.0; var best := 1e9
		for i in 8: if Sim.wave_a[i * 4 + 1] > 3.0 and absf(Sim.wave_a[i * 4] - Sim.rider.pos.z) < best: best = absf(Sim.wave_a[i * 4] - Sim.rider.pos.z); z = Sim.wave_a[i * 4]
		var o := Vector3(Sim.rider.pos.x, 0, z); _cam.look_at_from_position(o + Vector3(a[0], a[1], a[2]), o + Vector3(b[0], b[1], b[2])); _cam.fov = float(Shot.arg("fov", "60")); Sim.cam_transform = _cam.global_transform

## --mem2=1: why does fx cost more video memory in this empty scene than in the game? Switches the parts on one after the other.
func _mem_steps() -> void:
	var say := func(w: String) -> void:
		for i in 12: await get_tree().process_frame
		print("MEM2 %-40s total %.1f  textures %.1f" % [w, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	await say.call("without fx"); var hold: Array = []
	for n in ["finger_p", "finger_n", "clump_p", "clump_n", "mist_p", "mist_n", "sheet"]: hold.append(load("res://fx/tex/%s.png" % n)); await say.call("+ " + n)
	var fx: Node3D = (load("res://fx/fx.tscn") as PackedScene).instantiate(); fx.process_mode = Node.PROCESS_MODE_DISABLED; add_child(fx); fx.apply_quality(3); var parts: Array = []; var lens: Array = []
	for c in fx.get_children():
		if c is MultiMeshInstance3D: parts.append(c); c.visible = false
		elif c is CanvasLayer: lens.append(c); c.visible = false
	await say.call("fx loaded, nothing drawn"); fx.get_node("Fx2wave_drop").visible = true; await say.call("+ drops (no depth or screen texture)")
	for c in parts: c.visible = true
	await say.call("+ all 3D parts (read the depth texture)")
	for c in lens:
		c.visible = true
		for k in c.get_children(): k.visible = true
	await say.call("+ lens (reads the screen texture)")
