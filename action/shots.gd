extends Node3D
## SHOTS - his teal shots, the orange balls, and the flashes of light. Fixed pools: nothing is made during play. All fly in the frame that moves with the surfer.
const T := preload("tune.gd")
const Shapes := preload("shapes.gd")
class Bolt:
	var on := false
	var rel := Vector3.ZERO
	var vel := Vector3.ZERO
	var life := 0.0
	var target                         ## enemy
	var power := 1.0
	var how := &"shot"
	var id := -1                       ## number in fx
	var speed := 72.0
class Ball:
	var on := false
	var rel := Vector3.ZERO
	var vel := Vector3.ZERO
	var life := 0.0
	var from                           ## enemy
	var seen := 0.0                    ## how long the enemy was in the picture before the shot
	var id := -1
	var speed := 20.0
	var size := 1.0                    ## m: how near is a hit
class Flash:
	var t := 9.0
	var time := 0.3
	var rel := Vector3.ZERO
	var size := 1.0
	var color := Color.WHITE
	var node: MeshInstance3D
var A
var shots: Array[Bolt] = []
var balls: Array[Ball] = []
var flashes: Array[Flash] = []
var _aim: Array[MeshInstance3D] = []
var _tick := 0

func build(a) -> void:
	A = a; var b := BoxMesh.new(); b.size = Vector3.ONE; var beam := Shapes.beam()
	for i in 14: shots.append(Bolt.new())
	for i in T.MAX_BALLS + 10: balls.append(Ball.new())
	for i in 14: var x := Flash.new(); x.node = Shapes.quad(self, A.glow_mat, 1.0); flashes.append(x)
	for i in 3: var x := Shapes.node(b, beam, self); _aim.append(x)
	clear()

func clear() -> void:
	for x in shots: if x.on: _end(x)
	for x in balls: if x.on: _stop(x)
	for x in flashes: x.t = 9.0; x.node.visible = false
	for x in _aim: x.visible = false
func _fx() -> Node: var f: Node = A._get_fx(); return f if f and f.has_method(&"tide_shot") else null
## Seconds until the next ball reaches him (99 = none comes at him)
func arrives() -> float:
	var best := 99.0
	for x in balls: if x.on: best = minf(best, _time(x))
	return best
func _time(x: Ball) -> float:
	var v2 := maxf(x.vel.length_squared(), 1.0); var t: float = -(x.rel - A.chest_rel).dot(x.vel) / v2; if t < -0.02: return 99.0
	return maxf(0.0, t - T.BALL_HIT / sqrt(v2)) if (x.rel + x.vel * t).distance_to(A.chest_rel) < T.SPRAY_MISS else 99.0
func balls_now() -> int:
	var n := 0
	for x in balls: n += int(x.on)
	return n

func shoot(from: Vector3, target, power: float, how := &"shot", fast := false) -> void:
	for x in shots:
		if x.on: continue
		x.speed = T.SHOT_SPEED * (1.5 if fast else 1.0); var gap: Vector3 = target.rel - from; var t: float = gap.length() / x.speed; var d: Vector3 = (gap + target.vel * t).normalized(); x.on = true; x.rel = from; x.vel = d * x.speed; x.life = 0.9; x.target = target; x.power = power; x.how = how; var f := _fx(); x.id = f.tide_shot(A.anchor + from, x.vel + A.anchor_v, power > 1.0) if f else -1; return

func throw_ball(e, to: Vector3) -> bool:
	for x in balls:
		if x.on: continue
		x.size = T.BALL_HIT; x.speed = T.BALL_SPEED * (0.75 if A.easy else 1.0) * lerpf(1.0, 0.75, A.mercy); x.on = true; x.rel = e.rel; x.vel = (to - e.rel).normalized() * x.speed; x.life = 3.2; x.from = e; x.seen = e.seen; var f := _fx(); x.id = f.orange_ball(A.anchor + x.rel, x.vel + A.anchor_v) if f else -1; return true
	return false

## A shell of the Hound: fast, in a row, to a place on the wave.
func shell(e, from: Vector3, to: Vector3, speed: float) -> void:
	for x in balls:
		if x.on: continue
		x.size = T.SHELL_HIT; x.speed = speed; x.on = true; x.rel = from; x.vel = (to - from).normalized() * speed; x.life = 2.2; x.from = e; x.seen = e.seen; var f := _fx(); x.id = f.orange_ball(A.anchor + from, x.vel + A.anchor_v) if f else -1; return

func flash(rel: Vector3, size: float, color: Color, time := 0.28, ring := false) -> void:
	var best := flashes[0]
	for x in flashes: if x.t / x.time > best.t / best.time: best = x
	best.t = 0.0; best.time = time; best.rel = rel; best.size = size; best.color = color; best.node.visible = true; best.node.set_instance_shader_parameter(&"ring", 1.0 if ring else 0.0)

