extends Node
## SHOT - pictures and speed numbers of any scene from the command line. Arguments after "--":
##   --shot=1,2.5   seconds after the start at which a PNG is saved     --out=shots/name   file name start (folder must be under the project)
##   --ride=auto|drive  --start=12   recorded ride and its start time (see sim.gd)      --perf=5   print frame time and GPU time over 5 s, then quit
##   --quit=8       quit after 8 s
var _args := {}
var _shots: Array = []
var _t := 0.0
var _perf := 0.0
var _n := 0
var _gpu := 0.0
var _cpu := 0.0
var _ms: Array = []

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"): var p := a.substr(2).split("=", true, 1); _args[p[0]] = p[1] if p.size() > 1 else "1"

func arg(k: String, def := "") -> String: return _args.get(k, def)

## Is this a test? Every start with an argument after "--" (tools/run.py always gives one) and every start without a window. The player has none; --quality alone is his affair.
func is_test() -> bool: return DisplayServer.get_name() == "headless" or _args.keys().any(func(k: String) -> bool: return k != "quality")
## The place of a save file: "settings", "records", "story". A test never touches the files of the player: with --settings=<name> it has its own (<name>.cfg, <name>_records.cfg, <name>_story.cfg), without that name the answer is "" = read nothing, save nothing.
func save_file(what: String) -> String:
	if not is_test(): return "user://%s.cfg" % what
	var n := arg("settings"); return "" if n == "" else ("user://%s.cfg" % n if what == "settings" else "user://%s_%s.cfg" % [n, what])

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 1000; _true_size()
	if arg("shot") != "": for s in arg("shot").split(","): _shots.append(float(s))
	_perf = float(arg("perf", "0"))
	if _perf > 0.0: RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

func _process(d: float) -> void:
	_t += d
	if _shots.size() and _t >= _shots[0]:
		var s: float = _shots.pop_front(); await RenderingServer.frame_post_draw; var path := "res://%s_%s.png" % [arg("out", "shots/shot"), str(s)]
		get_viewport().get_texture().get_image().save_png(path); print("wrote ", ProjectSettings.globalize_path(path))
		if _shots.is_empty() and _perf <= 0.0: get_tree().quit()
	if _perf > 0.0 and _t > 3.0:
		_n += 1; _ms.append(d * 1000.0); _gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()); _cpu += RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()
		if _t > 3.0 + _perf: _ms.sort(); print("PERF ", JSON.stringify({"frames": _n, "median_ms": snappedf(_ms[_n / 2], 0.01), "p99_ms": snappedf(_ms[int(_n * 0.99)], 0.01), "worst_ms": snappedf(_ms[-1], 0.01), "gpu_ms": snappedf(_gpu / _n, 0.01), "render_cpu_ms": snappedf(_cpu / _n, 0.01), "vram_mb": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), "draws": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)})); get_tree().quit()
	var q := float(arg("quit", "0"))
	if q > 0.0 and _t > q: get_tree().quit()

## Windows cuts a normal window to the size of the screen (1680x1050 here), so a 1920x1080 test really was 1684x1031. A window without a frame is not cut.
func _true_size() -> void:
	if arg("window") == "": return   # tools/run.py adds it from --resolution
	var q := arg("window").split("x"); var want := Vector2i(int(q[0]), int(q[1])); var w := get_window()
	w.borderless = true; await get_tree().process_frame; w.size = want + Vector2i.ONE; await get_tree().process_frame; w.size = want   # a real change, because Godot may still believe the first size
	for n in 10: await get_tree().process_frame
	var got := w.get_texture().get_image().get_size()   # the real picture: get_size() of the texture changes with the text scale of the menus
	if got == want: print("SIZE ", got)
	else: printerr("ERROR the test picture is ", got, ", not ", want)
