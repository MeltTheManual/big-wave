extends RefCounted
## ENEMY - what the Gull and the Rider have in common. It lives in the frame that moves with the surfer: rel = place beside him (x, z), y = metres over the still sea. So "20 m/s" means 20 m/s as he sees it.
const T := preload("tune.gd")
const Shapes := preload("shapes.gd")
var A                                  ## the action module
var kind := &"gull"
var id := 0
var life := 3.0
var most := 3.0
var rel := Vector3.ZERO
var vel := Vector3.ZERO                ## in the moving frame
var acc := Vector3.ZERO
var state := &"come"
var st := 0.0                          ## seconds in this state
var wait := 0.0                        ## seconds until it may attack again
var seen := 0.0                        ## seconds in the picture without a break
var hidden := 9.0                      ## seconds out of the picture
var in_view := false                   ## in the picture and not behind water
var free_line := false                 ## no water between it and him
var ndc := Vector3.ZERO                ## place in the picture: x, y -1..1, z = metres before the camera
var dist := 99.0
var flash := 0.0
var dead := false
var gone := false                      ## with dead: it leaves without a wreck and without a kill
var parts := {}
var phase := 0.0

func world() -> Vector3: return A.anchor + rel
func warning() -> float: return 0.0    ## 0 = quiet, 0..1 = the attack comes
func weight() -> int: return int(attacking())                          ## how much of the attention of the player it takes (2 at most for all)
func radius() -> float: return 1.25
func set_state(s: StringName) -> void: state = s; st = 0.0
func attacking() -> bool: return false
func open() -> bool: return attacking()                              ## the eye is open: full damage
func can_attack() -> bool: return false
func attack() -> void: pass
func update(_dt: float) -> void: pass

## Soft spring to a goal (critically damped), with a limit of the force so that it flies arcs.
func seek(goal: Vector3, w: float, dt: float, force := 40.0) -> void:
	acc = ((goal - rel) * w * w - vel * 2.0 * w).limit_length(force); vel += acc * dt; rel += vel * dt

## Once per frame, before update. The two questions about the water are asked every 4th frame, each enemy in its turn.
func look(dt: float, tick: int) -> void:
	st += dt; wait -= dt; _age += dt * float(A.on_wave) * (1.0 + 2.0 * A.mercy); flash = maxf(0.0, flash - dt * 7.0); var p := world(); ndc = A.project(p); dist = p.distance_to(A.chest); var inside := ndc.z > 1.0 and absf(ndc.x) < 0.96 and absf(ndc.y) < 0.95
	if (tick + id) % 4 == 0: var top := p + Vector3.UP * (1.1 if kind == &"rider" else (1.6 if kind == &"hound" else 0.0)); free_line = A.clear(top, A.chest); _water = A.clear(top, Sim.cam_transform.origin)   # a ski lies in the water: ask from the head of the guard
	in_view = inside and _water and ndc.z < 75.0
	if in_view: seen += dt; hidden = 0.0
	else:
		hidden += dt; if hidden > 0.25: seen = 0.0
var _water := true

var heavy := false                     ## only the lip (or a surge) breaks it
func shaken(_way: Vector3) -> void: pass
var _age := 0.0                       ## seconds of fight
## It wears out: the longer it fights, the more each shot does. So a simple player who only holds the fire can finish too, slowly.
func worn() -> float: return 1.0 + 6.0 * smoothstep(18.0, 45.0, _age)
func hurt(d: float, how: StringName) -> void:
	if dead or state == &"pulled": return
	life -= d; flash = 1.0
	if life <= 0.01: dead = true; A.killed(self, how)
## It is beaten: it turns over, falls and hits the water. true = gone.
var _roll := Vector3.ZERO
func start_fall(how: StringName) -> void:
	st = 0.0; var out: Vector3 = A.ahead * 9.0 + A.shore * 7.0 + (rel - A.chest_rel).normalized() * 5.0; vel = vel * 0.25 + out * (0.4 if how == &"wave" else 1.0) + Vector3(0, 1.0 if how == &"wave" else 6.5, 0); _roll = Vector3(A.rng.randf_range(4, 9), A.rng.randf_range(-3, 3), A.rng.randf_range(-8, 8))
	parts.glow.visible = false; break_up(0.0); _in_parts = false
	if kind == &"gull": var f = A._get_fx(); if f and f.has_method(&"wreck"): f.wreck(kind, parts.root.global_transform, vel + A.anchor_v); parts.model.visible = false; _in_parts = true
var _in_parts := false                 ## fx shows real pieces, they smoke and splash by themselves
func break_up(_k: float) -> void: pass ## 0..1 the model falls to pieces
## It flies out before him and to the open side, and it never crosses the line between the camera and him.
func fall(dt: float) -> bool:
	st += dt; break_up(st / 1.15); vel.y -= 15.0 * dt; var cam: Vector3 = Sim.cam_transform.origin - A.anchor; var near := Geometry3D.get_closest_point_to_segment(rel, cam, A.chest_rel); var gap := rel - near; var l := gap.length()
	if l < 6.0: var push: Vector3 = gap * Vector3(1, 0.3, 1); push = (push.normalized() if push.length() > 0.3 else Vector3.ZERO) + A.shore * 0.8 + A.ahead * 0.8; vel += push.normalized() * (6.0 - l) * 32.0 * dt
	rel += vel * dt; var r: Node3D = parts.root; r.transform = Transform3D(r.transform.basis.rotated(_roll.normalized(), _roll.length() * dt), world()); if not _in_parts: A.smoke(world(), vel * 0.4 + A.anchor_v * 0.6, 0.9 if kind == &"rider" else 0.5)
	if rel.y < A.water(rel) - 0.3 and vel.y < 0.0 or st > 2.5:
		if not _in_parts: A.splash_big(world(), vel + A.anchor_v, 3.0 if kind == &"rider" else 1.0)
		return true
	return false
func remove() -> void:
	if kind == &"gull": parts.model.visible = true
	A.give_back(kind, parts)
