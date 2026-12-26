extends Node
## CHECK - plays the whole game with real key events and writes numbers. main.tscn -- --check=keys --shot=9999
## Each line of the plan: time after the title opened, key ("+W" down, "-W" up, "!name" picture and mark)
const PLANS := {
	"keys": "0:!rest 7:!rest_end 7:+W 8:=start 10:!go 13:+D 13.6:=turn 14:!turn_right 14.2:-D 15.5:+A 16.7:-A 20:!ride 22:-W 23.2:=sitdown 28:!let_go 32:!stopped 38:!stopped_end 38.5:+S 41.5:!back 42:-S 46:!still 47:+A 47:+D 48.6:!held 48.6:-A 48.6:-D 49.5:+W 49.7:-W 51:!resumed 52:+E 52.1:-E 53:!esc 53.5:!quit",
	"out": "0.5:+W 45:-W 52:!quit",
	"stop": "0.5:+W 14:-W 24:+W 34:-W 34:+S 38:-S 44:+W 52:+D 53.5:-D 55:+A 57:-A 60:-W 70:!quit",   # W up from full speed, S as a brake, both turns
	"fall": "0.5:+W 135:!quit",   # rides a wave, jumps late again and again until he falls, then plays on
	"wave": "0.5:+W 100:!quit",   # catches a wave like a player, see _surf()
	"line": "0.5:+W 30:!a 31:+J 31.3:-J 32:!b 36:!c 40:+J 40.4:-J 41:!d 50:!e 50:!quit",
}
const LIVE := "live"   # --check=live --log=<name>: a judge plays with tools/play.py. The whole game stands still while he thinks
const CODE := {"W": KEY_W, "S": KEY_S, "A": KEY_A, "D": KEY_D, "J": KEY_SPACE, "E": KEY_ESCAPE, "N": KEY_ENTER, "F": KEY_F, "X": KEY_SHIFT}   # F = shot, X = dash (only with --action=1)
var ui: Node
var _t := -1.0
var _plan: Array = []
var _log: FileAccess
var _last := 0
var _step := 0.0
var _was := Vector3.ZERO
var _cam := Vector3.ZERO

func _ready() -> void:
	process_priority = 500; process_mode = Node.PROCESS_MODE_ALWAYS; var n := Shot.arg("check"); _log = FileAccess.open("res://shots/join/%s.csv" % Shot.arg("log", n), FileAccess.WRITE); _log.store_line("t,state,paused,mode,x,y,z,speed,cx,cy,cz,fx,fy,fz,sit,line,real_ms,total,bx,by,bz,ux,uy,uz,cut,event")
	for s in PLANS.get(n, "").split(" ", false): var q: PackedStringArray = s.split(":"); _plan.append([float(q[0]), q[1]])
	Sim.event.connect(func(e: StringName, _d: Dictionary) -> void: _events.append(String(e)))
	if ui and not ui.is_open: await ui.opened
	_t = 0.0; print("CHECK open, load log ", ui.load_log if ui else "")
var _events: Array = []
var _ev_now: Array = []

func _process(d: float) -> void:
	var now := Time.get_ticks_usec(); var ms := (now - _last) / 1000.0; _last = now
	if _t < 0.0: _events.clear(); return
	var r = Sim.rider; var c: Vector3 = Sim.cam_transform.origin; var f: Vector3 = -Sim.cam_transform.basis.z
	_log.store_line("%.3f,%s,%d,%s,%.4f,%.4f,%.4f,%.3f,%.4f,%.4f,%.4f,%.5f,%.5f,%.5f,%.2f,%d,%.2f,%d,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%d,%s" % [_t, Sim.state, int(Sim.paused), r.mode, r.pos.x, r.pos.y, r.pos.z, r.speed, c.x, c.y, c.z, f.x, f.y, f.z, r.sit, int(r.line.size() > 0), ms, Sim.score.total, r.basis.z.x, r.basis.z.y, r.basis.z.z, r.basis.y.x, r.basis.y.y, r.basis.y.z, int(Sim.cam_cut), "+".join(_events)]); _ev_now = _events.duplicate(); _events.clear()
	while _plan.size() and _t >= _plan[0][0]:
		var k: String = _plan.pop_front()[1]
		if k == "!quit": _log.flush(); get_tree().quit(); return
		if k[0] == "!": _picture(k.substr(1))
		elif k[0] == "=": _strip(k.substr(1))
		else: var e := InputEventKey.new(); e.keycode = CODE[k[1]]; e.physical_keycode = CODE[k[1]]; e.pressed = k[0] == "+"; Input.parse_input_event(e)
	if Shot.arg("check") == LIVE: _live(r)
	if Shot.arg("check") == "wave": _surf(r)
	if Shot.arg("check") == "fall": _crash(r)
	_t += d

