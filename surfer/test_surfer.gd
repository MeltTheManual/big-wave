extends Node3D
## Test stage of the surfer: sky, sun, simple water. Arguments after "--":
##   --ride=auto|drive --start=s       recorded ride with the game camera
##   --plan=file.json                  list of pictures: {"t": s, "name": "..", "set": {rider values}, "cam": [az, el, dist, height, target], "fov": deg}. Saves shots/surfer/<name>.png and quits
##   --cam=az,el,dist,target           near camera on a ride. target: hips head feet hand_l hand_r board
##   --check=1                         no pictures: measures foot distance, joint speed and penetration over the ride, prints JSON
const Rig := preload("res://surfer/rig.gd")
const Shape := preload("res://surfer/board_shape.gd")
var surfer: Node3D; var cam := Camera3D.new(); var sea := MeshInstance3D.new(); var plan: Array = []; var fake: RefCounted; var t := 0.0; var near := PackedStringArray(); var busy := false; var _dump: Array = []; var chk := {}; var _wait := 0
var view: SubViewport
var yaw := Basis.IDENTITY
var sun := DirectionalLight3D.new()
func _ready() -> void:
	if Shot.arg("memory") != "": add_child(cam); _memory(); set_process(false); return
	surfer = (load("res://surfer/surfer.tscn") as PackedScene).instantiate(); add_child(surfer); add_child(cam); cam.near = 0.05; cam.far = 6000.0; cam.current = true; _stage()
	if Shot.arg("res") != "": var rs := Shot.arg("res").split("x"); view = SubViewport.new(); view.size = Vector2i(int(rs[0]), int(rs[1])); view.msaa_3d = Viewport.MSAA_4X; view.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA; view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(view); cam.reparent(view); cam.current = true; view.positional_shadow_atlas_size = 0
	if Shot.arg("cam") != "": near = Shot.arg("cam").split(",")
	if Shot.arg("plan") != "": plan = JSON.parse_string(FileAccess.get_file_as_string("res://" + Shot.arg("plan"))); fake = Sim.Rider.new(); fake.speed = 0.0; fake.sit = 1.0; surfer.source = fake; surfer.reset(); Sim.paused = true; DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/surfer"))
	if Shot.arg("hide") == "1": surfer.visible = false       # speed of the stage alone
	if Shot.arg("off") != "":      # speed of single parts: --off=hair,body,noshadow
		for g: Node in surfer.find_children("*", "MeshInstance3D", true, false):
			var mi := g as MeshInstance3D
			for o in Shot.arg("off").split(","): if String(mi.name).to_lower().begins_with(o): mi.visible = false
			if Shot.arg("off").contains("noshadow"): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if Shot.arg("quality") != "": surfer.apply_quality(int(Shot.arg("quality")))
	if Shot.arg("wet") != "": surfer.wet = float(Shot.arg("wet"))
