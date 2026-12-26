extends Node3D
## LAST RIDE - the tube of the giant's wave goes through the mouth of the HARVESTER, through its burning tunnel, and out into the sunrise.
## The trick: the ship lies in the line of the wave and goes with it, so for him it stands still and he rides straight into the mouth. `d` = metres that he has gone past the mouth (minus = before it).
## The order: reveal() it comes over the horizon   start(seconds, side) it waits in the line of the wave   update()   let_go() behind the light at the end of the tunnel the world is a new one.
const Ship := preload("res://machines/harvester.tscn")
const SPEED := 15.6                    ## m/s along the wave: his usual speed in the tube
const LIGHT_AT := 128.0                ## m: from here the sunrise shines into the tunnel
const WHITE_AT := 170.0                ## m: the picture is full of light, the world changes
var S
var ship: Harvester
var d := -1000.0
var side := -1.0
var _x := 0.0
var phase := &""                       ## "", far, line, free
var lost := false                      ## he left the wave before the mouth: the last wave comes again
var _off := 4.0                        ## the middle of the tunnel, metres to the shore from the crest
var _wave := -1
var _z := 0.0
var _t := 0.0
var _white := false
var _spark := 0.0
var _glow: MeshInstance3D
var _sun_mat: StandardMaterial3D

func _ready() -> void:
	ship = Ship.instantiate(); add_child(ship)
	# the light at the end: a soft disc in the stern
	_glow = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(46, 34); _glow.mesh = q; _sun_mat = StandardMaterial3D.new(); _sun_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _sun_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; _sun_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _sun_mat.cull_mode = BaseMaterial3D.CULL_DISABLED; _sun_mat.disable_fog = true
	var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, 0.35, 1.0]); gr.colors = PackedColorArray([Color(1, 0.93, 0.78, 1), Color(1, 0.72, 0.42, 0.55), Color(1, 0.5, 0.2, 0.0)]); g.gradient = gr; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5); _sun_mat.albedo_texture = g; _glow.material_override = _sun_mat; _glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _glow.position = Vector3(0, 5, -96); _glow.visible = false; ship.add_child(_glow); away()
func warm() -> void:
	ship.visible = true; ship.process_mode = Node.PROCESS_MODE_INHERIT; _glow.visible = true
	for k in 2: ship.detail = 1 + k; ship.global_position = Sim.cam_transform * Vector3(0, -20, -160); for i in 4: await get_tree().process_frame
	ship.detail = 0; away()
func away() -> void:
	if _loud > 0.0: _loud = 0.0; get_tree().call_group(&"audio", &"ship", 0.0)
	phase = &""; ship.visible = false; ship.process_mode = Node.PROCESS_MODE_DISABLED; d = -1000.0; lost = false; _glow.visible = false; if S and S.ocean and _fire > 0.0: _burn(0.0)

## Far away before the low sun its shadow would end on the sea as a hard line
func _shade(yes: bool) -> void: for m: Node in ship.find_children("*", "MeshInstance3D", true, false): if m.name != &"lamps" and m != _glow: (m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if yes else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _show() -> void: _shade(true); ship.visible = true; ship.process_mode = Node.PROCESS_MODE_INHERIT; ship.broken = 0.0; _glow.visible = false; lost = false; _white = false
## It comes over the horizon right before him, wherever he looks: first only a black shape, then the lamps go on, then the mouth opens
func reveal() -> void:
	_show(); _shade(false); _cover = 0.0; phase = &"wake"; _t = 0.0; d = -1000.0; ship.lights = 0.0; ship.suck = 0.3; ship.mouth_open = 0.0; var f := -Sim.cam_transform.basis.z; f.y = 0.0; f = f.normalized(); if f.z > -0.5: f = Vector3(0.5 * signf(f.x), 0, -1).normalized()      # always on the open sea
	var to := f.rotated(Vector3.UP, 0.13); var z := (to.cross(Vector3.UP) * -0.92 - to * 0.38).normalized(); _sea = Sim.rider.pos + to * 560.0
	ship.global_transform = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(_sea.x, -64.0, _sea.z))
