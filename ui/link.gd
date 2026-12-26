extends RefCounted
## The one place that talks to Sim. When Sim has no native core (it plays a recorded ride), a small stand-in keeps the states, so the interface can be used and tested alone.
const HEAT := 120.0
const HOLD := 0.8          ## seconds of A + D until the pause
const HOLD_SHOW := 0.12

var stand_in := false
var mode := &"heat"        ## the last ride: heat or free
var hold := 0.0            ## progress of the pause hold, 0..1
var _state := &"demo"
var _left := HEAT
var _both := 0.0
var _records := {}
var _result := {}

func _init() -> void:
	stand_in = not Sim.has_method(&"start") or Sim.get(&"native") == null
	if stand_in and Shot.arg("ride") != "" and Shot.arg("ui") == "": _state = &"free"

## demo, play, pause, over
func state() -> StringName:
	var s: StringName = _state if stand_in else StringName(Sim.state)
	if s == &"heat" or s == &"free": mode = s
	if s == &"demo" or s == &"over": return s
	return &"pause" if Sim.paused else &"play"

func start(m: StringName) -> void:
	mode = m; hold = 0.0; _both = 0.0
	if stand_in: _state = m; _left = HEAT; _result = {}; Sim.paused = false
	else: Sim.call(&"start", m); if Sim.paused: set_paused(false)

func set_paused(on: bool) -> void:
	if not stand_in and Sim.has_method(&"set_paused"): Sim.call(&"set_paused", on)
	else: Sim.paused = on

func quit_to_menu() -> void:
	if stand_in or not Sim.has_method(&"quit_to_menu"):
		_state = &"demo"; Sim.paused = false
		if not stand_in: Sim.call(&"start", &"demo")
	else: Sim.call(&"quit_to_menu")

func time_left() -> float:
	if mode != &"heat": return -1.0
	if stand_in: return _left
	var t: Variant = Sim.get(&"time_left"); return float(t) if t != null else -1.0

func result() -> Dictionary:
	var r: Variant = _result if stand_in else Sim.get(&"result"); return r if r is Dictionary else {}

func records() -> Dictionary:
	var r: Variant = _records if stand_in else Sim.get(&"records"); return r if r is Dictionary else {}

func record(m: StringName) -> float:
	var r: Variant = records().get(m, records().get(String(m), 0)); return float(r.get("total", r.get("score", 0))) if r is Dictionary else (float(r) if r != null else 0.0)

func poll(dt: float) -> void:
	var playing := state() == &"play"
	if not stand_in and &"pause_hold" in Sim: hold = float(Sim.get(&"pause_hold")); return
	var both := playing and Input.is_physical_key_pressed(KEY_A) and Input.is_physical_key_pressed(KEY_D)
	if not both: _both = 0.0
	elif _both >= 0.0:
		_both += dt
		if _both >= HOLD: _both = -1.0; set_paused(true)      # -1: used up until the keys are free
	hold = clampf(_both / HOLD, 0.0, 1.0)
	if stand_in and playing and mode == &"heat":
		_left = maxf(0.0, _left - dt)
		if _left <= 0.0: finish(Sim.score.duplicate())

## Stand-in only: the end of a heat
func finish(score: Dictionary) -> void:
	var old := record(&"heat"); var t := float(score.get("total", 0)); _result = score; _result["record"] = maxf(old, t); _result["prev"] = old; _result["new_record"] = t > old; _records["heat"] = maxf(old, t); _state = &"over"