func _stage() -> void:
	sun.light_energy = 3.2; sun.light_color = Color(1.0, 0.90, 0.76); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_max_distance = 60.0; sun.directional_shadow_split_1 = 0.08; sun.directional_shadow_split_2 = 0.22; sun.directional_shadow_split_3 = 0.5; sun.shadow_bias = 0.02; sun.shadow_normal_bias = 0.6; sun.light_angular_distance = 0.53; add_child(sun); sun.look_at_from_position(Sim.SUN_DIR * 10.0, Vector3.ZERO)
	var sky := Sky.new(); var ss := ShaderMaterial.new(); var sh := Shader.new()
	sh.code = "shader_type sky; uniform vec3 sd; void sky(){ float y=max(EYEDIR.y,0.0); float s=max(dot(EYEDIR,sd),0.0); vec3 c=mix(vec3(0.62,0.74,0.86),vec3(0.13,0.30,0.62),pow(y,0.55)); c+=vec3(1.0,0.72,0.42)*(0.35*pow(s,6.0)+0.8*pow(s,60.0)); if(EYEDIR.y<0.0) c=mix(vec3(0.05,0.20,0.27),c*0.6,exp(EYEDIR.y*9.0)); if(s>0.9998&&!AT_CUBEMAP_PASS) c=vec3(60.0); COLOR=c*1.35; }"; ss.shader = sh; sky.sky_material = ss; ss.set_shader_parameter("sd", Sim.SUN_DIR)
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.0; e.glow_enabled = true; e.glow_intensity = 0.4; e.glow_hdr_threshold = 1.4; var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var pm := PlaneMesh.new(); pm.size = Vector2(500, 500); pm.subdivide_width = 360; pm.subdivide_depth = 360; sea.mesh = pm; sea.extra_cull_margin = 9999.0; sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var s := Shader.new(); var flat := "1" if Shot.arg("plan") != "" else "0"
	s.code = "shader_type spatial; render_mode cull_disabled, depth_draw_always;\n#include \"res://core/waves.gdshaderinc\"\nuniform sampler2D scr: hint_screen_texture, filter_linear_mipmap; uniform sampler2D dep: hint_depth_texture; uniform sampler2D nz: repeat_enable; varying vec3 wn; varying vec2 rp;\nvoid vertex(){ vec2 r=VERTEX.xz+floor(g_rider.xz); if(" + flat + "==1){ VERTEX=vec3(VERTEX.x,0.0,VERTEX.z); wn=vec3(0,1,0); rp=VERTEX.xz; } else { int i=waveCell(r); WaveS s=waveEval(r,waveA(max(i,0)),waveB(max(i,0)),g_time.x); VERTEX=s.pos; wn=s.n; rp=r; } NORMAL=wn; }\nvoid fragment(){ vec2 a=texture(nz,rp*0.06+TIME*0.01).xy+texture(nz,rp*0.23-TIME*0.02).xy-1.0; vec3 n=normalize(wn+vec3(a.x,0.0,a.y)*0.22); NORMAL=normalize((VIEW_MATRIX*vec4(n,0.0)).xyz); float d=texture(dep,SCREEN_UV).r; vec4 p=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,d,1.0); float th=max(VERTEX.z-p.z/p.w,0.0); vec3 b=texture(scr,SCREEN_UV+a*0.02).rgb; vec3 tr=exp(-th*vec3(1.6,0.45,0.35)); ALBEDO=vec3(0.0); EMISSION=b*tr*0.9+vec3(0.006,0.10,0.13)*(1.0-tr); ROUGHNESS=0.12; }"
	var m := ShaderMaterial.new(); m.shader = s; var nt := NoiseTexture2D.new(); nt.width = 512; nt.height = 512; nt.seamless = true; nt.as_normal_map = true; nt.bump_strength = 6.0; m.set_shader_parameter("nz", nt); sea.material_override = m; add_child(sea); sea.visible = Shot.arg("water", "1") == "1"
func _process(d: float) -> void:
	if Shot.arg("suite") != "": set_process(false); _suite(); return
	if Shot.arg("guard") != "": set_process(false); _guard_views(); return
	if Shot.arg("aimtest") != "": set_process(false); _aim_test(); return
	var r: RefCounted = surfer.source
	if plan.size() or fake: _step(1.0 / 60.0); return
	var b: Basis = r.basis
	if near.size() >= 4: _cam(float(near[0]), float(near[1]), float(near[2]), near[3], b, 34.0)
	else: cam.global_transform = Sim.cam_transform; cam.fov = Sim.cam_fov_deg
	if Shot.arg("check") != "": _check(d)
func _point(n: String) -> Vector3:
	match n:
		"feet": return (surfer._org + surfer.rig.bp_out[Rig.FOOT_L]).lerp(surfer._org + surfer.rig.bp_out[Rig.FOOT_R], 0.5)
		"foot_l": return surfer._org + surfer.rig.bp_out[Rig.FOOT_L]
		"foot_r": return surfer._org + surfer.rig.bp_out[Rig.FOOT_R]
		"board": return surfer.board_transform.origin
		"rag": return surfer.hips
		"mid": return surfer.hips.lerp(surfer.head, 0.35)
		"body": return surfer.board_transform.origin + Vector3(0, 0.75, 0)
		_: return surfer.get(n)
