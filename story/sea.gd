extends RefCounted
## SEA - the waves of the story. The sea stays low; when the story needs a wave it orders one, and orders again until he rides it.
var height := 0.0                      ## 0 = no wave wanted, only low swell
var side := 0                          ## +1 / -1 along x, 0 = as it comes
var length := 30.0
var tubes: Variant = []
var on_wave := false                   ## he rides along a wave (a jump from it counts too)
var ride_time := 0.0                   ## seconds on this wave
var rides := 0                         ## how many waves he took since the last want()
var _ask := 0.0
var _quiet := 0.0
var _off := 9.0
var _fell := false
var _air := 0.0
func want(height_: float, side_ := 0, length_ := 30.0, tubes_: Variant = []) -> void: height = height_; side = side_; length = length_; tubes = tubes_; _ask = 0.0; rides = 0
func stop() -> void: height = 0.0; _quiet = 0.0
func quiet() -> void: if height <= 0.0 or _quiet <= 0.0: _quiet = 20.0; Sim.waves.calm(40.0)
## The wave that he rides is the ordered one (it has the ordered length: the last 6 s of it are the fall)
func ordered() -> bool: return on_wave and absf(Sim.waves.left + ride_time - (length - 6.0)) < 1.2
func update(dt: float) -> void:
	var r := Sim.rider; _ask -= dt; _quiet -= dt; var was := on_wave
	if not r.line.is_empty(): _off = 0.0; _air = 0.0
	elif r.mode == &"air": _air += dt; _off = 0.0 if _air < 4.0 else 9.0      # a jump belongs to the wave: his time to find the face again starts when he lands
	else: _off += dt
	on_wave = r.mode != &"wipeout" and _off < (1.4 if _air > 0.0 else 0.8); ride_time = ride_time + dt if on_wave else 0.0
	if on_wave and not was: rides += 1
	if _quiet < 0.0 and (height <= 0.0 or Sim.waves.next_in() < 0.0): _quiet = 20.0; Sim.waves.calm(40.0)      # never while an ordered wave is on its way: calm() would make it flat again
	var fell: bool = r.mode == &"wipeout"; var t: float = Sim.waves.next_in()
	if fell and not _fell and height > 0.0: _ask = 0.5                     # the wave that comes now rolls over him: order the one behind it at once, so that he waits only a short time after the fall
	_fell = fell
	if t < 0.0 and _ask > 0.6: _ask = 0.6                                  # nothing is on its way any more: do not wait with the next order
	if height <= 0.0 or (on_wave and Sim.waves.left > 3.0) or _ask > 0.0 or (not fell and not on_wave and (r.speed < 6.0 or r.basis.z.z > 0.3)): return   # while the old wave dies the next one is already on its way; who sits or rides to the shore gets no wave: the sea waits for him
	_ask = 3.0
	if t < 0.0 or t > 9.0 or (fell and t < 4.0): Sim.waves.request(6.5, height, side, length, tubes)
