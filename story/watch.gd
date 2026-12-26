extends Node3D
## WATCH - two Hounds hold their place on the open water before him, their bows to the wave, and look for him with their lights. One light sweeps high over the face, one low: he goes up or down, or hides in the tube.
## Each light shows itself first far ahead of him, then it runs along the wave over his place.
## alarm 1 = they have found him. The shots are never for him: the giant takes them (wing.gd).
const Boat := preload("res://machines/hound.tscn")
const PLACE := [Vector3(27, 0, 14), Vector3(45, 0, 21)]      ## metres along his way, up, to the shore
const NARROW := 0.30                   ## the light of the Hound is wide; here it is a finger, so that there is room beside it
const RADIUS := 3.0                    ## m: he is in the light when his chest is nearer than this to its middle
const LOW := 0.23; const HIGH := 0.53  ## height of a sweep on the face: he passes the low one high, the high one low
## The sweeps: [s when the light shows itself, boat, height, s that it stands far ahead and blinks, s that it runs over his place, kind]. Each one is a little quicker
## kind 1 low   2 high   3 low, and 4 high directly after it   5 both lights on the whole wave: only the tube hides him
const SWEEPS := [[4.3, 0, LOW, 1.8, 2.5, 1], [9.2, 1, HIGH, 1.6, 2.2, 2], [13.6, 0, LOW, 1.5, 1.9, 3], [16.0, 1, HIGH, 1.5, 1.9, 4], [20.6, 0, 0.36, 4.8, 3.4, 5]]
const SHORT := 11.0                    ## m
const STRONG := 1.15                    ## of the light on the water (ocean.spots)
const FAR := 25.0                      ## m ahead of him
var S
var boats: Array[Hound] = []
var alarm := 0.0
var lit := 0.0                         ## 0..1 the light is on him now
var amount := 0.0                      ## 0 = away, 1 = in their places
var _want := 0.0
var _x := 0.0
var _z := 0.0
var _side := 1.0
var _t := 0.0
var _aim: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _patch: Array[MeshInstance3D] = []  ## the spot of light on the water
var _shots: Array = []                 ## [ball id, place, speed, seconds left]
var _shoot := -1.0
var _made := 0
var real := false                      ## the ocean has its own search lights (ocean.spots)
var sign_now := 0                      ## kind of the light that comes, 0 = none
var passed := 0                        ## lights that did not see him
var done := 0                          ## sweeps that are over
var seen_n := 0                        ## lights that found him
var _over := []                        ## for each sweep: is it over
var _seen := []                        ## for each sweep: s in its light
var _near := []
var _found := -1                       ## the sweep that holds him now
var _hold := 0.0                       ## the light stays on him for a moment when it has found him

func _ready() -> void:
	real = S and S.ocean and &"spots" in S.ocean and Shot.arg("spots") != "0"
	for i in 2:
		var b := Boat.instantiate() as Hound; add_child(b); b.visible = false; b.process_mode = Node.PROCESS_MODE_DISABLED; boats.append(b)
		b._spot.spot_angle = 5.0; b._spot.spot_range = 90.0
		var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * 15.0; m.mesh = q; var sh := Shader.new(); sh.code = LIGHT; var mat := ShaderMaterial.new(); mat.shader = sh; mat.render_priority = 5; mat.set_shader_parameter(&"noise_tex", load("res://world/tex/noise.png"))
		m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visible = false; add_child(m); _patch.append(m)
## It does not cover the water: it makes the water below it brighter, so ripples, foam and wake shine in the light. Soft, uneven edge
const LIGHT := """shader_type spatial; render_mode unshaded, blend_mul, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform float power = 0.0; uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ vec2 p=UV*2.0-1.0; float n=texture(noise_tex,wp.xy*0.045+vec2(TIME*0.02,0.0)).r, d=length(p)*(1.0+0.35*(n-0.5));
	float core=smoothstep(0.42,0.08,d), halo=smoothstep(0.95,0.25,d); ALBEDO=mix(vec3(1.0),vec3(15.0,6.4,2.9),power*(0.72*core+0.16*halo*halo)); }"""