func _cam(az: float, el: float, dist: float, target: String, b: Basis, fov: float) -> void:     # az 0 = from the nose, 90 = from his left side, 180 = from behind
	var f := Vector3(b.z.x, 0, b.z.z).normalized(); var p := _point(target); var dir := f.rotated(Vector3.UP, deg_to_rad(az)) * cos(deg_to_rad(el)) + Vector3.UP * sin(deg_to_rad(el)); cam.look_at_from_position(p + dir * dist, p); cam.fov = fov
func _step(dt: float) -> void:
	if busy: return
	_wait += 1; if _wait < 40: cam.look_at_from_position(Vector3(2, 1.5, 3), Vector3(0, 0.8, 0)); return
	if plan.is_empty(): get_tree().quit(); return
	var s: Dictionary = plan[0]
	while t < float(s.t) - 1e-4: t += dt; Sim.dt = dt; Sim.time += dt; _drive(s, dt); surfer.update(dt); if Shot.arg("check") != "": _check(dt)
	var c: Array = s.cam; _cam(c[0], c[1], c[2], c[4], fake.basis, s.get("fov", 34.0)); busy = true; await get_tree().process_frame; await RenderingServer.frame_post_draw; (view if view else get_viewport()).get_texture().get_image().save_png("res://shots/surfer/%s.png" % s.name); busy = false; plan.pop_front()
	if Shot.arg("v") == "2": var fr: Vector3 = surfer.rig.bp_out[Rig.FOOT_R]; var ax: Vector3 = (surfer.rig.bp_out[Rig.SHIN_R] - fr).normalized(); var an: Vector3 = surfer.rig.bq_out[Rig.SHIN_R] * surfer._cuff; print("cuff along ", an.dot(ax), " off ", (an - ax * an.dot(ax)).length(), " leash ", surfer.leash.x[0] - fr - an, " bone ", surfer.skel.global_transform.origin, surfer.skel.get_bone_global_pose(surfer._ix.shinR).origin - surfer.rig.bp_out[Rig.SHIN_R])
	if Shot.arg("v") != "": print(s.name, " sit ", fake.sit, " stand ", snappedf(surfer.stand, 0.01), " want ", surfer._want_up, " hu ", snappedf(surfer.x[1], 0.01), " T ", snappedf(surfer.T[1], 0.01))
	if plan.is_empty(): _report(); get_tree().quit()
func _drive(s: Dictionary, dt: float) -> void:
	_drive0(s, dt)
	if yaw != Basis.IDENTITY and not s.get("set", {}).is_empty(): fake.basis = yaw * (fake.basis if s.set.has("roll") or s.set.has("pitch") or s.set.has("trick") else Basis.IDENTITY); fake.vel = yaw * fake.vel; fake.water_normal = Vector3.UP
func _drive0(s: Dictionary, dt: float) -> void:
	for k: String in s.get("set", {}):
		var v: Variant = s.set[k]
		if k == "mode": fake.mode = StringName(v)
		elif k == "trick" and v is Dictionary and v.has("rate"):
			v.t = minf(1.0, (float(fake.trick.t) if fake.trick.get("id", "") == v.id else 0.0) + float(v.rate) * dt); fake.trick = v; fake.mode_time += dt; var e := smoothstep(0.0, 1.0, float(v.t)); fake.basis = Basis(Vector3.UP, float(v.get("spin", 0.0)) * e) * Basis(Vector3.BACK, float(v.get("flip", 0.0)) * e)
		elif k == "aim":      # [degrees from the nose to his left, degrees up] or [] = off. The whole path of poses can then be seen without the fight
			var f := Vector3(fake.basis.z.x, 0, fake.basis.z.z).normalized(); surfer.fight.wear(surfer); surfer.aim_at(fake.pos + Vector3.UP + (f.rotated(Vector3.UP, deg_to_rad(v[0])) * cos(deg_to_rad(v[1])) + Vector3.UP * sin(deg_to_rad(v[1]))) * 25.0 if v.size() else Vector3.ZERO, 1.0 if v.size() else 0.0)
		elif k == "pose": surfer.show_pose(StringName(v)); s.set.erase(k); return
		elif k == "kick": surfer.kick(float(v)); s.set.erase(k); return
		elif k == "vel": fake.vel = Vector3(v[0], v[1], v[2])
		elif k == "yaw": yaw = Basis(Vector3.UP, deg_to_rad(float(v)))
		elif k == "roll": fake.basis = Basis(Vector3.BACK, float(v))
		elif k == "pitch": fake.basis = Basis(Vector3.RIGHT, -float(v))
		elif k == "y": fake.pos.y = float(v); fake.water_pos = Vector3.ZERO
		elif k == "time": fake.mode_time = float(v)
		elif k == "event": Sim.event.emit(StringName(v), {}); s.set.erase(k); return
		else: fake.set(k, v)
