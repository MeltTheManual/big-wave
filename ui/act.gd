extends RefCounted
## The one place that reads the action module (group "action", names in docs/gauntlet/action_data.md). A name that is missing there gets a quiet value here.
const HELP := Color(0.36, 0.95, 0.86)
const HELP_HOT := Color(0.86, 1.0, 0.98)
const HURT := Color(1.0, 0.45, 0.12)
const HURT_HOT := Color(1.0, 0.22, 0.08)
const DASH_COST := 20.0
signal happened(type: StringName, data: Dictionary)
signal paid(name: String, points: int, mult: float)      ## a kill or a perfect spray goes into the combo

var A: Node = null
var on := false                        ## there is a fight module, it is in use, and he rides
var tide := 0.0
var dry := false
var lights := 5
var light_next := 0.0
var dash_wait := 0.0                   ## 1 = just used, 0 = ready
var dash_on := 0.0
var ready_dash := true
var surge := false
var surge_on := 0.0
var spray := 0.0                       ## over 0: a hard turn NOW throws the ball back
var perfect := false
var blocked := 0.0
var enemies: Array = []
var target = null
var offer := 0.0
var in_tube := false
var show_tube := false                 ## the depth arc: as long as he is in the tube with an awake glove, in a fight or not, and always when it gets dangerous
var tube_depth := 0.0
var tube_danger := 0.0
var spit_in := -1.0
var fighting := false
var told := false                      ## the story leads the fights
var show := true                       ## TIDE and lights may be seen: not while the glove sleeps, and in the story only in a fight or when the glove wakes

func find(tree: SceneTree) -> void:
	if A and is_instance_valid(A): return
	A = tree.get_first_node_in_group(&"action")
	if A and A.has_signal(&"combo_event"): A.connect(&"combo_event", func(n: String, p: int, m: float) -> void: paid.emit(n, p, m))
	if A and A.has_signal(&"event"): A.connect(&"event", func(t: StringName, d: Dictionary) -> void: happened.emit(t, d))

func number(n: StringName, def := 0.0) -> float: var v: Variant = A.get(n); return float(v) if v is float or v is int or v is bool else def
func read(playing: bool) -> void:
	on = A != null and is_instance_valid(A) and playing
	if not on: return
	var mode: Variant = A.get(&"mode"); var used: bool = not mode is StringName or not (mode == &"free" or mode == &"heat"); var e: Variant = A.get(&"enemies"); enemies = e if e is Array else []
	if not used and enemies.is_empty(): on = false; return
	tide = number(&"tide"); dry = number(&"dry") > 0.0; lights = int(number(&"lights", 5.0)); light_next = number(&"light_next"); dash_wait = clampf(number(&"dash_wait"), 0.0, 1.0); dash_on = number(&"dash_on"); ready_dash = tide >= DASH_COST and dash_wait <= 0.0; surge = number(&"surge_ready") > 0.0; surge_on = number(&"surge_on")
	spray = number(&"spray_window"); perfect = number(&"spray_perfect") > 0.0; blocked = number(&"spray_blocked"); offer = number(&"offer"); in_tube = number(&"hidden_in_wave") > 0.0; tube_depth = number(&"tube_depth"); tube_danger = number(&"tube_danger"); spit_in = number(&"spit_in", -1.0); fighting = number(&"fighting") > 0.0
	told = mode is StringName and mode == &"told"; show = not (number(&"asleep") > 0.0) and (not told or fighting or number(&"waking", 1.0) < 1.0)
	show_tube = in_tube and (not (number(&"asleep") > 0.0) or tube_danger > 0.05)
	target = A.get(&"target"); if target and target.dead: target = null