func warm() -> void:
	for m in _patch: m.visible = true; m.global_position = Sim.cam_transform * Vector3(0, -4, -30)
	for b in boats: b.visible = true; b.searchlight = 1.0; b.global_position = Sim.cam_transform * Vector3(0, -4, -40); b.update(0.02)
	for i in 4: await get_tree().process_frame
	away()
func away() -> void:
	amount = 0.0; _want = 0.0; alarm = 0.0; _shoot = -1.0; _shots.clear()
	for b in boats: b.visible = false; b.process_mode = Node.PROCESS_MODE_DISABLED
	for m in _patch: m.visible = false
	if real: S.ocean.spots = []
func come() -> void:
	_want = 1.0; alarm = 0.0; _t = 0.0; _side = Sim.rider.line.get("side", _side); _x = Sim.rider.pos.x; _z = Sim.rider.pos.z; _shoot = -1.0; _made = 0; sign_now = 0; passed = 0; done = 0; seen_n = 0; _found = -1; _hold = 0.0; _over = []; _seen = []; _near = []
	for q in SWEEPS: _over.append(false); _seen.append(0.0); _near.append(99.0)
	for b in boats: b.visible = true; b.process_mode = Node.PROCESS_MODE_INHERIT; b.searchlight = 0.0; b.warning = 0.0; b.broken = 0.0
func leave() -> void: _want = 0.0
func shoot() -> void: _shoot = 0.0; alarm = 1.0; _made = 0
func water(p: Vector3) -> float: return Sim.native.height(p.x, p.z) if Sim.native else 0.0

func update(dt: float) -> void:
	if amount <= 0.0 and _want <= 0.0 and _shots.is_empty(): return
	_t += dt; amount = move_toward(amount, _want, dt / (2.6 if _want > 0.0 else 3.4)); var r := Sim.rider; var k := 1.0 - exp(-dt * 1.6); if amount <= 0.0 and _want <= 0.0: away(); return
	_x = lerpf(_x + r.vel.x * dt, r.pos.x, k); _z = lerpf(_z + clampf(r.vel.z, -2.0, 16.0) * dt, r.pos.z, k); if not r.line.is_empty(): _side = r.line.side
	var far := 1.0 - smoothstep(0.0, 1.0, amount); lit = 0.0
	for i in 2:
		var b := boats[i]; var q: Vector3 = PLACE[i]; var p := Vector3(_x + _side * (q.x + far * 90.0 + 3.0 * sin(_t * 0.5 + i * 2.0)), 0.0, _z + q.z + far * 70.0 + 2.0 * sin(_t * 0.37 + i)); p.y = water(p)
		var to := Vector3(r.pos.x - p.x, 0, r.pos.z - p.z).normalized(); var face := (Vector3(0, 0, -1) * 0.75 + to * 0.9).normalized(); var n := Vector3(water(p - Vector3(2, 0, 0)) - water(p + Vector3(2, 0, 0)), 4.0, water(p - Vector3(0, 0, 4)) - water(p + Vector3(0, 0, 4))).normalized()
		var up := Vector3.UP.lerp(n, 0.6).normalized(); var right := up.cross(face).normalized(); b.global_transform = Transform3D(Basis(right, up, right.cross(up)), p)
		var n5 := _of(i); var h: float = SWEEPS[n5][2]; var along := _along(i); var f: Dictionary = Sim.face_point(along, h); var goal: Vector3 = f.pos if not f.is_empty() else r.pos + Vector3(_side * along, 1.0, 0)
		if _hold > 0.0 and i == SWEEPS[maxi(_found, 0)][1] or alarm >= 1.0: goal = r.pos + Vector3.UP * 0.8
		if _shoot >= 0.0: goal = r.pos + Vector3.UP * 0.8
		_aim[i] = goal if _aim[i].distance_to(goal) > 60.0 else _aim[i].lerp(goal, 1.0 - exp(-dt * (6.0 if _shoot >= 0.0 or alarm >= 1.0 or _hold > 0.0 else 9.0))) + r.vel * dt * exp(-dt * 9.0); b.search_at(_aim[i]); b.searchlight = smoothstep(0.55, 0.95, amount) * _shine(i); b.aim_at(r.pos + Vector3.UP); b.warning = clampf(alarm, 0.0, 1.0) if _want > 0.0 else 0.0
		b.throttle = 0.8; var eye: Vector3 = (b.mark["lamp"] as Marker3D).global_position; var chest := r.pos + r.basis.y * 0.9
		_beam(b, i, eye, f)
		if _shoot < 0.0 and not _over[n5] and _t > SWEEPS[n5][0] + SWEEPS[n5][3] and (SWEEPS[n5][5] == 5 or SWEEPS[n5][1] == i):
			var off := chest.distance_to(_aim[i]); _near[n5] = minf(_near[n5], off)
			if r.mode != &"tube" and off < RADIUS: lit = 1.0; _seen[n5] += dt
		if S.fx and amount > 0.5: S.fx.jet((b.mark["spray_bow_l"] as Marker3D).global_position, (-face * 0.4 + Vector3.UP * 0.8 + right * 0.7).normalized(), 4.0, r.vel * 0.7, 0.6, 0.3, 0.8, 0.05, r.vel * 0.7, 0.5)
	if real: _spots()
	if _shoot < 0.0: _sweep(dt)
	else: _fire(dt)