func _check(dt: float) -> void:
	if surfer._time < 0.05: return
	var g := surfer.rig as Rig; var q := g.bp_out; var c := chk
	if c.is_empty(): c.merge({"n": 0, "foot": 0.0, "foot_at": 0.0, "slide": 0.0, "slide_at": 0.0, "speed": 0.0, "speed_at": "", "pen": 0.0, "pen_at": "", "trunk": 9.0, "trunk_at": "", "under": 0, "under_at": "", "knees": 9.0, "knees_at": "", "flip": 0, "flips": [], "cpu": 0.0, "last": PackedVector3Array(), "k": [], "fl": [Vector3.INF, Vector3.INF], "worst": [], "fast": {}})
	var r: RefCounted = surfer.source; var inv := Transform3D(Basis(g.bq), g.bp).affine_inverse(); var off: Vector3 = surfer._bp - g.bp; var on: bool = not surfer.down; c.n += 1; var tm := "%.2f %s" % [Sim.time, String(r.mode)]
	if on and not Sim.cam_cut:
		for i in 2:
			var o := Rig.FOOT_L if i == 0 else Rig.FOOT_R
			if g.free[i] <= 0.0:
				var anchor := g.ball[i]; var qt := g.bq_out[o]; var w := inv * (q[o] - off + qt * (anchor - g.rest[o])); var e := absf(w.y - Shape.stand_y(w.x, w.z))
				if e > c.foot: c.foot = e; c.foot_at = tm
				if c.fl[i] != Vector3.INF: var sl: float = Vector2(w.x - c.fl[i].x, w.z - c.fl[i].z).length() / dt - Vector2(absf(surfer.v[12 + i * 4]), absf(surfer.v[13 + i * 4])).length(); if sl > c.slide: c.slide = sl; c.slide_at = tm
				c.fl[i] = w
			else: c.fl[i] = Vector3.INF
		if c.last.size() and not surfer._first:
			for b in Rig.NB:
				var d := Basis(g.q).inverse() * q[b]; var sp: float = (d - c.last[b]).length() / dt
				if sp > c.speed: c.speed = sp; c.speed_at = tm + " " + Rig.NAMES[b]
				if sp > 9.0: var key := "%.1f %s %s" % [floorf(Sim.time * 5.0) / 5.0, String(r.mode), String(r.trick.get("id", ""))]; if not c.fast.has(key) or float(c.fast[key][1]) < sp: c.fast[key] = [Rig.NAMES[b], snappedf(sp, 0.1)]
		var L := PackedVector3Array(); for b in Rig.NB: L.append(Basis(g.q).inverse() * q[b])
		c.last = L
		var kx := (Basis(g.bq_out[Rig.PELVIS]).inverse() * (q[Rig.SHIN_L] - q[Rig.SHIN_R])).x; if kx < c.knees: c.knees = kx; c.knees_at = tm     # distance left knee to right knee, side to side. Below 0 = crossed
		if (g.bq * Vector3.UP).dot(g.q * Vector3.UP) > 0.3: for b in [Rig.FOOT_L, Rig.FOOT_R]: var fw := inv * (q[b] - off); if absf(fw.z) < Shape.HALF - 0.03 and absf(fw.x) < Shape.half_width(fw.z / Shape.HALF) - 0.03 and fw.y < Shape.bottom_y(fw.z / Shape.HALF): c.under += 1; c.under_at = tm     # a foot under the board
		if g.trunk_gap < c.trunk and g.guard > 0.9: c.trunk = g.trunk_gap; c.trunk_at = tm
		for i in 4:       # the bend side of knees and elbows
			var o: int = [Rig.THIGH_L, Rig.THIGH_R, Rig.UP_L, Rig.UP_R][i]; var ax := (q[o + 1] - q[o]).cross(q[o + (2 if i < 2 else 3)] - q[o + 1])
			var dirn := Basis(g.q).inverse() * ax.normalized() if ax.length() > 0.012 else Vector3.ZERO
			if c.k.size() == 4:
				if dirn != Vector3.ZERO and c.k[i] != Vector3.ZERO and dirn.dot(c.k[i]) < 0.5: c.flip += 1; c.flips.append("%s limb %d" % [tm, i])
				c.k[i] = dirn
			else: c.k.append(dirn)
		for b in [Rig.PELVIS, Rig.CHEST, Rig.HEAD, Rig.SHIN_L, Rig.SHIN_R, Rig.FORE_L, Rig.FORE_R, Rig.HAND_L, Rig.HAND_R, Rig.F2_L, Rig.F2_R, Rig.FOOT_L, Rig.FOOT_R]:    # joints inside the board (with the thickness of the limb)
			var rad: float = {Rig.PELVIS: 0.10, Rig.CHEST: 0.10, Rig.HEAD: 0.07, Rig.SHIN_L: 0.05, Rig.SHIN_R: 0.05, Rig.FORE_L: 0.035, Rig.FORE_R: 0.035, Rig.HAND_L: 0.018, Rig.HAND_R: 0.018, Rig.F2_L: 0.008, Rig.F2_R: 0.008, Rig.FOOT_L: 0.045, Rig.FOOT_R: 0.045}[b]; var w := inv * (q[b] - off); var hw := Shape.half_width(clampf(w.z / Shape.HALF, -1, 1))
			if absf(w.z) < Shape.HALF and absf(w.x) < hw:
				var hand := 0 if b in [Rig.HAND_L, Rig.F2_L] else 1 if b in [Rig.HAND_R, Rig.F2_R] else -1        # a hand that holds the rail may touch it
				if hand >= 0 and g.grip_w[hand] > 0.3 and g.grips[hand] and not g.grips[hand].free_point: continue
				var dp := minf(minf(Shape.deck_y(w.x, w.z) + rad - w.y, w.y + rad - Shape.bottom_y(w.z / Shape.HALF)), hw - absf(w.x) + rad)
				if dp > c.pen: c.pen = dp; c.pen_at = tm + " " + Rig.NAMES[b]
				if dp > 0.02 and c.worst.size() < 60: c.worst.append("PEN %s %s %.3f" % [tm, Rig.NAMES[b], dp])
	else: c.last = PackedVector3Array(); c.k = []
	c.cpu += surfer.cpu_us
	if Shot.arg("check") != "" and Shot.arg("suite") == "" and c.n >= int(Shot.arg("check")): _report(); get_tree().quit()
