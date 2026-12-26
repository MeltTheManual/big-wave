extends Node
## Joined game with its real loading screen: prints every frame longer than 40 ms until the title opens, and how long the parts of the ocean took.
var last := Time.get_ticks_usec(); var t0 := Time.get_ticks_msec(); var n := 0; var bad := 0; var calm := 0
func _ready() -> void: add_child((load("res://main/main.tscn") as PackedScene).instantiate())
func _process(_d: float) -> void:
	var now := Time.get_ticks_usec(); var ms := (now - last) / 1000.0; last = now; n += 1; var o := get_tree().get_first_node_in_group("ocean"); var st: int = o.load_log.size() if o else -1
	if ms > 40.0: bad += 1; print("START frame %d at %d ms: %.0f ms, ocean part %d" % [n, Time.get_ticks_msec() - t0, ms, st])
	if o and o.ready_to_draw: calm += 1
	if calm > 150:
		for u: Node in find_children("*", "", true, false): if "load_log" in u and u != o: print("START ui log: ", u.load_log)
		print("START ocean parts ms: ", o.load_log, "  ready ", o.ready_to_draw); get_tree().quit()