func update(dt: float) -> void:
	_tick += 1; var o: Vector3 = A.anchor
	for i in shots.size():
		var x := shots[i]; if not x.on: continue
		x.life -= dt; var was := x.rel
		if x.target and not x.target.dead:
			var to: Vector3 = x.target.rel - x.rel; var d := x.vel.normalized(); var want := to.normalized(); var ang := d.angle_to(want)
			if ang < 1.4 and ang > 0.001: d = d.slerp(want, minf(1.0, T.SHOT_TURN * (4.0 if x.how != &"shot" else 1.0) * dt / ang)); x.vel = d * x.speed
			x.rel += x.vel * dt; var near := Geometry3D.get_closest_point_to_segment(x.target.rel, was, x.rel)
			if near.distance_to(x.target.rel) < x.target.radius(): var e = x.target; _end(x); A.hit(e, x.power, x.how); continue
		else: x.rel += x.vel * dt
		if (_tick + i) % 2 == 0 and x.rel.y < 13.0 and Sim.water_between(o + x.rel - x.vel.normalized() * 2.6, o + x.rel + x.vel.normalized() * 0.6): _end(x); A.splash(o + x.rel, 0.35); continue
		if x.life <= 0.0: _end(x); continue
		if x.id >= 0: _fx().tide_move(x.id, o + x.rel, x.vel + A.anchor_v)
	for i in balls.size():
		var x := balls[i]; if not x.on: continue
		x.life -= dt; var was := x.rel; x.rel += x.vel * dt; var near := Geometry3D.get_closest_point_to_segment(A.chest_rel, was, x.rel)
		if near.distance_to(A.chest_rel) < x.size and A.touch(x): _stop(x); flash(near, 5.0, T.HURT, 0.3); continue
		if (_tick + i) % 2 == 0 and Sim.water_between(o + x.rel - x.vel.normalized() * 1.1, o + x.rel + x.vel.normalized() * 0.7): _stop(x); A.splash(o + x.rel, 0.7); continue
		if x.life > 0.0 and x.vel.dot(x.rel - A.chest_rel) > 0.0 and x.rel.distance_to(A.chest_rel) > 3.0: x.life = minf(x.life, 0.12)   # it has passed him: it goes out before it reaches the camera
		if x.life <= 0.0: _stop(x); continue
		if x.id >= 0: _fx().ball_move(x.id, o + x.rel, x.vel + A.anchor_v)
	for x in flashes:
		if x.t >= x.time: x.node.visible = false
		else: x.t += dt; var q := clampf(x.t / x.time, 0.0, 1.0); x.node.position = o + x.rel; x.node.scale = Vector3.ONE * x.size * (0.45 + 0.75 * sqrt(q)); x.node.set_instance_shader_parameter(&"tint", Color(x.color, 2.4 * (1.0 - q) * (1.0 - q)))

## The thin line of aim: it follows him, then it stands still for a moment. That is when he must move.
func aims(list: Array) -> void:
	var n := 0
	for e in list:
		if n >= _aim.size() or e.kind != &"gull" or e.state != &"warn": continue
		var q: float = e.warning(); var lock: bool = e.st > T.GULL_WARN - T.GULL_LOCK; _aim[n].visible = true; _beam(_aim[n], A.anchor + e.rel, A.anchor + e.aim, 0.05 if not lock else 0.10); _aim[n].set_instance_shader_parameter(&"tint", Color(T.HURT_HOT if lock else T.HURT, 1.6 if lock else 0.25 + 0.4 * q)); n += 1
	for i in range(n, _aim.size()): _aim[i].visible = false

func _beam(n: Node3D, a: Vector3, b: Vector3, w: float) -> void:
	var d := b - a; var l := d.length(); if l < 0.05: return
	var z := d / l; var x := Vector3.UP.cross(z).normalized(); n.transform = Transform3D(Basis(x * w, z.cross(x) * w, z * l), (a + b) * 0.5)
func _end(x: Bolt) -> void:
	if x.id >= 0 and _fx(): _fx().tide_end(x.id)
	x.on = false; x.target = null; x.id = -1
func _stop(x: Ball) -> void:
	if x.id >= 0 and _fx(): _fx().ball_end(x.id)
	x.on = false; x.id = -1

## His spray: balls that arrive in less than `soon` seconds turn to water and fly back to the one who threw them. all = every ball that is near, wherever it goes (surge, blast).
func throw_back(soon: float, fast: bool, all := false) -> int:
	var n := 0
	for x in balls:
		if not x.on or (_time(x) > soon and not (all and x.rel.distance_to(A.chest_rel) < 34.0)): continue
		n += 1; var from = x.from; var p := x.rel; _stop(x); var to = from if from and not from.dead else null
		if to == null:   # the thrower is gone: the next one gets it
			for e in A.enemies: if e.kind == &"gull" and e.in_view and (to == null or e.dist < to.dist): to = e
		var f := _fx(); var way: Vector3 = ((to.rel - p).normalized() if to else A.ahead) * T.SHOT_SPEED; if f: f.ball_back(A.anchor + p, way + A.anchor_v)
		if to: shoot(p, to, 99.0 if fast else T.SPRAY_POWER, &"spray", fast)
	return n
