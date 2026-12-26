extends RefCounted
## TAKE - Heat and Free surf: with W alone he goes over the waves. While he has not taken two waves himself in this mode, one line says at the right moment which key takes this one.
## Core: a turn key up to 1.5 s before the face, or held, takes the wave; from 40 m on it turns him by itself. So the line comes SOON seconds before the wave.
const SOON := 2.7
const ENOUGH := 2
const WATCH := 0.25                     ## s before the line: how fast does the white water come nearer?
const ROOM := 12.0                     ## m of free face that he needs when the wave is there (core: 14 at the take-off)
const BIG := 5.5                       ## m, a wave that carries him
var key := ""                          ## "A" or "D" while the line stands, "" = nothing to say
var turn := ""                         ## "A" or "D": the shorter way round to the sea, while he rides with his back to it, "" = nothing to say
var side := 0                          ## +1 / -1 along x: the open face
var dist := 0.0                        ## m to its crest
var _room := 0.0; var _eye := 0.0     ## the free face before him and the seconds that it has been watched
var _id := -1; var _counted := false; var _off := 9.0

func reset() -> void: turn = ""; _back = 0.0; key = ""; _id = -1; _counted = false; _off = 9.0
static func bend(x: float) -> float: return 5.0 * sin(x * 0.0113) + 3.0 * sin(x * 0.0271 + 1.3)      ## of all crests, the same as in field.cpp

const BACK := 3.0                      ## s with his back to the sea before the line comes
const TURNS := 3                       ## so many times in each mode
const AGAIN := 9.0                     ## s: he has not done it, say it once more
var _back := 0.0
## After a long ride he looks to the shore, and with W alone he runs from the next wave as fast as it comes. Call it after update(). Answer: the line comes now
func round_(dt: float, may: bool) -> bool:
	var r = Sim.rider; var z: float = r.basis.z.z
	if key != "" or not r.line.is_empty() or r.mode != &"ride" or r.speed < 3.0 or z < -0.3: turn = ""; _back = 0.0; return false
	if turn == "" and z < 0.2: _back = 0.0; return false      # he goes along the shore line or turns already
	_back += dt; if turn != "" and _back > BACK + AGAIN: turn = ""; _back = 0.0
	if turn != "" or _back < BACK or not may: return false
	turn = "A" if r.basis.z.x > 0.0 else "D"; return true      # decided once: the key must not change while he turns

## Which key takes the wave that comes now? Call it in each picture. Answer: he has just taken one himself (a ride of 1 s)
func update(dt: float) -> bool:
	var r = Sim.rider; var line: bool = not r.line.is_empty(); _off = 0.0 if line else _off + dt
	if _off > 4.0: _counted = false      # a jump from the wave and back is still the same wave
	var took: bool = line and not _counted and float(r.line.time) > 1.0; if took: _counted = true
	if line or r.mode != &"ride" or r.speed < 3.0 or Sim.wave_a.size() < 32: key = ""; _id = -1; return took
	var best := -1; var near := 1e9
	for i in 8:
		var d: float = r.rest.y - Sim.wave_a[i * 4] - bend(r.rest.x); if Sim.wave_a[i * 4 + 1] * (1.0 - Sim.quiet) > BIG and d > -8.0 and d < near: near = d; best = i
	var sec: float = near / (13.0 + maxf(0.0, -r.vel.z)) if best >= 0 else 99.0; if sec > SOON + WATCH: key = ""; _id = -1; _eye = 0.0; return took
	dist = near
	if best != _id and _eye < WATCH:
		var now_: float = Sim.native.surface(r.rest.x, Sim.wave_a[best * 4] + bend(r.rest.x)).ahead; if _eye <= 0.0: _room = now_
		_eye += dt; key = ""; if _eye < WATCH: return took
		_room = now_ + (now_ - _room) / _eye * maxf(sec, 0.5)      # what is left of it when the wave is there
	if best != _id:      # decided once for each wave: the key must not change while he reads it
		_id = best; _eye = 0.0; var zr: float = Sim.wave_a[best * 4] + bend(r.rest.x); var a: Dictionary = Sim.native.surface(r.rest.x + 12.0, zr); var b: Dictionary = Sim.native.surface(r.rest.x - 12.0, zr); var f: Vector3 = r.basis.z
		if f.z < -0.3: side = (1 if f.x >= 0.0 else -1) if is_equal_approx(a.ahead, b.ahead) else (1 if a.ahead > b.ahead else -1); key = "D" if side > 0 else "A"      # he looks to the sea: the key of the open side, right = +x
		else: side = 1 if f.x >= 0.0 else -1; key = ("A" if side > 0 else "D") if _room > ROOM else ""      # he goes along the crest or to the shore: the key that turns him to the wave, and he goes on in his direction. When he runs into the white part, nothing is promised
	return took