func _report() -> void:
	if chk.is_empty() or not chk.has("last"): return
	var c := chk; for k in ["last", "k", "fl"]: c.erase(k)
	c.cpu = c.cpu / c.n / 1000.0; c.worst = c.worst.slice(0, 60); c.flips = c.flips.slice(0, 30); print("CHECK ", JSON.stringify(c))
## The aiming arm on both rides: a target jumps around him every 1.3 s (all sides, high and low), with shots. Measures how well the arm points and how near it comes to his own body. --aimtest=1
func _aim_test() -> void:
	var dt := 1.0 / 60.0; Sim.paused = true; Sim.dt = dt; surfer.set_process(false); var g := surfer.rig as Rig; var G: Node3D; if Shot.arg("glove", "1") == "1": surfer.fight.wear(surfer)
	for ride: String in ["drive", "auto", "plain"]:
		Sim.load_mock("auto" if ride == "plain" else ride); Sim.seek(0.0); surfer.source = Sim.rider; surfer._time = 0.0; surfer.reset(); surfer.aim_at(Vector3.ZERO, 0.0); chk = {}; var near_ := {}; var bad := {}; var err := PackedFloat32Array(); var far := 0; var rng := RandomNumberGenerator.new(); rng.seed = 5; var tw := 0.0; var az := 0.0; var el := 0.0; var on := false; var names := {"thighF": [Rig.THIGH_L, Rig.SHIN_L, 0.135], "thighR": [Rig.THIGH_R, Rig.SHIN_R, 0.135], "shinF": [Rig.SHIN_L, Rig.FOOT_L, 0.105], "shinR": [Rig.SHIN_R, Rig.FOOT_R, 0.105], "belly": [Rig.PELVIS, Rig.CHEST, 0.175], "head": [Rig.NECK, Rig.HEAD, 0.12], "armR": [Rig.FORE_R, Rig.HAND_R, 0.095]}
		var fast := 0.0; var fast_at := ""; var last := Vector3.INF; var on_t := 0.0; var late := 0
		for i in (2700 if ride == "drive" else 4200):
			Sim._apply(dt); tw -= dt
			if tw <= 0.0: tw = 1.3; az = rng.randf_range(-180.0, 180.0); el = rng.randf_range(-25.0, 55.0); on = rng.randf() < 0.8; on_t = 0.0
			on_t += dt; var f: Vector3 = Vector3(Sim.rider.basis.z.x, 0, Sim.rider.basis.z.z).normalized() if absf(Sim.rider.basis.z.y) < 0.95 else Vector3.BACK; var p: Vector3 = Sim.rider.pos + (f.rotated(Vector3.UP, deg_to_rad(az)) * cos(deg_to_rad(el)) + Vector3.UP * sin(deg_to_rad(el))) * 22.0
			if ride != "plain": surfer.aim_at(p, 1.0 if on else 0.0); if on and i % 12 == 0: surfer.kick(1.8 if i % 48 == 0 else 1.0)
			surfer.update(dt); _check(dt)
			if surfer.down or surfer._first or i < 5: last = Vector3.INF; continue
			var a0: Vector3 = g.bp_out[Rig.FORE_L].lerp(g.bp_out[Rig.HAND_L], 0.3); var a1: Vector3 = g.bp_out[Rig.F2_L]
			for n: String in names:
				var b: Array = names[n]; var c := Geometry3D.get_closest_points_between_segments(a0, a1, g.bp_out[b[0]], g.bp_out[b[1]]); var dd: float = c[0].distance_to(c[1]) - float(b[2]) + 0.0
				if not near_.has(n) or dd < float(near_[n][0]): near_[n] = [snappedf(dd, 0.001), "%.2f %s %s w%.1f az%.0f el%.0f" % [Sim.time, Sim.rider.mode, Sim.rider.trick.get("id", ""), surfer.fight.w, az, el]]
				if dd < -0.01: bad[n] = int(bad.get(n, 0)) + 1; if surfer.fight.w > 0.3 and bad[n] % 3 == 1: print("AIM IN %s %.2f %s d%.3f w%.2f aim(%.2f %.2f) up %.2f/%.2f want az%.0f el%.0f" % [n, Sim.time, Sim.rider.mode, dd, surfer.fight.w, g._aim.x, g._aim.y, g._aim_up, g.aim_note, az, el])
			var cy: Quaternion = g.bq_out[Rig.CHEST]
			if surfer.fight.w > 0.95 and on_t > 0.45: var sh: Vector3 = g.bp_out[Rig.UP_L]; var e := rad_to_deg((g.bp_out[Rig.HAND_L] - sh).angle_to(p - surfer._org - sh)); err.append(e); far += int(e > 12.0)
			elif on and on_t > 0.45: late += 1
			var hv := cy.inverse() * (g.bp_out[Rig.HAND_L] - g.bp_out[Rig.UP_L]); if last != Vector3.INF and hv.distance_to(last) / dt > fast: fast = hv.distance_to(last) / dt; fast_at = "%.2f %s" % [Sim.time, Sim.rider.mode]
			last = hv
		err.sort(); print("AIM ", ride, " pictures ", err.size(), " error half ", snappedf(err[err.size() / 2], 0.1) if err.size() else -1.0, " 80% ", snappedf(err[err.size() * 4 / 5], 0.1) if err.size() else -1.0, " over 12 deg ", far, "  not aiming ", late, "  hand against chest ", snappedf(fast, 0.1), " at ", fast_at); print("AIM nearest ", JSON.stringify(near_)); print("AIM inside ", JSON.stringify(bad)); print("RIDE ", ride); _report()
	get_tree().quit()