var _sea := Vector3.ZERO
var _cover := 0.0
func view_to_ship() -> Vector3: var q := _sea - Sim.rider.pos; return Vector3(q.x, 0, q.z).normalized()
## It would stand at the edge of the picture or outside: then the picture turns to it
func hard_to_see() -> bool: var f := -Sim.cam_transform.basis.z; f.y = 0.0; return f.normalized().dot(view_to_ship()) < 0.94
## The last wave rises before it: the ship goes down behind the wave, so that nobody sees it change its place
func cover(dt: float) -> void: _cover = minf(_cover + dt / 2.0, 1.0)
func start(seconds: float, side_: float) -> void: _show(); side = side_; phase = &"line"; _t = 0.0; d = -seconds * SPEED; ship.lights = 1.0; ship.mouth_open = 0.0; ship.suck = 0.4; _off = 3.0; _white = false; _lift = 0.0; _find()
## He is out. The ship lies between him and the sun now, black and broken, and goes down while he watches. (It was put there while the picture was full of light: he leaves it to the shore side and turns to the sea.)
func let_go() -> void:
	phase = &"free"; _t = 0.0; _hit = 0.0; _glow.visible = false; var r := Sim.rider
	ship.global_transform = Transform3D(Basis(Vector3.UP, 0.62), Vector3(r.pos.x + side * 70.0 - 98.0, 0.0, r.pos.z - 268.0)); ship.broken = 0.36; ship.suck = 0.0; _shade(false)

func _find() -> void:
	var r := Sim.rider; var best := 60.0; _wave = -1
	for i in 8:
		var dz := absf(r.pos.z - Sim.wave_a[i * 4] - OceanMesh.bend(r.pos.x)); if Sim.wave_a[i * 4 + 1] > 3.0 and dz < best: best = dz; _wave = i

## The sound of the ship: 0 far .. 1 in the mouth and the tunnel
var _loud := 0.0
func _sound(dt: float) -> void:
	var w := 0.0
	match phase:
		&"wake": w = 0.18 * smoothstep(0.3, 3.0, _t)
		&"line": w = lerpf(0.25, 1.0, smoothstep(-190.0, 0.0, d)) * (1.0 - 0.7 * smoothstep(LIGHT_AT, WHITE_AT, d))
	if w == _loud and phase != &"wake" and phase != &"line": return      # audio lets the sound die when nobody calls: while the ship is there it hears of it in every frame
	_loud = move_toward(_loud, w, dt * 0.8); get_tree().call_group(&"audio", &"ship", _loud)
func update(dt: float) -> void:
	_t += dt; var r := Sim.rider; _sound(dt)
	match phase:
		&"wake": ship.global_position.y = lerpf(-64.0, 0.0, smoothstep(0.0, 2.8, _t)) - 70.0 * smoothstep(0.0, 1.0, _cover); ship.lights = smoothstep(2.4, 4.6, _t); ship.mouth_open = smoothstep(4.5, 8.0, _t)
		&"line": _line(dt, r)
		&"free": _sink(dt)