## The sweep of this boat: the one that runs, or its next one
func _of(i: int) -> int:
	for k in SWEEPS.size(): if not _over[k] and (SWEEPS[k][1] == i or SWEEPS[k][5] == 5): return k
	return SWEEPS.size() - 1
## Metres ahead of him: the light waits far ahead, runs over him, and is gone behind him
func _along(i: int) -> float:
	var w: Array = SWEEPS[_of(i)]; var q: float = _t - w[0] - w[3]; if q < 0.0: return FAR + 2.0 * sin(_t * 2.0)
	var k := clampf(q / w[4], 0.0, 1.0); if w[5] < 5: return lerpf(FAR, -4.0, k)      # it goes out before the finger of light would swing through the camera
	return lerpf(FAR, 9.0, smoothstep(0.0, 0.5, k)) + 2.0 * i if k < 0.5 else lerpf(9.0, FAR if Sim.rider.mode == &"tube" else -4.0, smoothstep(0.5, 1.0, k)) + 2.0 * i      # it looks into the mouth of the tube and finds only water
## 0..1. Off before its time, blinks as a sign, on while it runs, off behind him
func _shine(i: int) -> float:
	if alarm >= 1.0 or _shoot >= 0.0: return 1.0
	var n := _of(i); var w: Array = SWEEPS[n]; if _hold > 0.0 and SWEEPS[maxi(_found, 0)][1] == i: return 1.0
	var q: float = _t - w[0]; if q < 0.0 or _over[n]: return 0.0
	if q < w[3]: return smoothstep(0.0, 0.25, q) * (0.55 + 0.45 * cos(q * 10.5))
	return 1.0 - smoothstep(w[4] - 0.35, w[4], q - w[3])
## In the tube of the last sweep the lights are quiet: he is safe
func hidden() -> bool: return _shoot < 0.0 and alarm < 1.0 and not _over.is_empty() and _over[3] and Sim.rider.mode == &"tube"
func _sweep(dt: float) -> void:
	sign_now = 0; _hold -= dt
	for n in SWEEPS.size():
		if _over[n]: continue
		var w: Array = SWEEPS[n]; var q: float = _t - w[0]; if q < 0.0: break
		if q < w[3] + w[4] * 0.6 and sign_now == 0: sign_now = w[5]      # the sign of the second light waits until the first one is past
		if _seen[n] > 0.22: _found = n; _hold = 0.9; seen_n += 1; _end(n)
		elif q > w[3] + w[4]: passed += 1; _end(n)
		if w[5] != 3: break      # only the pair runs at the same time
	if done < SWEEPS.size(): alarm = move_toward(alarm, 0.6 if _hold > 0.0 else minf(0.12 * seen_n, 0.4), dt * 2.0)
	elif Sim.rider.mode != &"tube" and _t > _last + 0.5 or _t > _last + 7.0: alarm = 1.0      # nobody can hide for ever: when the wave opens both lights find him, and the guns turn