## The guard on his jet ski: from the sides, near, in a turn, low, and the fall. --guard=1 --plan=x (flat water)
func _guard_views() -> void:
	surfer.visible = false; Sim.paused = true; var ski: Node3D = (load("res://machines/rider.tscn") as PackedScene).instantiate(); add_child(ski); ski.beams = false; var g: Node3D = (load("res://surfer/guard.tscn") as PackedScene).instantiate(); ski.add_child(g); g.watch = Vector3(-9, 1.5, 3); var dt := 1.0 / 60.0
	var snap := func(n: String, from: Vector3, to: Vector3, fov: float) -> void:
		cam.look_at_from_position(from, to); cam.fov = fov; for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; (view if view else get_viewport()).get_texture().get_image().save_png("res://shots/surfer/guard_%s.png" % n)
	var run := func(sec: float) -> void: for i in int(sec / dt): g.update(dt)
	for i in 30: await get_tree().process_frame
	run.call(0.5); await snap.call("front", Vector3(-2.2, 1.6, 3.0), Vector3(0, 0.95, -0.1), 34.0); await snap.call("left", Vector3(3.4, 1.3, 0.3), Vector3(0, 0.95, -0.2), 34.0); await snap.call("back", Vector3(1.4, 1.9, -3.0), Vector3(0, 0.95, -0.2), 34.0); await snap.call("head", Vector3(-1.0, 1.6, 0.9), Vector3(0, 1.42, -0.1), 30.0); await snap.call("hand", Vector3(0.9, 1.35, 0.95), Vector3(0.25, 0.97, 0.12), 30.0); await snap.call("foot", Vector3(1.5, 0.9, 0.7), Vector3(0.3, 0.3, 0.0), 34.0)
	ski.steer = 1.0; ski.rotation = Vector3(0, 0.3, -0.35); run.call(0.8); await snap.call("turn", Vector3(-1.6, 1.4, 3.4), Vector3(0, 0.95, -0.1), 34.0); ski.steer = 0.0; ski.rotation = Vector3.ZERO; g.brace = 1.0; ski.warning = 1.0; g.watch = Vector3(0, 1, 9); run.call(0.8); await snap.call("ram", Vector3(-1.4, 1.2, 3.4), Vector3(0, 0.95, -0.1), 34.0); await snap.call("far", Vector3(-8, 5, 26), Vector3(0, 0.95, -0.1), 6.0)
	var t0 := Time.get_ticks_usec(); run.call(5.0); print("GUARD ms for one picture ", snappedf((Time.get_ticks_usec() - t0) / 300000.0, 0.001))
	g.brace = 0.0; run.call(0.3); g.throw_off(Vector3(0, 1.0, 8.0)); ski.visible = false; var p0 := g.global_position
	for k in 12: run.call(0.05 if k == 0 else 0.25); await snap.call("off%02d" % k, g.hips + Vector3(-3.4, 1.1, 0.8), g.hips, 40.0)
	var tri := 0; for m: Node in g.find_children("*", "MeshInstance3D", true, false): print("GUARD ", m.name, " triangles ", (m as MeshInstance3D).mesh.surface_get_array_index_len(0) / 3)
	t0 = Time.get_ticks_usec(); run.call(2.0); print("GUARD in the water ms ", snappedf((Time.get_ticks_usec() - t0) / 120000.0, 0.001)); var tm := Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED); print("GUARD all buffers MB ", tm / 1048576.0)
	print("GUARD way ", g.hips - p0, " hit ", g._hit); get_tree().quit()