func _line(dt: float, r) -> void:
	# far away it keeps the time of the wave; near him his own speed counts, and he can never stop it
	var near := smoothstep(-70.0, -30.0, d); var own := maxf(side * r.vel.x, 10.0); d += lerpf(SPEED, own, near) * dt
	if d < -12.0 and not S.sea.on_wave: lost = true
	if Shot.arg("tell") != "" and (r.line.is_empty() or lost) and d < 0.0: print("OFF %.2f d %.0f %s y01 %.2f b %.2f foam %.1f vel %s off %.2f left %.1f keys %s tide" % [Sim.time, d, r.mode, r.y01, r.b, r.foam, r.vel.snappedf(0.1), S.sea._off, Sim.waves.left, [Input.is_key_pressed(KEY_A), Input.is_key_pressed(KEY_D), Input.is_key_pressed(KEY_SPACE)]])
	if lost: return
	var c: float = Sim.wave_a[_wave * 4] if _wave >= 0 else r.pos.z; var goal: float = r.pos.z - c; _off = lerpf(_off, clampf(goal, -6.0, 26.0), 1.0 - exp(-dt * lerpf(0.9, 2.5, smoothstep(20.0, 60.0, d)))); _z = c + _off
	if d > 0.0: _z = clampf(_z, r.pos.z - 5.0, r.pos.z + 5.0)      # never through the wall, whatever he does
	# tunnel_point has a small swing: the ship gives way so that he stays in the middle
	var b := Basis(Vector3.UP, atan2(-side, 0.0)); var local: Vector3 = ship.global_transform.affine_inverse() * ship.tunnel_point(clampf(d + 4.0, 0.0, ship.tunnel_length))
	ship.global_transform = Transform3D(b, Vector3(r.pos.x + side * (-d + 88.0), _lift - 60.0 * (1.0 - smoothstep(0.0, 1.6, _t)), _z) - b * Vector3(local.x, 0, 0))
	_raise(dt, r)
	if Shot.arg("tell") != "" and int(_t * 2.0) != int((_t - dt) * 2.0): _tell(r)
	ship.mouth_open = smoothstep(-150.0, -60.0, d); ship.suck = lerpf(0.4, 1.0, smoothstep(-120.0, -20.0, d)); ship.broken = 0.30 * smoothstep(15.0, 150.0, d)
	_burn(smoothstep(-14.0, 22.0, d) * (1.0 - smoothstep(LIGHT_AT, WHITE_AT, d))); _sparks(dt, r)
	var l := smoothstep(LIGHT_AT - 60.0, WHITE_AT, d); _glow.visible = l > 0.0; _sun_mat.albedo_color = Color(1, 1, 1) * (l * l * 6.0); _glow.scale = Vector3.ONE * (0.6 + 1.6 * l)
	if d > WHITE_AT - 16.0 and S.veil._to < 1.0: S.veil.to(Color(1.0, 0.95, 0.86), 1.0, 0.75)
	if d > WHITE_AT and not _white and S.veil.level() > 0.985: _white = true; _new_world()

## The wave lifts the ship when he comes near the roof (he lets go and rolls over the top of the wave): never his head in the steel
var _lift := 0.0
func _raise(dt: float, r) -> void:
	var need := 0.0
	for p: Vector3 in [r.pos + Vector3.UP * 2.0, Sim.cam_transform.origin]:
		var l: Vector3 = ship.global_transform.affine_inverse() * p; var at := 88.0 - l.z; if at > -6.0 and at < ship.tunnel_length: need = maxf(need, l.y + _lift - ship.tunnel_height(at) + 1.6)
	_lift = lerpf(_lift, clampf(need, 0.0, 6.0), 1.0 - exp(-dt * (4.5 if need > _lift else 1.0)))
## The camera stays inside the tunnel, whatever he does. story.gd calls it after the camera of the core is set
func keep_camera(cam: Camera3D) -> void:
	if phase != &"line" or d < -2.0: return
	var o := ship.global_transform; var l: Vector3 = o.affine_inverse() * cam.global_position; var at := 88.0 - l.z; if at < 0.0 or at > ship.tunnel_length: return
	var c: Vector3 = o.affine_inverse() * ship.tunnel_point(at); var w := ship.tunnel_half_width(at) - 0.9; var q := Vector3(clampf(l.x, c.x - w, c.x + w), minf(l.y, ship.tunnel_height(at) - 0.7), l.z); cam.global_position = o * l.lerp(q, smoothstep(0.0, 12.0, at))      # soft at the mouth, where there is much room

