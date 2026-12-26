extends Node3D
## Test of the world module with a simple sea. --view=ride|land|left|right|sea|high|beach|sun|headland ; --quality=0..3 ; --views=land,sea,ride@12 for many pictures in one run
const VIEWS := {"land": [Vector3(0, 3, 0), Vector3(-0.35, 0.10, 0.94), 60.0], "land2": [Vector3(0, 3, 0), Vector3(0.45, 0.10, 0.89), 60.0], "left": [Vector3(0, 4, 0), Vector3(-0.98, 0.03, 0.08), 62.0], "right": [Vector3(0, 4, 0), Vector3(0.98, 0.03, 0.08), 62.0], "sea": [Vector3(0, 3, 0), Vector3(0.1, 0.05, -1), 62.0], "sun": [Vector3(0, 3, 0), Vector3(-0.6, 0.12, -0.78), 62.0], "high": [Vector3(0, 60, 0), Vector3(-0.3, -0.12, 1), 62.0], "beach": [Vector3(60, 3, 300), Vector3(0.35, 0.10, 1), 60.0], "beach2": [Vector3(60, 9, 330), Vector3(-0.9, -0.02, 0.55), 60.0],  "beach3": [Vector3(40, 3, 372), Vector3(0.45, 0.0, 1), 60.0], "sand": [Vector3(40, 3, 432), Vector3(-0.8, -0.18, 0.5), 60.0], "zoom": [Vector3(0, 6, 0), Vector3(-0.2, 0.05, 1), 16.0], "zoomhead": [Vector3(0, 6, 0), Vector3(-1, 0.09, 0.1), 18.0], "zoomhill": [Vector3(0, 6, 0), Vector3(1, 0.05, 0.12), 18.0], "zoomland": [Vector3(0, 6, 0), Vector3(-0.35, 0.26, 1), 24.0], "zoomsea": [Vector3(0, 12, 0), Vector3(0.25, 0.01, -1), 16.0], "jump": [Vector3(0, 10, 0), Vector3(-0.35, 0.3, -0.9), 66.0]}
var _view := ""
func _ready() -> void:
	# Windows makes the window smaller than --resolution on a small screen: draw at the true size and let the window scale it
	var win := get_window(); win.content_scale_size = Vector2i(int(Shot.arg("w", "1920")), int(Shot.arg("h", "1080"))); win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT; win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	_view = Shot.arg("view", "ride"); var c: Camera3D = $Cam; c.current = true
	if _view != "ride": c.fov = VIEWS[_view][2]
	$World.apply_quality(int(Shot.arg("quality", "2"))); _place()
	if Shot.arg("views") != "": _tour()
	if Shot.arg("seq") != "": _seq(int(Shot.arg("seq")))
func _seq(n: int) -> void:   ## --view=.. --seq=20 : neighbouring frames, to look for flicker
	for i in 30: await get_tree().process_frame
	for i in n: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://%s_%02d.png" % [Shot.arg("out", "shots/world/seq/f"), i])
	get_tree().quit()
func _tour() -> void:   ## --views=a,b,ride@12 --out=shots/w : one picture of each view, then quit
	for w in Shot.arg("views").split(","):
		var p := w.split("@"); _view = p[0]
		if p.size() > 1: Sim.seek(float(p[1]))
		if _view != "ride": $Cam.fov = VIEWS[_view][2]
		for i in 14: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var f := "res://%s_%s.png" % [Shot.arg("out", "shots/world"), w.replace("@", "_")]; get_viewport().get_texture().get_image().save_png(f)
	get_tree().quit()
func _place() -> void:
	var c: Camera3D = $Cam
	if _view == "ride": c.global_transform = Sim.cam_transform; c.fov = Sim.cam_fov_deg
	else: var v: Array = VIEWS[_view]; var o := Vector3(float(Shot.arg("x", "0")), 0, Sim.zone); c.look_at_from_position(v[0] + o, v[0] + o + v[1])
	$Man.global_transform = Transform3D(Sim.rider.basis, Sim.rider.pos)
func _process(_d: float) -> void: _place()
