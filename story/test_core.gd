extends Node
## A ride without a picture, seconds of work: python tools/run.py --timeout=20 godot --headless res://story/test_core.tscn -- --wh=10 --side=-1 --len=26 --tube=7 --tubes=6
const Sea := preload("sea.gd")
func _ready() -> void:
	var sea := Sea.new(); Sim.native.setup(int(Shot.arg("seed", "7")), false, false, "free"); Sim.assist = 1; Sim._read_state()
	sea.want(float(Shot.arg("wh", "10")), int(Shot.arg("side", "-1")), float(Shot.arg("len", "26")), [[float(Shot.arg("tube", "7")), float(Shot.arg("tubes", "6"))]])
	var x0 := 0.0; var t0 := -1.0; var z0 := 0.0; var after := 0.0
	for i in 60 * 70:
		Sim.native.step(1.0 / 60.0, 1, 0.0); Sim._read_state(); sea.update(1.0 / 60.0); var r := Sim.rider
		for e: Dictionary in Sim.native.take_events(): if String(e.type) not in ["score", "combo", "pump", "lens", "state"]: print("   %.2f EVENT %s %s" % [Sim.time, e.type, e.get("why", e.get("reason", ""))])
		if t0 < 0.0 and sea.on_wave: t0 = Sim.time; x0 = r.pos.x
		if t0 >= 0.0 and i % 30 == 0: var c := _rel(); print("%.1f x %.0f v %.1f %s b %.2f H %.1f y %.1f z-crest %.1f cam %s left %.1f" % [Sim.time - t0, r.pos.x - x0, (r.pos.x - x0 - z0) * 2.0, r.mode, r.b, r.H, r.pos.y, c, (Sim.cam_transform.origin - r.pos).snappedf(0.1), Sim.waves.left]); z0 = r.pos.x - x0
		if t0 >= 0.0 and not sea.on_wave: after += 1.0 / 60.0; if after > 6.0: break
	get_tree().quit()
func _rel() -> float:
	var b := 99.0
	for i in 8: var d := Sim.rider.pos.z - Sim.wave_a[i * 4] - OceanMesh.bend(Sim.rider.pos.x); if absf(d) < absf(b): b = d
	return b
