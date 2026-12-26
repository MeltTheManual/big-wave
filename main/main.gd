extends Node3D
## MAIN - joins all modules and moves the camera. ui/ shows the loading screen and loads the others behind it; a module that is missing is skipped.
## For exact pictures: --only=world,ocean,surfer,fx loads these at once, without menus. --view=x,y,z,tx,ty,tz looks from a place relative to the rider.
const MODULES := ["world", "ocean", "surfer", "fx", "audio"]
@onready var cam: Camera3D = $Camera
var _view: PackedFloat32Array = []

func _ready() -> void:
	process_priority = -50   # after Sim (-100), before all modules
	cam.add_to_group("main_camera")
	if Shot.arg("view") != "": _view = PackedFloat32Array(Array(Shot.arg("view").split(",")).map(func(s: String) -> float: return s.to_float()))
	var only := Shot.arg("only")
	var extra: Array = ["action", "story"] if only == "" or Shot.arg("story") != "" else (["action"] if Shot.arg("action") != "" else [])   # the whole game. The story waits for the menu, --story=first|red|black|end starts it at once
	if only != "":
		for m in Array(only.split(",")) + extra: add_child((load("res://%s/%s.tscn" % [m, m]) as PackedScene).instantiate())
		_quality.call_deferred(int(Shot.arg("quality", "2"))); return
	var ui: Node = (load("res://ui/ui.tscn") as PackedScene).instantiate(); add_child(ui)
	if Shot.arg("check") != "": var k: Node = (load("res://main/check.gd") as GDScript).new(); k.ui = ui; add_child(k)
	var paths := (MODULES + extra).map(func(m: String) -> String: return "res://%s/%s.tscn" % [m, m]); await ui.load_game(paths, self)

func _quality(level: int) -> void:
	for c in get_children(): if c.has_method(&"apply_quality"): c.call(&"apply_quality", level)

func _process(_d: float) -> void:
	if _view.size() == 6:
		var p := Sim.rider.pos + Vector3(_view[0], _view[1], _view[2]); cam.look_at_from_position(p, Sim.rider.pos + Vector3(_view[3], _view[4], _view[5])); cam.fov = float(Shot.arg("fov", "50"))
	else: cam.global_transform = Sim.cam_transform; cam.fov = Sim.cam_fov_deg