## Everything in one run and without pictures: both rides, and each trick with 6 random variations. --suite=1
func _suite() -> void:
	var dt := 1.0 / 60.0; Sim.paused = true; Sim.dt = dt; surfer.set_process(false)
	for ride: String in ["drive", "auto"]:
		Sim.load_mock(ride); Sim.seek(0.0); surfer.source = Sim.rider; surfer._time = 0.0; surfer.reset(); chk = {}
		for i in (2700 if ride == "drive" else 4200): Sim._apply(dt); var t0 := Time.get_ticks_usec(); surfer.update(dt); surfer.cpu_us = Time.get_ticks_usec() - t0; _check(dt); if Shot.arg("dump") != "" and i > 20 and (i % 37 == 0 or (surfer.down and i % 9 == 0) or (surfer.stand > 0.0 and surfer.stand < 1.0 and i % 5 == 0)): _bones()
		print("RIDE ", ride); _report()
	if _dump.size(): FileAccess.open("res://surfer/src/build/poses_dump.json", FileAccess.WRITE).store_string(JSON.stringify(_dump)); print("dump ", _dump.size())
	fake = Sim.Rider.new(); surfer.source = fake; var all: Array = []
	for f in ["tricks0", "tricks1"]: all.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://surfer/src/plans/%s.json" % f)))
	for id: String in ["spin360", "spin720", "rodeo", "tailgrab", "superman", "holdout", "kickflip", "layback", "stalefish", "method"]:
		var steps := all.filter(func(s: Dictionary) -> bool: return s.name.begins_with("tr_%s_" % id)); var ground: Dictionary = all.filter(func(s: Dictionary) -> bool: return s.name == "x")[0]; chk = {}
		for v in 6:
			for k in 50: _drive(ground.duplicate(true), dt); surfer.update(dt); Sim.time += dt; if v > 0 or k > 20: _check(dt)
			var end: float = steps[-1].t + (steps[1].t - steps[0].t) * 1.10; var i := 0; var now: float = steps[0].t - 0.2; var set_: Array = steps.map(func(s: Dictionary) -> Dictionary: return s.duplicate(true))
			while now < end:
				while i < steps.size() - 1 and now > float(steps[i].t): i += 1
				if i == 1 and v % 2 == 1: for s2: Dictionary in set_: if s2.set.has("trick") and s2.set.trick.has("spin") and not s2.has("done"): s2["done"] = true; s2.set.trick.spin *= -1.0; s2.set.trick.flip *= -1.0
				_drive(set_[i], dt); surfer.update(dt); Sim.time += dt; now += dt; _check(dt)
		print("TRICK ", id); _report()
	get_tree().quit()
