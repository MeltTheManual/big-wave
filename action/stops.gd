extends Node
## Test only (--stops=1): prints each long picture and each picture in which a pipeline was built, with the last thing that happened in the fight.
var A: Node
var _n: PackedInt64Array = [0, 0, 0, 0, 0]
var _last := 0
var _most := 0.0
var _k := 0
var _next := 15.0
var _b = null
var _what := ""
func _process(_d: float) -> void:
	if Shot.arg("stops") == "2": _parts()
	var now := Time.get_ticks_usec(); var ms := (now - _last) / 1000.0; _last = now; var s := ""
	for i in 5:
		var v := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS + i)); if v != _n[i]: s += " %s+%d" % [["canvas", "mesh", "surface", "draw", "special"][i], v - _n[i]]; _n[i] = v
	var news: Array = _see() if (Shot.arg("stops") == "3" and Sim.time > 12.0) else []
	if A.fighting and Sim.time > 12.0: _most = maxf(_most, ms)
	if s != "" or (ms > 14.0 and Sim.time > 12.0): print("STOP %.2f s  %.1f ms (script %.1f, longest in a fight %.1f) %s | %s" % [Sim.time, ms, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, _most, s, _what if _what != "" else str(A.recent.slice(-3))])
	if news.size() > 0: print("     new: ", news)

## --stops=3: which shapes are in the picture for the first time (or grow from 0 pieces)
var _seen := {}
func _see() -> Array:
	var out: Array = []
	for n: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D; if not g.is_visible_in_tree(): continue
		var mm := g as MultiMeshInstance3D; if mm and mm.multimesh and mm.multimesh.visible_instance_count == 0: continue
		var m: Mesh = null; if g is MeshInstance3D: m = (g as MeshInstance3D).mesh
		var mat: Material = g.material_override
		var key := "%s|%s|%s" % [m.get_rid().get_id() if m else g.get_instance_id(), mat.get_rid().get_id() if mat else 0, g.cast_shadow]
		if not _seen.has(key): _seen[key] = true; out.append("%s/%s" % [str(g.get_parent().get_path()).right(60), g.name])
	return out

## --stops=2: from 15 s on each part of a kill alone, one each 0.35 s: which part makes the stop?
func _parts() -> void:
	if Sim.time < _next: return
	_next += 0.35; var f = A._get_fx(); var p: Vector3 = Sim.cam_transform * Vector3(1.5, 0, -14); var v: Vector3 = A.anchor_v; _k += 1
	if _b != null: _b.root.position = p
	match _k:
		1: _what = "sparks"; f.sparks(p, v, 1.0)
		2: _what = "tide_hit open"; f.tide_hit(p, Vector3.UP, true)
		3: _what = "tide_hit closed"; f.tide_hit(p, Vector3.UP, false)
		4: _what = "smoke"; f.smoke(p, v, 0.5)
		5: _what = "flash"; A.shots.flash(p - A.anchor, 4.5, Color(1.0, 0.8, 0.5), 0.3)
		6: _what = "gull whole"; _b = A.body(&"gull"); _b.root.position = p
		7: _what = "gull no glow"; _b.glow.visible = false
		8: _what = "gull broken 0.12"; _b.model.broken = 0.12
		9: _what = "gull broken 0.35"; _b.model.broken = 0.35
		10: _what = "gull broken 0.8"; _b.model.broken = 0.8
		11: _what = "gull away"; A.give_back(&"gull", _b); _b = null
		12: _what = "splash_big"; f.splash_big(p, v, 1.0)
		13: _what = "hit stop"; A.stop(0.04)
		14: _what = "score"; A.add("Gull down", 100, 0.1)
		15: _what = "event kill"; A.event.emit(&"kill", {"kind": &"gull", "how": &"shot", "pos": p, "style": false})
		16: _what = ""