var _last := 0.0
func _end(n: int) -> void: _over[n] = true; done += 1; _last = _t; print("LIGHT %d at %.1f s: %s, nearest %.1f m" % [n + 1, _t, "passed" if _seen[n] <= 0.22 else "seen", _near[n]])
## The light of the ocean itself: a cone that lights ripples, foam and white water where it meets them
func _spots() -> void:
	var l: Array = []
	for i in 2:
		if boats[i].searchlight < 0.05 or Sim.rider.mode == &"tube" and not hidden(): continue
		var lamp: Vector3 = (boats[i].mark["lamp"] as Marker3D).global_position; var way := _aim[i] - lamp      # the light of the ocean is seen to 2.2 x its radius, and 5 to 24 m behind its aim: so it is narrow and ends near him
		var far := smoothstep(6.0, 18.0, _aim[i].distance_to(Sim.rider.pos))      # far before him it is a sign: brighter
		l.append([lamp, lamp + way.normalized() * maxf(way.length() - SHORT * (1.0 - far), 6.0), RADIUS * 0.5, (STRONG + 0.7 * far) * boats[i].searchlight * (0.65 if _shoot >= 0.0 or alarm >= 1.0 else 1.0)])
	S.ocean.spots = l
## The finger of light: long enough to touch the wave, and a bright spot where it touches
func _beam(b: Hound, i: int, eye: Vector3, f: Dictionary) -> void:
	var way := eye.distance_to(_aim[i]); var k := maxf(way * 0.98 / 36.0, 0.3);      # thin, and it fades before it meets the wave
	b._cone.scale = Vector3(NARROW, k, NARROW); b._cone.position = Vector3(0, 0, 18.1 * k); (b._cone.material_override as ShaderMaterial).set_shader_parameter(&"power", (1.7 if _shoot < 0.0 else 1.1) * b.searchlight)
	var m := _patch[i]; var n: Vector3 = f.normal if not f.is_empty() else Vector3.UP; m.visible = b.searchlight > 0.05 and Sim.rider.mode != &"tube" and not real; if not m.visible: return
	var up := Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT; m.global_transform = Transform3D(Basis.looking_at(-n, up), _aim[i] + n * 0.45); (m.material_override as ShaderMaterial).set_shader_parameter(&"power", b.searchlight * (0.62 if _shoot >= 0.0 else 1.0))

## Six shots from two guns, all aimed at him. wing.gd stops them
func _fire(dt: float) -> void:
	var was := _shoot; _shoot += dt
	for n in 6:
		var at := 1.25 + n * 0.32
		if was < at and _shoot >= at and S.fx:
			var b := boats[n % 2]; b.recoil = 1.0; var m: Vector3 = (b.mark["muzzle"] as Marker3D).global_position; var way := Sim.rider.pos + Vector3.UP * 1.2 - m; var v := way.normalized() * 26.0 + Vector3(Sim.rider.vel.x, 0, Sim.rider.vel.z)
			_shots.append([S.fx.orange_ball(m, v), m, v, 3.0]); S.fx.sparks(m, way.normalized() * 6.0 + v * 0.6, 0.6); S.get_tree().call_group(&"audio", &"story_shot", m)
	for b in boats: b.recoil = maxf(0.0, b.recoil - dt * 2.5)
	for i in range(_shots.size() - 1, -1, -1):
		var s: Array = _shots[i]; s[1] += s[2] * dt; s[3] -= dt; var hit: bool = S.C.wing.stops(s[1])
		if hit or s[3] <= 0.0:
			S.fx.ball_end(s[0]); if hit: S.C.wing.struck(s[1], s[2])
			_shots.remove_at(i)
		else: S.fx.ball_move(s[0], s[1], s[2])
