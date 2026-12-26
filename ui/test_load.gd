extends Node3D
## Loads all modules that exist behind the loading picture. Prints the longest frame and the time.   --quit=20 or --shot=
var _worst := 0.0
var _last := 0
var _on := true
var _where := ""
func _ready() -> void:
	var cam := Camera3D.new(); cam.add_to_group("main_camera"); add_child(cam); cam.far = 9000.0; cam.current = true; var t := Time.get_ticks_msec(); _cam = cam
	await $Ui.load_game(["res://world/world.tscn", "res://ocean/ocean.tscn", "res://surfer/surfer.tscn", "res://fx/fx.tscn", "res://audio/audio.tscn"], self); _on = false
	print("LOAD: %d ms, longest frame %d ms at %s, start of each module: %s" % [Time.get_ticks_msec() - t, _worst, _where, $Ui.load_log])
var _cam: Camera3D
func _process(_d: float) -> void:
	_cam.global_transform = Sim.cam_transform; _cam.fov = Sim.cam_fov_deg; var n := Time.get_ticks_usec(); if _last and _on: if (n - _last) / 1000.0 > _worst: _worst = (n - _last) / 1000.0; _where = "%.2f %s" % [$Ui._goal, $Ui._load_text.text]
	_last = n