## LIVE: reads shots/play/<name>/cmd_NNN.txt ("W+D 1.5"), plays it, saves a picture each 0.5 s, writes out_NNN.json, then waits for the next command with the clock stopped
var _n := 0
var _until := -1.0
var _down: Array = []
var _next_pic := 0.0
var _pics: Array = []
var _seen: Array = []
func _live(r) -> void:
	var dir := "res://shots/play/%s/" % Shot.arg("log"); _seen.append_array(_ev_now)
	if _until >= 0.0:
		if _t >= _next_pic and _next_pic <= _until: _next_pic += maxf(0.5, (_until - _next_pic) / 12.0 if _until - _next_pic > 6.0 else 0.5); _live_pic(dir)
		if _t < _until: return
		_live_pic(dir); await RenderingServer.frame_post_draw; await get_tree().process_frame
		var f := FileAccess.open(dir + "out_%03d.tmp" % _n, FileAccess.WRITE)
		var o := {"t": snappedf(_t, 0.01), "state": String(Sim.state), "paused": Sim.paused, "mode": String(r.mode), "speed_m_s": snappedf(r.speed, 0.1), "sits": r.sit > 0.5, "on_wave": r.line.size() > 0, "wave_height_here_m": snappedf(r.H, 0.1), "next_wave_in_m": snappedf(r.ahead, 1.0), "score": Sim.score.total, "points_at_risk": Sim.score.pot, "multiplier": Sim.score.mult, "time_left_s": snappedf(Sim.time_left, 0.1), "events": _seen, "pictures": _pics}; var act := get_tree().get_first_node_in_group(&"action"); if act: o["action"] = act.call(&"report")
		f.store_string(JSON.stringify(o)); f.close()
		DirAccess.rename_absolute(ProjectSettings.globalize_path(dir + "out_%03d.tmp" % _n), ProjectSettings.globalize_path(dir + "out_%03d.json" % _n)); _seen = []; _pics = []; _n += 1; _until = -1.0
	var cmd := dir + "cmd_%03d.txt" % _n; var t0 := Time.get_ticks_msec()
	while not FileAccess.file_exists(cmd):   # nothing moves while the judge thinks
		OS.delay_msec(50)
		if Time.get_ticks_msec() - t0 > 900000: print("LIVE no command for 15 minutes"); _log.flush(); get_tree().quit(); return
	var a := FileAccess.get_file_as_string(cmd).strip_edges().split(" ", false)
	if a.is_empty() or a[0] == "quit": _log.flush(); get_tree().quit(); return
	var want: Array = [] if a[0] == "none" else Array(a[0].split("+"))
	for k in _down: if k not in want: _press(k, false)
	for k in want: if k not in _down: _press(k, true)
	_down = want; _until = _t + (float(a[1]) if a.size() > 1 else 1.0); _next_pic = _t + 0.5; _last = Time.get_ticks_usec()
func _live_pic(dir: String) -> void:
	var n := "%03d_%05.1f.jpg" % [_n, _t]; if n in _pics: return
	_pics.append(n); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(dir + n, 0.88)

## A player who wants a tube: W to the wave, D on the face for half a second, then hands off D; W up 3 s after the tube
var _step_no := 0
var _at := 0.0
func _press(k: String, on: bool) -> void: var e := InputEventKey.new(); e.keycode = CODE[k]; e.physical_keycode = CODE[k]; e.pressed = on; Input.parse_input_event(e)
func _surf(r) -> void:
	match _step_no:
		0: if r.H > 6.0 and r.y01 > 0.2 and r.water_normal.z > 0.1: _press("D", true); _next("face"); _strip("wave_face")
		1: if _t > _at + 0.5: _press("D", false); _next("along")
		2: if r.mode == &"tube": _next("tube")
		3: if _t > _at + 2.0: _strip("wave_tube"); _next("inside"); var h = ui.hud; print("HUD trick ", h.trick.position, h.trick.size, h.trick.scale, h.trick.global_position, " min ", h.trick.get_minimum_size(), " chain ", h.chain.position, " view ", h._view, " align ", h.trick.horizontal_alignment, " land ", h.land.position, h.land.size)
		4: if r.mode != &"tube": _strip("wave_exit"); _next("out_" + String(r.mode))
		5: if _t > _at + 3.0: _press("W", false); _next("let_go")
		6: if _t > _at + 8.0: _picture("wave_end"); _plan = [[_t, "!quit"]]; _step_no = 7
## Falls surely: W, D on the face for half a second, and in the tube A (to the wave) until he goes too deep and falls, 6 to 7 s later. Stops 12 s after the restart
func _crash(r) -> void:
	if r.mode == &"wipeout" and _step_no < 20: _press("A", false); _press("D", false); _step_no = 20; _at = _t; _strip("fall_hit")
	match _step_no:
		0: if r.H > 6.0 and r.y01 > 0.2 and r.water_normal.z > 0.1: _press("D", true); _next("face")
		1: if _t > _at + 0.5: _press("D", false); _next("along")
		2: if r.mode == &"tube": _press("A", true); _next("deep")
		3: if r.mode != &"tube": _press("A", false); _step_no = 2
		20: if _t > _at + 15.0: _plan = [[_t, "!quit"]]; _step_no = 21
func _next(n: String) -> void: _step_no += 1; _at = _t; _events.append("KEY_" + n); print("CHECK ", n, " at ", snappedf(_t, 0.01))

## 12 neighbouring pictures of the movement, only with --strips=1
func _strip(n: String) -> void:
	if Shot.arg("strips") == "": return
	for i in 12: await _picture("%s_%02d" % [n, i]); await get_tree().process_frame
func _picture(n: String) -> void:
	if Shot.arg("pictures", "1") == "0": return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("res://shots/join/%s_%s.jpg" % [Shot.arg("log", Shot.arg("check")), n], 0.9)
