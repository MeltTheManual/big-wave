extends Node
## Loads every script of story/ (2 seconds): python tools/run.py --timeout=15 godot --headless res://story/test_parse.tscn
func _ready() -> void:
	for f in DirAccess.get_files_at("res://story"):
		if f.ends_with(".gd"): var s: GDScript = load("res://story/" + f); print("PARSE ", f, " ", "ok" if s and s.can_instantiate() else "FAULT")
	for n in ["first", "red", "black"]:
		var c: RefCounted = load("res://story/chapter_%s.gd" % n).new(); var st: Object = load("res://story/story.gd").new(); var ids := {}
		for q: Dictionary in c.CUES:
			for k: String in ["run", "each", "until"]: if q.has(k) and not c.has_method(q[k]) and not st.has_method(q[k]): print("FAULT ", n, " ", q.id, ": no method ", q[k])
			for w: Array in q.get("say", []): if w[1].split(" ").size() > 12: print("LONG ", w[1])
			if ids.has(q.id): print("FAULT twice ", q.id)
			ids[q.id] = true
		st.free()
	get_tree().quit()