func _bones() -> void:
	var l := []; for b in surfer.skel.get_bone_count(): var q: Quaternion = surfer.skel.get_bone_pose_rotation(b); var p: Vector3 = surfer.skel.get_bone_pose_position(b); l.append([surfer.skel.get_bone_name(b), q.x, q.y, q.z, q.w, p.x, p.y, p.z])
	_dump.append(l)
func _memory() -> void:      # video memory of each part: before and after it is loaded
	var mem := func() -> float: await get_tree().process_frame; await RenderingServer.frame_post_draw; await get_tree().process_frame; return Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) + Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)
	for i in 30: await get_tree().process_frame
	var keep := []; var m0: float = await mem.call(); var first := m0; var out := {}
	for f in DirAccess.get_files_at("res://surfer/tex"): if f.ends_with(".import"): keep.append(load("res://surfer/tex/" + f.trim_suffix(".import"))); var m: float = await mem.call(); out[f.trim_suffix(".png.import")] = snappedf((m - m0) / 1048576.0, 0.1); m0 = m
	for f in ["surfer", "board"]: var inst: Node = (load("res://surfer/model/%s.glb" % f) as PackedScene).instantiate(); keep.append(inst); add_child(inst); var m: float = await mem.call(); out[f + ".glb"] = snappedf((m - m0) / 1048576.0, 0.1); m0 = m
	print("MEMORY ", JSON.stringify(out), " total MB ", snappedf((m0 - first) / 1048576.0, 0.1)); get_tree().quit()