## The burning tunnel throws its light on the water
var _fire := 0.0
func _burn(k: float) -> void:
	if S.ocean == null or S.world == null or absf(k - _fire) < 0.002 and k > 0.0 and k < 1.0: return
	if k == _fire: return
	_fire = k; var m: Dictionary = S.world.mood.duplicate(); if k > 0.0:
		var q := k * 0.6; var a := PackedVector3Array(); var warm := [Vector3(1.0, 0.36, 0.10), Vector3(1.0, 0.36, 0.10), Vector3(0.9, 0.30, 0.07), Vector3(0.2, 0.07, 0.02), Vector3(1.0, 0.36, 0.10), Vector3(1.0, 0.36, 0.10)]
		for i in 6: a.append((m.amb[i] as Vector3).lerp(warm[i] * 0.55, q) if m.amb.size() == 6 else warm[i])
		m.amb = a; m.foam_tint = (m.foam_tint as Vector3).lerp(Vector3(1.7, 0.75, 0.42), q); m.night = float(m.night) * (1.0 - 0.75 * q)
	S.ocean.set_mood(m)
func _sparks(dt: float, r) -> void:
	_spark -= dt; if d < 6.0 or d > 160.0 or _spark > 0.0 or S.fx == null: return
	_spark = randf_range(0.10, 0.34); var at := d + randf_range(14.0, 34.0); var p := ship.tunnel_point(minf(at, 172.0)); var s := signf(randf() - 0.5); p += Vector3(0, randf_range(4.0, 9.0), s * ship.tunnel_half_width(minf(at, 172.0)) * 0.95); S.fx.sparks(p, Vector3(r.vel.x * 0.2, 2.0, -s * 5.0 + r.vel.z), 1.0)
	if randf() < 0.3: S.fx.tide_hit(p, Vector3(0, 0, -s), false)

## Behind the white picture: sunrise, a low sea, the ship stays behind him and dies
func _new_world() -> void:
	_fire = 0.0; if S.world: S.world.apply_mood(&"sunrise", 0.0)
	Sim.waves.calm(200.0); _glow.visible = false; d += 14.0; S.veil.to(Color(1.0, 0.95, 0.86), 0.0, 2.6)
## The giant has jumped on it: now it goes down for ever
var _hit := 0.0
func struck() -> void: _hit = 0.01
func _sink(dt: float) -> void:
	var r := Sim.rider; if r.speed > 4.0 and _t > 6.0: ship.global_position += Vector3(r.vel.x, 0, r.vel.z) * dt * 0.92      # who does not let go rides on: the wreck stays in his picture until the giant has jumped on it
	if _hit > 0.0: _hit += dt; ship.global_position.y -= dt * 9.0 * smoothstep(0.0, 1.6, _hit)
	ship.broken = clampf(ship.broken + dt * 0.05, 0.0, 1.0); ship.global_position.y -= dt * 2.6 * smoothstep(11.0, 18.0, _t)
	if S.fx and _t < 21.0 and ship.smoke.size(): for k in 2: S.fx.smoke(ship.smoke[(k * 5 + 1) % ship.smoke.size()].global_position, Vector3(-3.0, 7.0, 1.0), 1.0)
	if _t > 62.0: away()

## Tests: how far he and the camera are from the walls and the roof (minus = inside the steel)
func _tell(r) -> void:
	var o := ship.global_transform.affine_inverse(); var t := "RIDE %.1f d %.0f %s v %.0f wave %.1f" % [Sim.time, d, r.mode, side * r.vel.x, r.H]
	for q: Array in [["man", r.pos + Vector3.UP * 1.6], ["cam", Sim.cam_transform.origin]]:
		var l: Vector3 = o * q[1]; var at := 88.0 - l.z
		if at > 0.0 and at < ship.tunnel_length: var c: Vector3 = o * ship.tunnel_point(at); t += "   %s wall %.1f roof %.1f" % [q[0], ship.tunnel_half_width(at) - absf(l.x - c.x), ship.tunnel_height(at) - l.y]
		else: t += "   %s out" % q[0]
	print(t + "   lift %.1f" % _lift)
